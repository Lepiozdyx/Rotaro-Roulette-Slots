import Foundation
import CryptoKit
import Security
import UIKit
import UserNotifications
import CoreImage
import CoreImage.CIFilterBuiltins
import Observation
import SwiftUI

// MARK: - Passwords: salted, stretched SHA-256 kept in the Keychain (never in plain text)

enum PasswordVault {
    private static let service = "club.rouletteslots.password"

    private static func query(for account: String) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service,
         kSecAttrAccount as String: account]
    }

    private static func digest(_ password: String, salt: Data) -> Data {
        var h = Data(SHA256.hash(data: salt + Data(password.utf8)))
        for _ in 0..<4_000 { h = Data(SHA256.hash(data: h + salt)) }
        return h
    }

    static func store(_ password: String, for account: String) throws {
        var salt = Data(count: 16)
        let ok = salt.withUnsafeMutableBytes { SecRandomCopyBytes(kSecRandomDefault, 16, $0.baseAddress!) }
        guard ok == errSecSuccess else { throw ClubError.storage }
        try remove(for: account)
        var add = query(for: account)
        add[kSecValueData as String] = salt + digest(password, salt: salt)
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        guard SecItemAdd(add as CFDictionary, nil) == errSecSuccess else { throw ClubError.storage }
    }

    static func verify(_ password: String, for account: String) -> Bool {
        var query = query(for: account)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var out: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &out) == errSecSuccess,
              let verifier = out as? Data else { return false }
        return verify(password, against: verifier)
    }

    static func verify(_ password: String, against verifier: Data) -> Bool {
        guard verifier.count == 48 else { return false }
        return digest(password, salt: Data(verifier.prefix(16))) == verifier.dropFirst(16)
    }

    static func remove(for account: String) throws {
        let status = SecItemDelete(query(for: account) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw ClubError.storage }
    }
}

// MARK: - QR

@MainActor
enum QR {
    private static var cache: [String: UIImage] = [:]
    private static let context = CIContext()

    static func image(_ payload: String, dark: UIColor = UIColor(red: 0.043, green: 0.137, blue: 0.102, alpha: 1),
                      light: UIColor = UIColor(red: 0.953, green: 0.922, blue: 0.867, alpha: 1)) -> UIImage? {
        if let img = cache[payload] { return img }
        let f = CIFilter.qrCodeGenerator()
        f.message = Data(payload.utf8)
        f.correctionLevel = "M"
        guard let out = f.outputImage else { return nil }
        let colored = out.applyingFilter("CIFalseColor", parameters: [
            "inputColor0": CIColor(color: dark),
            "inputColor1": CIColor(color: light),
        ])
        let scaled = colored.transformed(by: CGAffineTransform(scaleX: 12, y: 12))
        guard let cg = context.createCGImage(scaled, from: scaled.extent) else { return nil }
        let img = UIImage(cgImage: cg)
        cache[payload] = img
        return img
    }

    static func payload(for b: Booking) -> String { "RS|VISIT|\(b.pass)|\(b.id.uuidString)" }
    static func payload(for m: Member) -> String { "RS|MEMBER|\(m.memberNumber)" }
}

// MARK: - Reminders (1 hour before the visit)

@MainActor
enum Reminders {
    private static var pendingSchedules: [UUID: UUID] = [:]

    static func schedule(_ b: Booking) {
        guard let venue = b.venue else { return }
        let fire = b.start.addingTimeInterval(-3600)
        guard fire > .now else { return }

        let content = UNMutableNotificationContent()
        content.title = "Your visit starts in an hour"
        content.body = "\(venue.name) · \(Fmt.range(b.start)). Show your QR pass at the entrance."
        content.sound = .default
        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
        let request = UNNotificationRequest(identifier: b.id.uuidString, content: content,
                                            trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false))
        let token = UUID()
        pendingSchedules[b.id] = token
        Task {
            let center = UNUserNotificationCenter.current()
            let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
            guard pendingSchedules[b.id] == token else { return }
            pendingSchedules[b.id] = nil
            if granted { enqueue(request, in: center) }
        }
    }

    private static func enqueue(_ request: UNNotificationRequest, in center: UNUserNotificationCenter) {
        // Submit without suspending between the cancellation check and the system call.
        center.add(request, withCompletionHandler: nil)
    }

    static func cancel(_ id: UUID) {
        pendingSchedules[id] = nil
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id.uuidString])
    }

    static func cancelAll() {
        pendingSchedules.removeAll()
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    static func removeDelivered(for ids: [UUID]) {
        UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: ids.map(\.uuidString))
    }
}

// MARK: - Screen brightness for full-screen QR

@MainActor
enum ScreenBrightness {
    private static var screen: UIScreen? {
        UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first?.screen
    }
    static var value: CGFloat {
        get { screen?.brightness ?? 0.5 }
        set { screen?.brightness = newValue }
    }
}

// MARK: - Navigation

enum Tab: Int, CaseIterable {
    case floor, visits, pass, club

    var title: String {
        switch self {
        case .floor: "Floor"
        case .visits: "Visits"
        case .pass: "Pass"
        case .club: "Club"
        }
    }

    var glyph: Glyph {
        switch self {
        case .floor: .roulette
        case .visits: .calendar
        case .pass: .qr
        case .club: .crown
        }
    }
}

enum Route: Hashable {
    case tables, machines, booking(String), reschedule(UUID), rewards, favorites
}

@MainActor
@Observable
final class Router {
    var tab: Tab = .floor
    var floorPath: [Route] = []
    var visitsPath: [Route] = []
    var clubPath: [Route] = []
    var passBookingID: UUID?

    var tabBarHidden: Bool {
        switch tab {
        case .floor: !floorPath.isEmpty
        case .visits: !visitsPath.isEmpty
        case .club: !clubPath.isEmpty
        case .pass: false
        }
    }

    func showPass(_ id: UUID?) {
        passBookingID = id
        tab = .pass
        floorPath = []
        visitsPath = []
    }

    func popToRoot() {
        floorPath = []
        visitsPath = []
        clubPath = []
    }
}

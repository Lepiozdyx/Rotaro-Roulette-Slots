import Foundation
import Observation

struct Snapshot: Codable {
    var members: [Member] = []
    var bookings: [Booking] = []
    var redeemed: [RedeemedReward] = []
    var reviewAccountDeleted: Bool?
    var pendingPasswordRemovals: Set<String>?
}

/// Local-first store. All screens talk to this; swap the persistence for an API later.
@MainActor
@Observable
final class AppStore {
    private(set) var snapshot = Snapshot()
    var currentEmail: String? {
        didSet { UserDefaults.standard.set(currentEmail, forKey: Keys.session) }
    }
    var hasSeenOnboarding: Bool {
        didSet { UserDefaults.standard.set(hasSeenOnboarding, forKey: Keys.onboarding) }
    }

    private let fileURL: URL
    private enum Keys {
        static let session = "club.session.email"
        static let onboarding = "club.onboarding.seen"
    }

    private enum ReviewAccount {
        static let email = "account4@club.com"
        static let verifier = Data(base64Encoded: "kXrPA0WUmHgZIfCnGbuks9q1sMfmna0Dy+0QM+yhLMo9xktqivBdhJqhVqZgfE7x")
    }

    init() {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        fileURL = dir.appendingPathComponent("club.json")

        let args = ProcessInfo.processInfo.arguments
        if args.contains("-resetClub") {
            try? FileManager.default.removeItem(at: fileURL)
            UserDefaults.standard.removeObject(forKey: Keys.session)
            UserDefaults.standard.removeObject(forKey: Keys.onboarding)
        }

        hasSeenOnboarding = UserDefaults.standard.bool(forKey: Keys.onboarding)
        currentEmail = UserDefaults.standard.string(forKey: Keys.session)
        if let data = try? Data(contentsOf: fileURL),
           let s = try? JSONDecoder().decode(Snapshot.self, from: data) {
            snapshot = s
        }
        if member == nil { currentEmail = nil }
        if args.contains("-demoMember") { seedDemo() }
        #if DEBUG
        seedTestAccount()
        #endif
        refresh()
    }

    // MARK: Reads

    var member: Member? {
        guard let e = currentEmail else { return nil }
        return snapshot.members.first { $0.email == e }
    }

    var myBookings: [Booking] { snapshot.bookings.filter { $0.memberEmail == currentEmail } }
    var othersBookings: [Booking] { snapshot.bookings.filter { $0.memberEmail != currentEmail } }

    func upcoming(now: Date = .now) -> [Booking] {
        myBookings.filter { $0.status == .booked && $0.end > now }.sorted { $0.start < $1.start }
    }

    func history(now: Date = .now) -> [Booking] {
        myBookings.filter { $0.status == .cancelled || $0.end <= now }.sorted { $0.start > $1.start }
    }

    func booking(_ id: UUID) -> Booking? { snapshot.bookings.first { $0.id == id } }

    var completedVisits: Int { myBookings.filter { $0.phase() == .completed }.count }
    var tier: Tier { Tier(visits: completedVisits) }

    var myRewards: [RedeemedReward] {
        snapshot.redeemed.filter { $0.memberEmail == currentEmail }.sorted { $0.date > $1.date }
    }

    func isFavorite(_ venueID: String) -> Bool { member?.favorites.contains(venueID) ?? false }

    // MARK: Auth

    func register(name: String, email: String, password: String, birthDate: Date) throws {
        let email = Self.normalize(email)
        guard !canCreateReviewAccount(for: email),
              !snapshot.members.contains(where: { $0.email == email }) else { throw ClubError.emailTaken }
        let m = Member(fullName: name.trimmingCharacters(in: .whitespacesAndNewlines), email: email,
                       birthDate: birthDate, memberNumber: Self.newMemberNumber(), joined: .now,
                       points: BookingRules.welcomePoints, favorites: [], notifications: true)
        try createAccount(m, password: password)
        currentEmail = email
    }

    func signIn(email: String, password: String) throws {
        let email = Self.normalize(email)
        if snapshot.members.contains(where: { $0.email == email }) {
            guard PasswordVault.verify(password, for: email) else { throw ClubError.invalidCredentials }
        } else {
            guard canCreateReviewAccount(for: email), let verifier = ReviewAccount.verifier,
                  PasswordVault.verify(password, against: verifier) else { throw ClubError.invalidCredentials }
            let guest = Member(fullName: "Guest", email: email,
                               birthDate: Fmt.cal.date(byAdding: .year, value: -30, to: .now) ?? .now,
                               memberNumber: Self.newMemberNumber(), joined: .now,
                               points: 0, favorites: [], notifications: false)
            try createAccount(guest, password: password)
        }
        currentEmail = email
        refresh()
    }

    func signOut() {
        Reminders.cancelAll()
        currentEmail = nil
    }

    func deleteAccount() throws {
        guard let member else { throw ClubError.storage }
        let email = member.email
        let bookingIDs = myBookings.map(\.id)

        var updated = snapshot
        updated.members.removeAll { $0.email == email }
        updated.bookings.removeAll { $0.memberEmail == email }
        updated.redeemed.removeAll { $0.memberEmail == email }
        if email == ReviewAccount.email { updated.reviewAccountDeleted = true }
        var pending = updated.pendingPasswordRemovals ?? []
        pending.insert(email)
        updated.pendingPasswordRemovals = pending

        try persist(updated)
        snapshot = updated
        signOut()
        Reminders.removeDelivered(for: bookingIDs)
        removeDeletedPasswords()
    }

    // MARK: Bookings

    @discardableResult
    func book(venue: Venue, seat: Int?, start: Date) throws -> Booking {
        guard let m = member else { throw ClubError.notFound }
        guard upcoming().count < BookingRules.maxActive else { throw ClubError.limitReached }
        guard BookingRules.isBookable(venue: venue, seat: seat, start: start, now: .now,
                                      mine: myBookings, others: othersBookings) else { throw ClubError.slotUnavailable }
        let b = Booking(memberEmail: m.email, venueId: venue.id, seat: venue.kind == .roulette ? seat : nil, start: start)
        snapshot.bookings.append(b)
        save()
        if m.notifications { Reminders.schedule(b) }
        return b
    }

    @discardableResult
    func reschedule(_ id: UUID, to start: Date, seat: Int?) throws -> Booking {
        guard let i = snapshot.bookings.firstIndex(where: { $0.id == id }),
              let venue = snapshot.bookings[i].venue else { throw ClubError.notFound }
        guard BookingRules.canModify(snapshot.bookings[i], now: .now) else { throw ClubError.tooLate }
        guard BookingRules.isBookable(venue: venue, seat: seat, start: start, now: .now,
                                      mine: myBookings, others: othersBookings, excluding: id) else { throw ClubError.slotUnavailable }
        snapshot.bookings[i].start = start
        snapshot.bookings[i].seat = venue.kind == .roulette ? seat : nil
        save()
        Reminders.cancel(id)
        if member?.notifications == true { Reminders.schedule(snapshot.bookings[i]) }
        return snapshot.bookings[i]
    }

    func cancel(_ id: UUID) throws {
        guard let i = snapshot.bookings.firstIndex(where: { $0.id == id }) else { throw ClubError.notFound }
        guard BookingRules.canModify(snapshot.bookings[i], now: .now) else { throw ClubError.tooLate }
        snapshot.bookings[i].status = .cancelled
        Reminders.cancel(id)
        save()
    }

    // MARK: Member

    func toggleFavorite(_ venueID: String) {
        updateMember { m in
            if let i = m.favorites.firstIndex(of: venueID) { m.favorites.remove(at: i) } else { m.favorites.append(venueID) }
        }
    }

    func setNotifications(_ on: Bool) {
        updateMember { $0.notifications = on }
        if on {
            for b in upcoming() { Reminders.schedule(b) }
        } else {
            Reminders.cancelAll()
        }
    }

    @discardableResult
    func redeem(_ reward: Reward) throws -> RedeemedReward {
        guard let m = member else { throw ClubError.notFound }
        guard m.points >= reward.cost else { throw ClubError.notEnoughPoints }
        updateMember { $0.points -= reward.cost }
        let r = RedeemedReward(memberEmail: m.email, rewardId: reward.id, code: Booking.newCode(), date: .now)
        snapshot.redeemed.append(r)
        save()
        return r
    }

    func markUsed(_ id: UUID) {
        guard let i = snapshot.redeemed.firstIndex(where: { $0.id == id }) else { return }
        snapshot.redeemed[i].used = true
        save()
    }

    /// Credits +25 for each finished visit exactly once.
    func refresh() {
        removeDeletedPasswords()
        guard let email = currentEmail else { return }
        let now = Date.now
        var earned = 0
        for i in snapshot.bookings.indices where snapshot.bookings[i].memberEmail == email {
            if !snapshot.bookings[i].credited && snapshot.bookings[i].phase(now) == .completed {
                snapshot.bookings[i].credited = true
                earned += BookingRules.pointsPerVisit
            }
        }
        if earned > 0 { updateMember { $0.points += earned } }
    }

    // MARK: Private

    private func canCreateReviewAccount(for email: String) -> Bool {
        email == ReviewAccount.email && snapshot.reviewAccountDeleted != true
    }

    private func createAccount(_ member: Member, password: String) throws {
        var updated = snapshot
        updated.members.append(member)
        updated.pendingPasswordRemovals?.remove(member.email)

        try PasswordVault.store(password, for: member.email)
        do {
            try persist(updated)
            snapshot = updated
        } catch {
            try? PasswordVault.remove(for: member.email)
            throw error
        }
    }

    private func removeDeletedPasswords() {
        guard let pending = snapshot.pendingPasswordRemovals, !pending.isEmpty else { return }
        var failed: Set<String> = []
        for email in pending {
            do { try PasswordVault.remove(for: email) }
            catch { failed.insert(email) }
        }
        guard failed != pending else { return }
        var updated = snapshot
        updated.pendingPasswordRemovals = failed.isEmpty ? nil : failed
        if (try? persist(updated)) != nil { snapshot = updated }
    }

    private func updateMember(_ change: (inout Member) -> Void) {
        guard let e = currentEmail, let i = snapshot.members.firstIndex(where: { $0.email == e }) else { return }
        change(&snapshot.members[i])
        save()
    }

    private func save() {
        do { try persist(snapshot) }
        catch { print("Save failed: \(error)") }
    }

    private func persist(_ snapshot: Snapshot) throws {
        do {
            let data = try JSONEncoder().encode(snapshot)
            try data.write(to: fileURL, options: [.atomic, .completeFileProtection])
        } catch {
            throw ClubError.storage
        }
    }

    private static func normalize(_ email: String) -> String {
        email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private static func newMemberNumber() -> String {
        "RS-" + String(format: "%06d", Int.random(in: 100_000...999_999))
    }

    #if DEBUG
    /// Test account for development builds only: login "aaaa", password "aaaa".
    private func seedTestAccount() {
        let login = "aaaa"
        guard !snapshot.members.contains(where: { $0.email == login }) else { return }
        guard (try? PasswordVault.store("aaaa", for: login)) != nil else { return }
        snapshot.members.append(Member(fullName: "Test Guest", email: login,
                                       birthDate: Fmt.cal.date(byAdding: .year, value: -30, to: .now) ?? .now,
                                       memberNumber: Self.newMemberNumber(), joined: .now,
                                       points: BookingRules.welcomePoints, favorites: [], notifications: false))
        save()
    }
    #endif

    /// Launch with `-demoMember` to explore the app without typing.
    private func seedDemo() {
        let email = "guest@club.test"
        if !snapshot.members.contains(where: { $0.email == email }) {
            snapshot.members.append(Member(fullName: "Alex Morozov", email: email,
                                           birthDate: Fmt.cal.date(byAdding: .year, value: -31, to: .now) ?? .now,
                                           memberNumber: "RS-204817", joined: .now, points: 100,
                                           favorites: ["t-european", "m-emerald-stars"], notifications: false))
            let cal = Fmt.cal
            let today = cal.startOfDay(for: .now)
            func at(_ dayOffset: Int, _ h: Int, _ m: Int) -> Date {
                cal.date(byAdding: .minute, value: h * 60 + m, to: cal.date(byAdding: .day, value: dayOffset, to: today)!)!
            }
            snapshot.bookings.append(Booking(memberEmail: email, venueId: "m-golden-bell", seat: nil, start: at(-3, 20, 0), credited: true))
            snapshot.bookings.append(Booking(memberEmail: email, venueId: "t-european", seat: 4, start: at(1, 18, 30)))
            snapshot.bookings.append(Booking(memberEmail: email, venueId: "m-high-society", seat: nil, start: at(2, 21, 0)))
        }
        hasSeenOnboarding = true
        currentEmail = email
        save()
    }
}

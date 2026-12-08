import Foundation
import SwiftUI

enum VenueKind: String, Codable, Hashable {
    case roulette, slot

    var glyph: Glyph { self == .roulette ? .roulette : .slot }
}

struct Venue: Identifiable, Hashable {
    let id: String
    let name: String
    let hall: String
    let kind: VenueKind
    let seats: Int
    let detail: String
    var symbols: [ReelSymbol] = []
}

struct Member: Codable, Identifiable, Equatable {
    var id: String { email }
    var fullName: String
    var email: String
    var birthDate: Date
    var memberNumber: String
    var joined: Date
    var points: Int
    var favorites: [String]
    var notifications: Bool

    var firstName: String { fullName.split(separator: " ").first.map(String.init) ?? fullName }
    var initials: String {
        let parts = fullName.split(separator: " ").prefix(2)
        return parts.compactMap { $0.first.map(String.init) }.joined().uppercased()
    }
}

struct Booking: Codable, Identifiable, Hashable {
    enum Status: String, Codable { case booked, cancelled }
    enum Phase { case upcoming, live, completed, cancelled }

    var id = UUID()
    var memberEmail: String
    var venueId: String
    var seat: Int?
    var start: Date
    var status: Status = .booked
    var pass: String = Booking.newCode()
    var credited = false

    var end: Date { start.addingTimeInterval(TimeInterval(BookingRules.sessionMinutes * 60)) }
    var venue: Venue? { Catalog.venue(venueId) }

    func phase(_ now: Date = .now) -> Phase {
        if status == .cancelled { return .cancelled }
        if now >= end { return .completed }
        if now >= start { return .live }
        return .upcoming
    }

    static func newCode() -> String {
        String(UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(8))
    }
}

struct Reward: Identifiable, Hashable {
    let id: String
    let title: String
    let detail: String
    let cost: Int
    let glyph: Glyph
}

struct RedeemedReward: Codable, Identifiable, Hashable {
    var id = UUID()
    var memberEmail: String
    var rewardId: String
    var code: String
    var date: Date
    var used = false

    var reward: Reward? { Catalog.reward(rewardId) }
}

enum Tier: Int, CaseIterable {
    case emerald, gold, diamond

    init(visits: Int) {
        self = visits >= 15 ? .diamond : visits >= 5 ? .gold : .emerald
    }

    var title: String {
        switch self {
        case .emerald: "Emerald"
        case .gold: "Gold"
        case .diamond: "Diamond"
        }
    }

    var threshold: Int { [0, 5, 15][rawValue] }
    var next: Tier? { Tier(rawValue: rawValue + 1) }

    var color: Color {
        switch self {
        case .emerald: Lux.sage
        case .gold: Lux.g1
        case .diamond: Lux.platinum
        }
    }
}

enum ClubError: LocalizedError {
    case emailTaken, invalidCredentials, limitReached, slotUnavailable, tooLate, notEnoughPoints, notFound, storage

    var errorDescription: String? {
        switch self {
        case .emailTaken: "A profile with this email already exists. Try signing in."
        case .invalidCredentials: "Incorrect login or password."
        case .limitReached: "You already have \(BookingRules.maxActive) active bookings — that's the maximum."
        case .slotUnavailable: "This time was just taken. Please choose another."
        case .tooLate: "Visits can be changed up to 30 minutes before the start."
        case .notEnoughPoints: "Not enough points for this reward."
        case .notFound: "Booking not found."
        case .storage: "Couldn't save your data. Please try again."
        }
    }
}

// MARK: - Catalog

enum Catalog {
    static let tables: [Venue] = [
        Venue(id: "t-european", name: "European Roulette", hall: "Main Hall", kind: .roulette, seats: 7, detail: "Single zero · bets from €10"),
        Venue(id: "t-french", name: "French Roulette", hall: "Salon Privé", kind: .roulette, seats: 7, detail: "La Partage rule · from €25"),
        Venue(id: "t-american", name: "American Roulette", hall: "Main Hall", kind: .roulette, seats: 7, detail: "Zero and double zero · from €10"),
        Venue(id: "t-montecarlo", name: "Monte Carlo", hall: "Salon Privé", kind: .roulette, seats: 6, detail: "A 1920s table · from €50"),
        Venue(id: "t-royal", name: "Royal Table", hall: "VIP Lounge", kind: .roulette, seats: 5, detail: "Private table · from €100"),
    ]

    static let machines: [Venue] = [
        Venue(id: "m-golden-bell", name: "Golden Bell", hall: "Gold Gallery", kind: .slot, seats: 1, detail: "Three-reel classic", symbols: [.crown, .seven, .crown]),
        Venue(id: "m-cherry-avenue", name: "Cherry Avenue", hall: "Gold Gallery", kind: .slot, seats: 1, detail: "1950s retro machine", symbols: [.heart, .heart, .seven]),
        Venue(id: "m-emerald-stars", name: "Emerald Stars", hall: "Emerald Room", kind: .slot, seats: 1, detail: "Progressive jackpot", symbols: [.club, .seven, .club]),
        Venue(id: "m-high-society", name: "High Society", hall: "Emerald Room", kind: .slot, seats: 1, detail: "High stakes", symbols: [.crown, .crown, .crown]),
        Venue(id: "m-diamond-line", name: "Diamond Line", hall: "Gold Gallery", kind: .slot, seats: 1, detail: "Five paylines", symbols: [.diamond, .diamond, .seven]),
        Venue(id: "m-velvet-seven", name: "Velvet Seven", hall: "Gold Gallery", kind: .slot, seats: 1, detail: "Triple seven", symbols: [.seven, .seven, .seven]),
    ]

    static let rewards: [Reward] = [
        Reward(id: "coffee", title: "Coffee at the bar", detail: "A cup of coffee at the club bar", cost: 100, glyph: .cup),
        Reward(id: "coat", title: "Cloakroom", detail: "Cloakroom on your next visit", cost: 150, glyph: .hanger),
        Reward(id: "lounge", title: "Lounge", detail: "Access to the members' lounge", cost: 250, glyph: .sofa),
        Reward(id: "champagne", title: "Glass of champagne", detail: "Brut chosen by the club sommelier", cost: 400, glyph: .champagne),
    ]

    static func venues(_ kind: VenueKind) -> [Venue] { kind == .roulette ? tables : machines }
    static func venue(_ id: String) -> Venue? { (tables + machines).first { $0.id == id } }
    static func reward(_ id: String) -> Reward? { rewards.first { $0.id == id } }
}

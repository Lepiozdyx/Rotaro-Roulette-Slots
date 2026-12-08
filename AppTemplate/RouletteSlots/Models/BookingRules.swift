import Foundation

enum SlotState: Equatable {
    case available, past, taken, mine
}

/// Pure booking rules — no UI, no storage.
enum BookingRules {
    static let sessionMinutes = 30
    static let openMinute = 16 * 60
    static let lastStartMinute = 23 * 60 + 30
    static let maxActive = 5
    static let modifyCutoff: TimeInterval = 30 * 60
    static let horizonDays = 14
    static let pointsPerVisit = 25
    static let welcomePoints = 100

    static func days(from now: Date, calendar cal: Calendar = Fmt.cal) -> [Date] {
        let start = cal.startOfDay(for: now)
        return (0..<horizonDays).compactMap { cal.date(byAdding: .day, value: $0, to: start) }
    }

    static func slots(on day: Date, calendar cal: Calendar = Fmt.cal) -> [Date] {
        let start = cal.startOfDay(for: day)
        return stride(from: openMinute, through: lastStartMinute, by: sessionMinutes).compactMap {
            cal.date(byAdding: .minute, value: $0, to: start)
        }
    }

    /// Deterministic "other guests" occupancy so the floor never looks empty.
    static func isTakenByHouse(venueID: String, seat: Int?, start: Date) -> Bool {
        let key = "\(venueID)|\(seat ?? 0)|\(Int(start.timeIntervalSince1970 / 60))"
        var h: UInt64 = 0xcbf29ce484222325
        for b in key.utf8 { h ^= UInt64(b); h = h &* 0x100000001b3 }
        return h % 100 < (seat == nil ? 22 : 30)
    }

    static func seatState(venue: Venue, seat: Int?, start: Date, now: Date,
                          mine: [Booking], others: [Booking], excluding: UUID? = nil) -> SlotState {
        if start <= now { return .past }
        if mine.contains(where: { $0.status == .booked && $0.id != excluding && $0.start == start }) { return .mine }
        if isTakenByHouse(venueID: venue.id, seat: seat, start: start) { return .taken }
        if others.contains(where: { $0.status == .booked && $0.venueId == venue.id && $0.seat == seat && $0.start == start }) {
            return .taken
        }
        return .available
    }

    static func freeSeats(venue: Venue, start: Date, now: Date,
                          mine: [Booking], others: [Booking], excluding: UUID? = nil) -> [Int] {
        guard venue.kind == .roulette else { return [] }
        return (1...venue.seats).filter {
            seatState(venue: venue, seat: $0, start: start, now: now, mine: mine, others: others, excluding: excluding) == .available
        }
    }

    static func slotState(venue: Venue, start: Date, now: Date,
                          mine: [Booking], others: [Booking], excluding: UUID? = nil) -> SlotState {
        if venue.kind == .slot {
            return seatState(venue: venue, seat: nil, start: start, now: now, mine: mine, others: others, excluding: excluding)
        }
        if start <= now { return .past }
        if mine.contains(where: { $0.status == .booked && $0.id != excluding && $0.start == start }) { return .mine }
        return freeSeats(venue: venue, start: start, now: now, mine: mine, others: others, excluding: excluding).isEmpty
            ? .taken : .available
    }

    static func isBookable(venue: Venue, seat: Int?, start: Date, now: Date,
                           mine: [Booking], others: [Booking], excluding: UUID? = nil) -> Bool {
        if venue.kind == .roulette && seat == nil { return false }
        let validStart = slots(on: start).contains(start)
        return validStart && seatState(venue: venue, seat: venue.kind == .slot ? nil : seat, start: start, now: now,
                                       mine: mine, others: others, excluding: excluding) == .available
    }

    static func canModify(_ b: Booking, now: Date) -> Bool {
        b.status == .booked && b.start.timeIntervalSince(now) > modifyCutoff
    }

    static func availableCount(venue: Venue, on day: Date, now: Date, mine: [Booking], others: [Booking]) -> Int {
        slots(on: day).filter { slotState(venue: venue, start: $0, now: now, mine: mine, others: others) == .available }.count
    }
}

// MARK: - Formatting (English)

enum Fmt {
    static let locale = Locale(identifier: "en_GB")

    static let cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.locale = locale
        c.firstWeekday = 2
        return c
    }()

    private static var cache: [String: DateFormatter] = [:]
    private static func f(_ format: String) -> DateFormatter {
        if let d = cache[format] { return d }
        let d = DateFormatter()
        d.locale = locale
        d.calendar = cal
        d.dateFormat = format
        cache[format] = d
        return d
    }

    static func time(_ d: Date) -> String { f("HH:mm").string(from: d) }
    static func range(_ start: Date) -> String {
        "\(time(start)) – \(time(start.addingTimeInterval(TimeInterval(BookingRules.sessionMinutes * 60))))"
    }
    static func weekday(_ d: Date) -> String { f("EE").string(from: d).replacingOccurrences(of: ".", with: "") }
    static func dayNumber(_ d: Date) -> String { f("d").string(from: d) }
    static func monthShort(_ d: Date) -> String { f("LLL").string(from: d).replacingOccurrences(of: ".", with: "") }
    static func dayShort(_ d: Date) -> String { f("EE, d MMM").string(from: d).replacingOccurrences(of: ".", with: "").capitalizedFirst }
    static func dayLong(_ d: Date) -> String { f("EEEE, d MMMM").string(from: d).capitalizedFirst }
    static func longDate(_ d: Date) -> String { f("d MMMM yyyy").string(from: d) }
    static func monthYear(_ d: Date) -> String { f("LLLL yyyy").string(from: d).capitalizedFirst }
    static func year(_ d: Date) -> String { f("yyyy").string(from: d) }

    static func relativeDay(_ d: Date, now: Date = .now) -> String {
        if cal.isDate(d, inSameDayAs: now) { return "Today" }
        if let t = cal.date(byAdding: .day, value: 1, to: now), cal.isDate(d, inSameDayAs: t) { return "Tomorrow" }
        return dayShort(d)
    }

    static func greeting(_ now: Date = .now) -> String {
        switch cal.component(.hour, from: now) {
        case 5..<12: "Good morning"
        case 12..<17: "Good afternoon"
        case 17..<23: "Good evening"
        default: "Good night"
        }
    }
}

extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}

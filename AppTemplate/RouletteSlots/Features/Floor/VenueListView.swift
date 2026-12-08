import SwiftUI

struct VenueListView: View {
    let kind: VenueKind
    @Environment(AppStore.self) private var store
    @State private var hall = "All"

    private var halls: [String] {
        var seen: [String] = []
        for v in Catalog.venues(kind) where !seen.contains(v.hall) { seen.append(v.hall) }
        return ["All"] + seen
    }

    private var venues: [Venue] {
        Catalog.venues(kind).filter { hall == "All" || $0.hall == hall }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                hero.padding(.horizontal, 20).appearIn(0)

                ScrollView(.horizontal) {
                    HStack(spacing: 8) {
                        ForEach(halls, id: \.self) { h in
                            let on = h == hall
                            Button {
                                Haptics.select()
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.82)) { hall = h }
                            } label: {
                                Text(h)
                                    .font(LuxFont.text(13, .demibold))
                                    .foregroundStyle(on ? Lux.ink : Lux.ivory.opacity(0.8))
                                    .padding(.horizontal, 16).padding(.vertical, 9)
                                    .background(Capsule().fill(on ? AnyShapeStyle(Lux.gold) : AnyShapeStyle(Color.black.opacity(0.3))))
                                    .overlay(Capsule().strokeBorder(Lux.g2.opacity(on ? 0 : 0.25), lineWidth: 0.75))
                            }
                            .buttonStyle(PressScale())
                        }
                    }
                    .padding(.horizontal, 20)
                }
                .scrollIndicators(.hidden)
                .appearIn(0.06)

                SectionTitle(title: kind == .roulette ? "Tables" : "Machines", trailing: "\(venues.count)")
                    .padding(.top, 4)
                    .padding(.horizontal, 20)

                VStack(spacing: 12) {
                    ForEach(Array(venues.enumerated()), id: \.element.id) { i, v in
                        NavigationLink(value: Route.booking(v.id)) {
                            VenueRow(venue: v)
                        }
                        .buttonStyle(PressScale())
                        .appearIn(0.1 + Double(i) * 0.05)
                        .transition(.asymmetric(insertion: .opacity.combined(with: .move(edge: .trailing)),
                                                removal: .opacity))
                    }
                }
                .padding(.horizontal, 20)
            }
        }
        .scrollIndicators(.hidden)
        .contentMargins(.bottom, 40, for: .scrollContent)
        .safeAreaInset(edge: .top, spacing: 0) {
            LuxNavHeader(title: kind == .roulette ? "Roulette" : "Slots")
        }
        .luxScreen()
    }

    private var hero: some View {
        ZStack(alignment: .bottomLeading) {
            Color.clear
                .overlay(alignment: .topTrailing) {
                    if kind == .roulette {
                        RouletteWheel(rpm: 3, ball: true).frame(width: 300, height: 300).offset(x: 80, y: -60)
                    } else {
                        SlotMachineArt(active: true).frame(width: 150).offset(x: 16, y: 8)
                    }
                }
                .overlay {
                    LinearGradient(stops: [.init(color: Lux.bg1, location: 0.25), .init(color: Lux.bg1.opacity(0), location: 0.85)],
                                   startPoint: .leading, endPoint: .trailing)
                }
            VStack(alignment: .leading, spacing: 4) {
                Text(kind == .roulette ? "Main Hall · Salon Privé" : "Gold Gallery · Emerald Room").luxLabel(size: 10)
                Text(kind == .roulette ? "Roulette" : "Slots").font(LuxFont.display(36)).foregroundStyle(Lux.ivory)
                Text(kind == .roulette ? "Choose a table and a seat" : "30-minute sessions, just for you")
                    .font(LuxFont.text(14)).foregroundStyle(Lux.muted)
            }
            .padding(20)
        }
        .frame(height: 180)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .luxCard(radius: 22, corners: true)
    }
}

struct VenueRow: View {
    let venue: Venue
    @Environment(AppStore.self) private var store

    private func freeText(_ n: Int) -> String {
        venue.kind == .roulette
            ? "\(n) \(plural(n, "seat", "seats")) free today"
            : "\(n) \(plural(n, "session", "sessions")) free today"
    }

    var body: some View {
        let now = Date.now
        let mine = store.myBookings
        let others = store.othersBookings
        let free = venue.kind == .roulette
            ? BookingRules.slots(on: now).reduce(0) { acc, start in
                acc + BookingRules.freeSeats(venue: venue, start: start, now: now, mine: mine, others: others).count
              }
            : BookingRules.availableCount(venue: venue, on: now, now: now, mine: mine, others: others)
        HStack(spacing: 14) {
            if venue.kind == .slot {
                MiniReels(symbols: venue.symbols, height: 34)
            } else {
                Medallion(glyph: .roulette, size: 48)
            }
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(venue.name).font(LuxFont.text(17, .demibold)).foregroundStyle(Lux.ivory)
                    if store.isFavorite(venue.id) {
                        LuxIcon(.heart, size: 12, color: Lux.g2, fill: Lux.g2)
                    }
                }
                Text(venue.hall).font(LuxFont.text(13)).foregroundStyle(Lux.muted)
                Text(free > 0 ? freeText(free) : "Fully booked today")
                    .font(LuxFont.text(12, .demibold))
                    .foregroundStyle(free > 0 ? Lux.sage : Lux.wine.opacity(0.85))
                    .padding(.top, 2)
            }
            Spacer()
            LuxIcon(.chevronRight, size: 16, color: Lux.g2)
        }
        .padding(14)
        .luxCard(radius: 18)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

struct FavoritesView: View {
    @Environment(AppStore.self) private var store
    @Environment(Router.self) private var router

    var body: some View {
        let favs = (store.member?.favorites ?? []).compactMap(Catalog.venue)
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Favourites").font(LuxFont.display(36)).foregroundStyle(Lux.ivory).appearIn(0)
                if favs.isEmpty {
                    EmptyStateView(glyph: .heart, title: "Nothing here yet",
                                   message: "Tap the heart on a table or machine when booking — it will appear here.",
                                   actionTitle: "Choose a table") {
                        router.floorPath = [.tables]
                        router.clubPath = []
                        router.tab = .floor
                    }
                    .appearIn(0.1)
                } else {
                    ForEach(Array(favs.enumerated()), id: \.element.id) { i, v in
                        NavigationLink(value: Route.booking(v.id)) { VenueRow(venue: v) }
                            .buttonStyle(PressScale())
                            .appearIn(0.05 * Double(i + 1))
                    }
                }
            }
            .padding(.horizontal, 20)
        }
        .contentMargins(.bottom, 40, for: .scrollContent)
        .safeAreaInset(edge: .top, spacing: 0) { LuxNavHeader(title: "Favourites") }
        .luxScreen()
    }
}

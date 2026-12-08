import SwiftUI

struct FloorView: View {
    @Environment(AppStore.self) private var store
    @Environment(Router.self) private var router

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header.appearIn(0)
                NextVisitCard().appearIn(0.08)
                DecoDivider().padding(.vertical, 2).appearIn(0.14)

                Button { router.floorPath.append(.tables) } label: { CategoryCard(kind: .roulette) }
                    .buttonStyle(PressScale())
                    .appearIn(0.2)
                Button { router.floorPath.append(.machines) } label: { CategoryCard(kind: .slot) }
                    .buttonStyle(PressScale())
                    .appearIn(0.28)

                Button {
                    router.tab = .club
                    router.clubPath = [.rewards]
                } label: { BalanceStrip() }
                    .buttonStyle(PressScale())
                    .appearIn(0.36)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
        }
        .scrollIndicators(.hidden)
        .contentMargins(.bottom, 120, for: .scrollContent)
        .luxScreen()
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                Text(Fmt.greeting()).luxLabel()
                Text(store.member?.firstName ?? "Guest")
                    .font(LuxFont.display(34))
                    .foregroundStyle(Lux.ivory)
            }
            Spacer()
            CircleIconButton(.heart, label: "Favourites") { router.floorPath.append(.favorites) }
        }
    }
}

// MARK: - Next visit

struct NextVisitCard: View {
    @Environment(AppStore.self) private var store
    @Environment(Router.self) private var router

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { tl in
            let now = tl.date
            if let b = store.upcoming(now: now).first, let v = b.venue {
                let live = b.phase(now) == .live
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text("Next visit").luxLabel()
                        Spacer()
                        StatusChip(text: live ? "Happening now" : Fmt.relativeDay(b.start, now: now),
                                   color: live ? Lux.g1 : Lux.sage, pulse: live)
                    }
                    Text(v.name)
                        .font(LuxFont.display(29))
                        .foregroundStyle(Lux.ivory)
                    HStack(spacing: 8) {
                        LuxIcon(.clock, size: 16, color: Lux.g2)
                        Text(Fmt.range(b.start)).foregroundStyle(Lux.ivory.opacity(0.9))
                        Rhombus().fill(Lux.g2).frame(width: 5, height: 7)
                        Text(v.hall + (b.seat.map { " · seat \($0)" } ?? ""))
                            .foregroundStyle(Lux.muted)
                    }
                    .font(LuxFont.text(14, .medium))

                    if live {
                        Text("Session until \(Fmt.time(b.end)). Enjoy the game!")
                            .font(LuxFont.text(14))
                            .foregroundStyle(Lux.g1)
                    } else {
                        Countdown(target: b.start, now: now)
                    }

                    Button { router.showPass(b.id) } label: {
                        HStack(spacing: 10) {
                            LuxIcon(.qr, size: 18, color: Lux.ink, lineWidth: 1.6)
                            Text("Show pass")
                        }
                    }
                    .buttonStyle(GoldButtonStyle(height: 50))
                }
                .padding(20)
                .luxCard(corners: true)
                .transition(.opacity)
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Next visit").luxLabel()
                    Text("Your evening is free").font(LuxFont.display(28)).foregroundStyle(Lux.ivory)
                    Text("Choose a table or a machine — we'll hold your seat.")
                        .font(LuxFont.text(14)).foregroundStyle(Lux.muted).lineSpacing(3)
                    HStack(spacing: 10) {
                        Button("Roulette") { router.floorPath.append(.tables) }.buttonStyle(GoldButtonStyle(height: 48))
                        Button("Slots") { router.floorPath.append(.machines) }.buttonStyle(GhostButtonStyle(height: 48))
                    }
                    .padding(.top, 4)
                }
                .padding(20)
                .luxCard(corners: true)
            }
        }
    }
}

struct Countdown: View {
    let target: Date
    let now: Date

    var body: some View {
        let s = max(0, Int(target.timeIntervalSince(now)))
        let units: [(Int, String)] = s >= 86_400
            ? [(s / 86_400, "days"), ((s % 86_400) / 3600, "hrs"), ((s % 3600) / 60, "min")]
            : [(s / 3600, "hrs"), ((s % 3600) / 60, "min"), (s % 60, "sec")]
        HStack(spacing: 0) {
            ForEach(0..<3, id: \.self) { i in
                VStack(spacing: 2) {
                    Text(String(format: "%02d", units[i].0))
                        .font(LuxFont.display(30))
                        .monospacedDigit()
                        .foregroundStyle(Lux.gold)
                        .contentTransition(.numericText(countsDown: true))
                    Text(units[i].1).luxLabel(Lux.muted, size: 9)
                }
                .frame(maxWidth: .infinity)
                if i < 2 {
                    Text(":").font(LuxFont.display(22)).foregroundStyle(Lux.g3).offset(y: -8)
                }
            }
        }
        .animation(.snappy(duration: 0.35), value: s)
        .padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.black.opacity(0.25)))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Lux.g2.opacity(0.12), lineWidth: 0.75))
        .accessibilityElement()
        .accessibilityLabel("Starts in: \(units.map { "\($0.0) \($0.1)" }.joined(separator: " "))")
    }
}

// MARK: - Category cards

struct CategoryCard: View {
    let kind: VenueKind

    var body: some View {
        let count = Catalog.venues(kind).count
        ZStack(alignment: .bottomLeading) {
            Color.clear
                .overlay(alignment: .topTrailing) {
                    if kind == .roulette {
                        RouletteWheel(rpm: 2.5, ball: true)
                            .frame(width: 270, height: 270)
                            .offset(x: 70, y: -50)
                    } else {
                        SlotMachineArt(active: true)
                            .frame(width: 140)
                            .offset(x: -62, y: 4)
                    }
                }
                .overlay {
                    LinearGradient(stops: [.init(color: Lux.bg1, location: 0.3), .init(color: Lux.bg1.opacity(0), location: 0.85)],
                                   startPoint: .leading, endPoint: .trailing)
                }

            VStack(alignment: .leading, spacing: 4) {
                Text(kind == .roulette
                     ? "\(count) \(plural(count, "table", "tables"))"
                     : "\(count) \(plural(count, "machine", "machines"))")
                    .luxLabel()
                Text(kind == .roulette ? "Roulette" : "Slots")
                    .font(LuxFont.display(32))
                    .foregroundStyle(Lux.ivory)
                Text(kind == .roulette ? "Pick your seat at the table" : "Reserve your machine")
                    .font(LuxFont.text(14)).foregroundStyle(Lux.muted)
            }
            .padding(20)

            LuxIcon(.arrowUpRight, size: 18)
                .frame(width: 44, height: 44)
                .background(Circle().fill(Lux.bg0.opacity(0.6)))
                .overlay(Circle().strokeBorder(Lux.hairline, lineWidth: 0.85))
                .padding(16)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
        }
        .frame(height: 172)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .luxCard(radius: 22)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

struct BalanceStrip: View {
    @Environment(AppStore.self) private var store
    var body: some View {
        HStack(spacing: 14) {
            Medallion(glyph: .sparkle, size: 44)
            VStack(alignment: .leading, spacing: 3) {
                Text("Club balance").luxLabel(Lux.muted, size: 10)
                HStack(spacing: 6) {
                    Text("\(store.member?.points ?? 0)")
                        .font(LuxFont.display(22))
                        .foregroundStyle(Lux.gold)
                        .contentTransition(.numericText())
                    Text("points · \(store.tier.title)")
                        .font(LuxFont.text(14, .medium)).foregroundStyle(Lux.ivory.opacity(0.85))
                }
            }
            Spacer()
            LuxIcon(.chevronRight, size: 16, color: Lux.g2)
        }
        .padding(16)
        .luxCard()
    }
}

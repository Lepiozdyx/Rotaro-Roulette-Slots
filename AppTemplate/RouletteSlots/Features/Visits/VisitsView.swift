import SwiftUI

struct VisitsView: View {
    @Environment(AppStore.self) private var store
    @Environment(Router.self) private var router
    @State private var mode = 0
    @State private var cancelTarget: Booking?
    @State private var errorText: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Visits").luxLabel()
                    Text("Your visits").font(LuxFont.display(38)).foregroundStyle(Lux.ivory)
                }
                .appearIn(0)

                LuxSegmented(options: [(0, "Upcoming"), (1, "History")], selection: $mode)
                    .appearIn(0.05)

                TimelineView(.periodic(from: .now, by: 30)) { tl in
                    let list = mode == 0 ? store.upcoming(now: tl.date) : store.history(now: tl.date)
                    Group {
                        if list.isEmpty {
                            EmptyStateView(
                                glyph: mode == 0 ? .calendar : .clock,
                                title: mode == 0 ? "No upcoming visits" : "No history yet",
                                message: mode == 0 ? "Book a table or a machine — your visit and QR pass will appear here."
                                                   : "Completed and cancelled visits will appear here.",
                                actionTitle: mode == 0 ? "Choose a game" : nil,
                                action: mode == 0 ? { router.tab = .floor } : nil)
                        } else {
                            LazyVStack(spacing: 14) {
                                ForEach(Array(list.enumerated()), id: \.element.id) { i, b in
                                    VisitCard(booking: b, now: tl.date,
                                              onPass: { router.showPass(b.id) },
                                              onReschedule: { router.visitsPath.append(.reschedule(b.id)) },
                                              onCancel: { cancelTarget = b })
                                        .appearIn(0.08 + Double(i) * 0.05)
                                        .transition(.asymmetric(insertion: .opacity,
                                                                removal: .scale(scale: 0.9).combined(with: .opacity)))
                                }
                            }
                        }
                    }
                    .id(mode)
                    .transition(.opacity.combined(with: .offset(x: mode == 0 ? -20 : 20)))
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .animation(.spring(response: 0.45, dampingFraction: 0.85), value: mode)
        }
        .scrollIndicators(.hidden)
        .contentMargins(.bottom, 120, for: .scrollContent)
        .confirmationDialog("Cancel this visit?",
                            isPresented: Binding(get: { cancelTarget != nil }, set: { if !$0 { cancelTarget = nil } }),
                            titleVisibility: .visible,
                            presenting: cancelTarget) { b in
            Button("Cancel visit", role: .destructive) {
                do {
                    try withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) { try store.cancel(b.id) }
                    Haptics.warning()
                } catch {
                    errorText = error.localizedDescription
                }
            }
            Button("Keep it", role: .cancel) {}
        } message: { b in
            Text("\(b.venue?.name ?? "") · \(Fmt.dayShort(b.start)), \(Fmt.range(b.start))")
        }
        .alert("Something went wrong", isPresented: Binding(get: { errorText != nil }, set: { if !$0 { errorText = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorText ?? "")
        }
        .luxScreen()
    }
}

struct VisitCard: View {
    let booking: Booking
    let now: Date
    let onPass: () -> Void
    let onReschedule: () -> Void
    let onCancel: () -> Void

    var body: some View {
        let phase = booking.phase(now)
        let venue = booking.venue
        let canModify = BookingRules.canModify(booking, now: now)
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 14) {
                if let venue, venue.kind == .slot {
                    MiniReels(symbols: venue.symbols, height: 30)
                } else {
                    Medallion(glyph: .roulette, size: 46)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(venue?.name ?? "—").font(LuxFont.text(18, .demibold)).foregroundStyle(Lux.ivory)
                    Text((venue?.hall ?? "") + (booking.seat.map { " · seat \($0)" } ?? ""))
                        .font(LuxFont.text(14)).foregroundStyle(Lux.muted)
                    chip(phase).padding(.top, 6)
                }
                Spacer(minLength: 0)
            }
            HStack(spacing: 8) {
                LuxIcon(.clock, size: 16, color: Lux.g2)
                Text("\(Fmt.dayShort(booking.start)) · \(Fmt.range(booking.start))")
                    .font(LuxFont.text(15, .medium)).foregroundStyle(Lux.ivory.opacity(0.88))
                    .lineLimit(1).minimumScaleFactor(0.8)
            }

            switch phase {
            case .upcoming, .live:
                Button(action: onPass) {
                    HStack(spacing: 10) {
                        LuxIcon(.qr, size: 18, color: Lux.ink, lineWidth: 1.6)
                        Text("Show pass")
                    }
                }
                .buttonStyle(GoldButtonStyle(height: 50))
                if phase == .upcoming {
                    HStack(spacing: 12) {
                        Button("Reschedule") { Haptics.tap(); onReschedule() }
                            .buttonStyle(GhostButtonStyle(height: 48))
                            .disabled(!canModify)
                        Button("Cancel") { Haptics.tap(); onCancel() }
                            .buttonStyle(GhostButtonStyle(height: 48, color: Lux.wine))
                            .disabled(!canModify)
                    }
                    if !canModify {
                        Text("Visits can be changed up to 30 minutes before the start")
                            .font(LuxFont.text(12)).foregroundStyle(Lux.muted)
                    }
                }
            case .completed:
                HStack(spacing: 6) {
                    LuxIcon(.sparkle, size: 14, color: Lux.g2)
                    Text("+\(BookingRules.pointsPerVisit) points earned").font(LuxFont.text(13, .demibold)).foregroundStyle(Lux.g1)
                }
            case .cancelled:
                EmptyView()
            }
        }
        .padding(18)
        .luxCard()
        .opacity(phase == .cancelled ? 0.6 : 1)
    }

    @ViewBuilder private func chip(_ phase: Booking.Phase) -> some View {
        switch phase {
        case .upcoming: StatusChip(text: "Booked", color: Lux.sage)
        case .live: StatusChip(text: "Happening now", color: Lux.g1, pulse: true)
        case .completed: StatusChip(text: "Completed", color: Lux.muted)
        case .cancelled: StatusChip(text: "Cancelled", color: Lux.wine)
        }
    }
}

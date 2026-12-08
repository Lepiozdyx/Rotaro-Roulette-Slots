import SwiftUI

struct BookingView: View {
    let venue: Venue
    var rescheduling: Booking? = nil

    @Environment(AppStore.self) private var store
    @Environment(Router.self) private var router

    @State private var day: Date
    @State private var slot: Date?
    @State private var seat: Int?
    @State private var showConfirm = false
    @State private var success: Booking?
    @State private var errorText: String?
    @State private var now = Date()
    @Namespace private var ns

    init(venue: Venue, rescheduling: Booking? = nil) {
        self.venue = venue
        self.rescheduling = rescheduling
        _day = State(initialValue: Fmt.cal.startOfDay(for: rescheduling?.start ?? .now))
        _slot = State(initialValue: rescheduling?.start)
        _seat = State(initialValue: rescheduling?.seat)
    }

    private var isRoulette: Bool { venue.kind == .roulette }
    private var ready: Bool { slot != nil && (!isRoulette || seat != nil) }

    var body: some View {
        let mine = store.myBookings
        let others = store.othersBookings
        let slots = BookingRules.slots(on: day).map { start in
            (start: start, state: BookingRules.slotState(venue: venue, start: start, now: now, mine: mine,
                                                       others: others, excluding: rescheduling?.id))
        }
        let freeCount = slots.count { $0.state == .available }
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                hero.appearIn(0)

                SectionTitle(title: "Date", trailing: Fmt.monthYear(day))
                    .padding(.horizontal, 20).padding(.top, 26).padding(.bottom, 12)
                dateStrip.appearIn(0.06)

                SectionTitle(title: "Time", trailing: freeCount > 0 ? "\(freeCount) free" : "Fully booked")
                    .padding(.horizontal, 20).padding(.top, 26).padding(.bottom, 12)
                slotGrid(slots)
                    .padding(.horizontal, 20)
                    .id(day)
                    .transition(.opacity.combined(with: .scale(scale: 0.98)))
                    .appearIn(0.12)

                if isRoulette, let slot {
                    let freeSeats = freeSeatsFor(slot)
                    VStack(alignment: .leading, spacing: 12) {
                        SectionTitle(title: "Seat", trailing: "\(freeSeats.count) of \(venue.seats) free")
                        TableSeatsView(seats: venue.seats, free: freeSeats, selected: $seat)
                            .padding(.vertical, 6)
                            .luxCard()
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 26)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                legend.padding(.horizontal, 20).padding(.top, 18)
            }
            .animation(.spring(response: 0.5, dampingFraction: 0.85), value: slot != nil)
        }
        .scrollIndicators(.hidden)
        .contentMargins(.bottom, 30, for: .scrollContent)
        .safeAreaInset(edge: .top, spacing: 0) {
            LuxNavHeader(title: rescheduling == nil ? "Booking" : "Reschedule") {
                CircleIconButton(.heart, filled: store.isFavorite(venue.id),
                                 label: store.isFavorite(venue.id) ? "Remove from favourites" : "Add to favourites") {
                    store.toggleFavorite(venue.id)
                }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { summaryBar }
        .sheet(isPresented: $showConfirm) {
            ConfirmSheet(venue: venue, start: slot ?? .now, seat: seat, isReschedule: rescheduling != nil) {
                showConfirm = false
                commit()
            }
            .presentationDetents([.height(isRoulette ? 520 : 480)])
            .presentationBackground(Lux.bg1)
            .presentationCornerRadius(28)
            .presentationDragIndicator(.visible)
        }
        .overlay {
            if let success {
                SuccessOverlay(booking: success, venue: venue, isReschedule: rescheduling != nil,
                               onPass: { router.showPass(success.id) },
                               onDone: { withAnimation { router.popToRoot() } })
                    .transition(.opacity)
            }
        }
        .onReceive(Timer.publish(every: 30, on: .main, in: .common).autoconnect()) { now = $0 }
        .luxScreen()
    }

    // MARK: Hero

    private var hero: some View {
        HStack(spacing: 16) {
            Group {
                if isRoulette {
                    RouletteWheel(rpm: 4, ball: true).frame(width: 118, height: 118)
                } else {
                    SlotMachineArt(active: true).frame(width: 112)
                }
            }
            VStack(alignment: .leading, spacing: 6) {
                Text(venue.hall).luxLabel(size: 10)
                Text(venue.name)
                    .font(LuxFont.display(30))
                    .foregroundStyle(Lux.ivory)
                    .lineLimit(2)
                    .minimumScaleFactor(0.75)
                Text(venue.detail).font(LuxFont.text(13)).foregroundStyle(Lux.muted)
                Text(isRoulette ? "30-minute session · \(venue.seats) seats" : "30-minute session · one guest")
                    .font(LuxFont.text(12, .demibold))
                    .foregroundStyle(Lux.g1.opacity(0.85))
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .luxCard(corners: true)
        .padding(.horizontal, 20)
        .padding(.top, 4)
    }

    // MARK: Date strip

    private var dateStrip: some View {
        let visitDays = Set(store.upcoming(now: now).map { Fmt.cal.startOfDay(for: $0.start) })
        return ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: 10) {
                    ForEach(BookingRules.days(from: now), id: \.self) { d in
                        let on = Fmt.cal.isDate(d, inSameDayAs: day)
                        let hasVisit = visitDays.contains(d)
                        Button {
                            Haptics.select()
                            withAnimation(.spring(response: 0.42, dampingFraction: 0.8)) {
                                day = d
                                if let s = slot, !Fmt.cal.isDate(s, inSameDayAs: d) { slot = nil; seat = nil }
                            }
                        } label: {
                            VStack(spacing: 3) {
                                Text(Fmt.weekday(d)).luxLabel(on ? Lux.ink.opacity(0.7) : Lux.muted, size: 10)
                                Text(Fmt.dayNumber(d)).font(LuxFont.display(27)).foregroundStyle(on ? Lux.ink : Lux.ivory)
                                Text(Fmt.monthShort(d)).font(LuxFont.text(10, .medium)).foregroundStyle(on ? Lux.ink.opacity(0.7) : Lux.muted)
                            }
                            .frame(width: 60, height: 86)
                            .background {
                                if on {
                                    RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Lux.gold)
                                        .shadow(color: Lux.g2.opacity(0.35), radius: 10, y: 5)
                                        .matchedGeometryEffect(id: "day", in: ns)
                                } else {
                                    RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Lux.card.opacity(0.75))
                                }
                            }
                            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(Lux.g2.opacity(on ? 0 : 0.22), lineWidth: 0.75))
                            .overlay(alignment: .bottom) {
                                if hasVisit {
                                    Circle().fill(on ? Lux.ink : Lux.sage).frame(width: 4, height: 4).offset(y: -6)
                                }
                            }
                        }
                        .buttonStyle(PressScale(scale: 0.94))
                        .id(d)
                        .accessibilityLabel(Fmt.dayLong(d))
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 4)
            }
            .scrollIndicators(.hidden)
            .onAppear { proxy.scrollTo(day, anchor: .center) }
        }
    }

    // MARK: Slots

    private func slotGrid(_ slots: [(start: Date, state: SlotState)]) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 9), count: 4), spacing: 9) {
            ForEach(slots, id: \.start) { s, st in
                let on = slot == s
                Button {
                    Haptics.select()
                    withAnimation(.spring(response: 0.36, dampingFraction: 0.68)) {
                        slot = s
                        if isRoulette, let current = seat, !freeSeatsFor(s).contains(current) { seat = nil }
                    }
                } label: {
                    SlotCell(time: Fmt.time(s), state: st, selected: on, ns: ns)
                }
                .buttonStyle(PressScale(scale: 0.93))
                .disabled(st != .available)
                .accessibilityLabel(Fmt.time(s))
                .accessibilityValue(slotA11y(st, on))
            }
        }
    }

    private func freeSeatsFor(_ s: Date) -> Set<Int> {
        Set(BookingRules.freeSeats(venue: venue, start: s, now: now, mine: store.myBookings,
                                   others: store.othersBookings, excluding: rescheduling?.id))
    }

    private func slotA11y(_ st: SlotState, _ on: Bool) -> String {
        if on { return "Selected" }
        switch st {
        case .available: return "Available"
        case .past: return "Past"
        case .taken: return "Taken"
        case .mine: return "You have another visit"
        }
    }

    private var legend: some View {
        HStack(spacing: 16) {
            legendItem(AnyView(RoundedRectangle(cornerRadius: 3).fill(Lux.gold)), "Selected")
            legendItem(AnyView(LuxIcon(.lock, size: 11, color: Lux.muted)), "Taken")
            legendItem(AnyView(RoundedRectangle(cornerRadius: 3).strokeBorder(Lux.sage, lineWidth: 1)), "Your visit")
        }
        .font(LuxFont.text(12))
        .foregroundStyle(Lux.muted)
    }

    private func legendItem(_ swatch: AnyView, _ title: String) -> some View {
        HStack(spacing: 6) {
            swatch.frame(width: 12, height: 12)
            Text(title)
        }
    }

    // MARK: Summary bar

    private var summaryBar: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(slot.map { Fmt.dayShort($0) } ?? "Choose a time")
                    .luxLabel(Lux.muted, size: 10)
                Text(slot.map { Fmt.range($0) } ?? "— : —")
                    .font(LuxFont.display(23))
                    .foregroundStyle(Lux.ivory)
                    .contentTransition(.numericText())
                if isRoulette {
                    Text(seat.map { "Seat \($0)" } ?? "No seat selected")
                        .font(LuxFont.text(12, .demibold))
                        .foregroundStyle(seat == nil ? Lux.muted : Lux.g1)
                        .contentTransition(.numericText())
                }
            }
            .animation(.snappy, value: slot)
            .animation(.snappy, value: seat)
            Spacer(minLength: 0)
            Button {
                Haptics.tap()
                showConfirm = true
            } label: {
                Text(rescheduling == nil ? "Book" : "Reschedule")
            }
            .buttonStyle(GoldButtonStyle(height: 52))
            .frame(width: 172)
            .disabled(!ready)
        }
        .padding(16)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .luxCard(radius: 22)
        .overlay(alignment: .top) {
            if let errorText {
                Text(errorText)
                    .font(LuxFont.text(13, .medium))
                    .foregroundStyle(Lux.ivory)
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .background(Capsule().fill(Lux.ruby))
                    .offset(y: -54)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 6)
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: errorText)
    }

    // MARK: Commit

    private func commit() {
        guard let slot else { return }
        do {
            let b: Booking
            if let rescheduling {
                b = try store.reschedule(rescheduling.id, to: slot, seat: seat)
            } else {
                b = try store.book(venue: venue, seat: seat, start: slot)
            }
            Task {
                try? await Task.sleep(for: .milliseconds(380))
                Haptics.success()
                withAnimation(.easeOut(duration: 0.35)) { success = b }
            }
        } catch {
            Haptics.warning()
            errorText = error.localizedDescription
            Task {
                try? await Task.sleep(for: .seconds(3))
                errorText = nil
            }
        }
    }
}

// MARK: - Slot cell

private struct SlotCell: View {
    let time: String
    let state: SlotState
    let selected: Bool
    let ns: Namespace.ID

    var body: some View {
        VStack(spacing: 2) {
            Text(time)
                .font(LuxFont.text(14, selected ? .bold : .demibold))
                .strikethrough(state == .past, color: Lux.g2.opacity(0.5))
            if state == .taken {
                LuxIcon(.lock, size: 10, color: Lux.muted)
            } else if state == .mine {
                Text("your visit").font(LuxFont.text(8.5, .demibold)).textCase(.uppercase)
            }
        }
        .foregroundStyle(foreground)
        .frame(maxWidth: .infinity, minHeight: 48)
        .background {
            if selected {
                RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Lux.gold)
                    .shadow(color: Lux.g2.opacity(0.4), radius: 10, y: 4)
                    .matchedGeometryEffect(id: "slot", in: ns)
            } else {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(state == .available ? Lux.card.opacity(0.8) : Color.black.opacity(0.18))
            }
        }
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(border, lineWidth: 0.8))
        .scaleEffect(selected ? 1.05 : 1)
        .opacity(state == .past ? 0.35 : 1)
    }

    private var foreground: Color {
        if selected { return Lux.ink }
        switch state {
        case .available: return Lux.ivory
        case .mine: return Lux.sage
        default: return Lux.muted.opacity(0.6)
        }
    }

    private var border: Color {
        if selected { return .clear }
        switch state {
        case .available: return Lux.g2.opacity(0.25)
        case .mine: return Lux.sage.opacity(0.7)
        default: return Lux.g2.opacity(0.08)
        }
    }
}

// MARK: - Roulette table seat map

struct TableSeatsView: View {
    let seats: Int
    let free: Set<Int>
    @Binding var selected: Int?

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let center = CGPoint(x: w / 2, y: h * 0.4)
            ZStack {
                // Felt table
                Ellipse()
                    .fill(RadialGradient(colors: [Color(hex: 0x247A50), Color(hex: 0x0F3D27)],
                                         center: .center, startRadius: 0, endRadius: w * 0.42))
                    .overlay(Ellipse().strokeBorder(Lux.metal, lineWidth: 5))
                    .overlay(Ellipse().inset(by: 12).stroke(Lux.g2.opacity(0.35), style: StrokeStyle(lineWidth: 0.75, dash: [3, 4])))
                    .frame(width: w * 0.74, height: h * 0.6)
                    .position(center)
                    .shadow(color: .black.opacity(0.45), radius: 14, y: 8)

                RouletteWheel(rpm: 3, ball: false)
                    .frame(width: h * 0.24, height: h * 0.24)
                    .position(x: center.x, y: center.y - h * 0.14)

                NumberGridMini()
                    .frame(width: w * 0.36, height: h * 0.13)
                    .position(x: center.x, y: center.y + h * 0.09)

                Text("Croupier").luxLabel(Lux.muted, size: 9)
                    .position(x: center.x, y: 10)

                ForEach(1...seats, id: \.self) { n in
                    let t = seats > 1 ? Double(n - 1) / Double(seats - 1) : 0.5
                    let a = (162.0 - 144.0 * t) * .pi / 180
                    SeatButton(number: n, isFree: free.contains(n), isSelected: selected == n) {
                        Haptics.soft()
                        withAnimation(.spring(response: 0.38, dampingFraction: 0.6)) { selected = n }
                    }
                    .position(x: center.x + w * 0.45 * cos(a), y: center.y + h * 0.5 * sin(a))
                }
            }
        }
        .frame(height: 290)
    }
}

private struct SeatButton: View {
    let number: Int
    let isFree: Bool
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                if isSelected { PulseRing(color: Lux.g1).frame(width: 46, height: 46) }
                Circle()
                    .fill(isSelected ? AnyShapeStyle(Lux.gold)
                          : isFree ? AnyShapeStyle(Lux.bg0.opacity(0.85)) : AnyShapeStyle(Color.black.opacity(0.35)))
                    .overlay(Circle().strokeBorder(isSelected ? Color.white.opacity(0.5) : Lux.g2.opacity(isFree ? 0.6 : 0.15),
                                                   lineWidth: 1))
                    .frame(width: 46, height: 46)
                    .shadow(color: isSelected ? Lux.g2.opacity(0.6) : .clear, radius: 10)
                if isFree || isSelected {
                    Text("\(number)")
                        .font(LuxFont.display(20))
                        .foregroundStyle(isSelected ? Lux.ink : Lux.ivory)
                } else {
                    LuxIcon(.lock, size: 15, color: Lux.muted.opacity(0.6))
                }
            }
            .scaleEffect(isSelected ? 1.12 : 1)
        }
        .buttonStyle(PressScale(scale: 0.9))
        .disabled(!isFree)
        .accessibilityLabel("Seat \(number)")
        .accessibilityValue(isSelected ? "Selected" : isFree ? "Available" : "Taken")
    }
}

// MARK: - Confirm & success

private struct ConfirmSheet: View {
    let venue: Venue
    let start: Date
    let seat: Int?
    let isReschedule: Bool
    let onConfirm: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 16) {
            Text(isReschedule ? "Confirm reschedule" : "Confirm booking").luxLabel()
                .padding(.top, 28)
            Text(venue.name).font(LuxFont.display(32)).foregroundStyle(Lux.ivory)
                .multilineTextAlignment(.center)
            DecoDivider(width: 160)
            VStack(spacing: 14) {
                InfoRow(glyph: .pin, title: "Room", value: venue.hall)
                InfoRow(glyph: .calendar, title: "Date", value: Fmt.dayLong(start))
                InfoRow(glyph: .clock, title: "Time", value: Fmt.range(start))
                if let seat { InfoRow(glyph: .chip, title: "Seat", value: "No. \(seat)") }
                InfoRow(glyph: .sparkle, title: "Points", value: "+\(BookingRules.pointsPerVisit) after the visit")
            }
            .padding(18)
            .luxCard()
            Spacer(minLength: 0)
            Button(action: onConfirm) { Text("Confirm") }
                .buttonStyle(GoldButtonStyle())
            Button("Change") { dismiss() }
                .font(LuxFont.text(15, .demibold))
                .foregroundStyle(Lux.g1)
                .padding(.bottom, 8)
        }
        .padding(.horizontal, 22)
        .background(FeltBackground())
    }
}

struct SuccessOverlay: View {
    let booking: Booking
    let venue: Venue
    let isReschedule: Bool
    let onPass: () -> Void
    let onDone: () -> Void

    @State private var ring: CGFloat = 0
    @State private var check: CGFloat = 0
    @State private var card = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.6).ignoresSafeArea()
            FallingChips().ignoresSafeArea()
            VStack(spacing: 16) {
                ZStack {
                    Circle().stroke(Lux.g2.opacity(0.2), lineWidth: 1)
                    Circle().trim(from: 0, to: ring)
                        .stroke(Lux.gold, style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    CheckShape().trim(from: 0, to: check)
                        .stroke(Lux.gold, style: StrokeStyle(lineWidth: 3.2, lineCap: .round, lineJoin: .round))
                        .frame(width: 46, height: 46)
                }
                .frame(width: 112, height: 112)
                .padding(.top, 8)

                Text(isReschedule ? "Visit rescheduled" : "Your seat is reserved")
                    .font(LuxFont.display(34)).foregroundStyle(Lux.ivory)
                VStack(spacing: 4) {
                    Text(venue.name).font(LuxFont.text(17, .demibold)).foregroundStyle(Lux.g1)
                    Text("\(Fmt.dayLong(booking.start)) · \(Fmt.range(booking.start))")
                        .font(LuxFont.text(14)).foregroundStyle(Lux.muted)
                    if let seat = booking.seat {
                        Text("\(venue.hall) · seat \(seat)").font(LuxFont.text(14)).foregroundStyle(Lux.muted)
                    }
                }
                .multilineTextAlignment(.center)
                Text("We'll remind you an hour before. Show your QR pass at the entrance.")
                    .font(LuxFont.text(13)).foregroundStyle(Lux.muted.opacity(0.85))
                    .multilineTextAlignment(.center).padding(.top, 2)

                Button(action: onPass) {
                    HStack(spacing: 10) {
                        LuxIcon(.qr, size: 18, color: Lux.ink, lineWidth: 1.6)
                        Text("Show pass")
                    }
                }
                .buttonStyle(GoldButtonStyle())
                .padding(.top, 6)
                Button("Done", action: onDone).buttonStyle(GhostButtonStyle())
            }
            .padding(24)
            .luxCard(radius: 28, corners: true)
            .padding(.horizontal, 22)
            .scaleEffect(card ? 1 : 0.88)
            .opacity(card ? 1 : 0)
        }
        .onAppear {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.78)) { card = true }
            withAnimation(.easeInOut(duration: 0.7).delay(0.2)) { ring = 1 }
            withAnimation(.easeOut(duration: 0.4).delay(0.75)) { check = 1 }
        }
    }
}

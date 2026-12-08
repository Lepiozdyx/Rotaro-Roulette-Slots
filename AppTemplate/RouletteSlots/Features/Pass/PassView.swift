import SwiftUI

struct PassView: View {
    @Environment(AppStore.self) private var store
    @Environment(Router.self) private var router
    @State private var mode = 0
    @State private var fullscreen: FullQR?

    struct FullQR: Identifiable {
        let id = UUID()
        let payload: String
        let title: String
        let subtitle: String
        let code: String
    }

    private var upcoming: [Booking] { store.upcoming() }
    private var current: Booking? {
        upcoming.first { $0.id == router.passBookingID } ?? upcoming.first
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Pass").luxLabel()
                    Text("Club entry").font(LuxFont.display(38)).foregroundStyle(Lux.ivory)
                    Text("Show the QR code at the entrance.").font(LuxFont.text(15)).foregroundStyle(Lux.muted)
                }
                .appearIn(0)

                LuxSegmented(options: [(0, "Visit"), (1, "Club card")], selection: $mode)
                    .appearIn(0.05)

                ZStack {
                    if mode == 0 {
                        visitPass.transition(.flip(-1))
                    } else {
                        clubPass.transition(.flip(1))
                    }
                }
                .animation(.spring(response: 0.6, dampingFraction: 0.82), value: mode)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
        }
        .scrollIndicators(.hidden)
        .contentMargins(.bottom, 120, for: .scrollContent)
        .fullScreenCover(item: $fullscreen) { q in
            FullScreenQRView(payload: q.payload, title: q.title, subtitle: q.subtitle, code: q.code)
        }
        .onChange(of: router.passBookingID) { _, id in
            if id != nil { withAnimation { mode = 0 } }
        }
        .luxScreen()
    }

    // MARK: Visit

    @ViewBuilder private var visitPass: some View {
        if let b = current, let v = b.venue {
            VStack(alignment: .leading, spacing: 14) {
                if upcoming.count > 1 {
                    Menu {
                        ForEach(upcoming) { item in
                            Button {
                                Haptics.select()
                                withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) { router.passBookingID = item.id }
                            } label: {
                                if item.id == b.id {
                                    Label(menuTitle(item), systemImage: "checkmark")
                                } else {
                                    Text(menuTitle(item))
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Text(menuTitle(b)).font(LuxFont.text(15, .demibold)).foregroundStyle(Lux.g1)
                            LuxIcon(.chevronUpDown, size: 15, color: Lux.g2)
                        }
                        .padding(.horizontal, 14).padding(.vertical, 10)
                        .background(Capsule().fill(Color.black.opacity(0.3)))
                        .overlay(Capsule().strokeBorder(Lux.g2.opacity(0.25), lineWidth: 0.75))
                    }
                }

                VisitTicket(booking: b, venue: v)
                    .id(b.id)
                    .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                            removal: .opacity))

                Button {
                    Haptics.tap()
                    fullscreen = FullQR(payload: QR.payload(for: b), title: v.name,
                                        subtitle: "\(Fmt.dayShort(b.start)) · \(Fmt.range(b.start))", code: b.pass)
                } label: {
                    HStack(spacing: 10) {
                        LuxIcon(.expand, size: 17, color: Lux.g1)
                        Text("Full screen")
                    }
                }
                .buttonStyle(GhostButtonStyle())
            }
        } else {
            EmptyStateView(glyph: .ticket, title: "No active passes",
                           message: "Your pass appears right after booking. Without a booking, use your club card.",
                           actionTitle: "Book now") { router.tab = .floor }
        }
    }

    private func menuTitle(_ b: Booking) -> String {
        "\(b.venue?.name ?? "") · \(Fmt.dayNumber(b.start)) \(Fmt.monthShort(b.start)), \(Fmt.time(b.start))"
    }

    // MARK: Club card

    @ViewBuilder private var clubPass: some View {
        if let m = store.member {
            VStack(spacing: 16) {
                ClubCardView(member: m, tier: store.tier)
                VStack(spacing: 12) {
                    if let img = QR.image(QR.payload(for: m)) {
                        Image(uiImage: img).interpolation(.none).resizable().scaledToFit()
                            .frame(width: 170, height: 170)
                            .overlay(ScanLine())
                    }
                    Text(m.memberNumber).font(LuxFont.mono(14)).tracking(3).foregroundStyle(Lux.bg1.opacity(0.8))
                    Text("No booking? Enter with your club card").font(LuxFont.text(12, .medium)).foregroundStyle(Lux.bg1.opacity(0.6))
                }
                .padding(20)
                .frame(maxWidth: .infinity)
                .background(RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(LinearGradient(colors: [Lux.ivory, Color(hex: 0xE8DCC4)], startPoint: .top, endPoint: .bottom)))
                .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Lux.metal, lineWidth: 1.5))
                .shadow(color: .black.opacity(0.4), radius: 20, y: 10)

                Button {
                    Haptics.tap()
                    fullscreen = FullQR(payload: QR.payload(for: m), title: "Club card",
                                        subtitle: "\(m.fullName) · \(store.tier.title)", code: m.memberNumber)
                } label: {
                    HStack(spacing: 10) {
                        LuxIcon(.expand, size: 17, color: Lux.g1)
                        Text("Full screen")
                    }
                }
                .buttonStyle(GhostButtonStyle())
            }
        }
    }
}

// MARK: - Flip transition

private struct FlipModifier: ViewModifier {
    let angle: Double
    func body(content: Content) -> some View {
        content
            .rotation3DEffect(.degrees(angle), axis: (x: 0, y: 1, z: 0), perspective: 0.45)
            .opacity(abs(angle) < 89 ? 1 : 0)
    }
}

extension AnyTransition {
    static func flip(_ direction: Double) -> AnyTransition {
        .asymmetric(
            insertion: .modifier(active: FlipModifier(angle: 90 * direction), identity: FlipModifier(angle: 0)),
            removal: .modifier(active: FlipModifier(angle: -90 * direction), identity: FlipModifier(angle: 0))
        )
    }
}

// MARK: - Ticket

struct TicketShape: Shape {
    var notchY: CGFloat
    var radius: CGFloat = 22
    var notch: CGFloat = 13

    func path(in rect: CGRect) -> Path {
        let r = radius, n = notch
        var p = Path()
        p.move(to: CGPoint(x: rect.minX + r, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX - r, y: rect.minY))
        p.addArc(center: CGPoint(x: rect.maxX - r, y: rect.minY + r), radius: r, startAngle: .degrees(-90), endAngle: .degrees(0), clockwise: false)
        p.addLine(to: CGPoint(x: rect.maxX, y: notchY - n))
        p.addArc(center: CGPoint(x: rect.maxX, y: notchY), radius: n, startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: true)
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - r))
        p.addArc(center: CGPoint(x: rect.maxX - r, y: rect.maxY - r), radius: r, startAngle: .degrees(0), endAngle: .degrees(90), clockwise: false)
        p.addLine(to: CGPoint(x: rect.minX + r, y: rect.maxY))
        p.addArc(center: CGPoint(x: rect.minX + r, y: rect.maxY - r), radius: r, startAngle: .degrees(90), endAngle: .degrees(180), clockwise: false)
        p.addLine(to: CGPoint(x: rect.minX, y: notchY + n))
        p.addArc(center: CGPoint(x: rect.minX, y: notchY), radius: n, startAngle: .degrees(90), endAngle: .degrees(-90), clockwise: true)
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + r))
        p.addArc(center: CGPoint(x: rect.minX + r, y: rect.minY + r), radius: r, startAngle: .degrees(180), endAngle: .degrees(270), clockwise: false)
        p.closeSubpath()
        return p
    }
}

struct VisitTicket: View {
    let booking: Booking
    let venue: Venue
    private let topHeight: CGFloat = 178

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    HStack(spacing: 6) {
                        LuxIcon(.crown, size: 14, color: Lux.g2)
                        Text("Rotaro Roulette & Slots").luxLabel(size: 10)
                    }
                    Spacer()
                    StatusChip(text: booking.phase() == .live ? "Happening now" : "Valid",
                               color: booking.phase() == .live ? Lux.g1 : Lux.sage,
                               pulse: booking.phase() == .live)
                }
                Text(venue.name).font(LuxFont.display(29)).foregroundStyle(Lux.ivory)
                    .lineLimit(1).minimumScaleFactor(0.7)
                HStack(alignment: .top, spacing: 0) {
                    column("Date", Fmt.dayShort(booking.start))
                    column("Time", Fmt.range(booking.start))
                    column(booking.seat == nil ? "Room" : "Seat", booking.seat.map { "No. \($0)" } ?? venue.hall)
                }
            }
            .padding(.horizontal, 22)
            .frame(height: topHeight)
            .frame(maxWidth: .infinity)
            .background(LinearGradient(colors: [Color(hex: 0x1A4632), Color(hex: 0x0E2A1E)], startPoint: .top, endPoint: .bottom))
            .overlay(alignment: .bottom) {
                Line()
                    .stroke(Lux.g2.opacity(0.55), style: StrokeStyle(lineWidth: 1, dash: [5, 5]))
                    .frame(height: 1)
                    .padding(.horizontal, 22)
            }

            VStack(spacing: 12) {
                if let img = QR.image(QR.payload(for: booking)) {
                    Image(uiImage: img).interpolation(.none).resizable().scaledToFit()
                        .frame(width: 214, height: 214)
                        .overlay(ScanLine())
                        .accessibilityLabel("Pass QR code")
                }
                Text("Pass No. \(booking.pass)")
                    .font(LuxFont.mono(13)).tracking(2.5)
                    .foregroundStyle(Lux.bg1.opacity(0.75))
            }
            .padding(.vertical, 22)
            .frame(maxWidth: .infinity)
            .background(LinearGradient(colors: [Lux.ivory, Color(hex: 0xE8DCC4)], startPoint: .top, endPoint: .bottom))
        }
        .clipShape(TicketShape(notchY: topHeight))
        .overlay(TicketShape(notchY: topHeight).stroke(Lux.metal, lineWidth: 1.4))
        .shadow(color: .black.opacity(0.45), radius: 24, y: 14)
    }

    private func column(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).luxLabel(Lux.muted, size: 9)
            Text(value).font(LuxFont.text(14, .demibold)).foregroundStyle(Lux.ivory)
                .lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct Line: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.midY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        return p
    }
}

// MARK: - Club card with tilt

struct ClubCardView: View {
    let member: Member
    let tier: Tier
    @State private var tilt: CGSize = .zero

    private var base: LinearGradient {
        switch tier {
        case .emerald:
            LinearGradient(colors: [Color(hex: 0x226449), Color(hex: 0x0B2A1D)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .gold:
            LinearGradient(colors: [Color(hex: 0x8C6A2E), Color(hex: 0x3B2C12)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .diamond:
            LinearGradient(colors: [Color(hex: 0x3A4148), Color(hex: 0x111417)], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 22, style: .continuous).fill(base)
            Guilloche(color: tier.color.opacity(0.2))
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            LinearGradient(colors: [.clear, .white.opacity(0.22), .clear],
                           startPoint: UnitPoint(x: 0.1 + tilt.width / 250, y: 0),
                           endPoint: UnitPoint(x: 0.7 + tilt.width / 250, y: 1))
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .blendMode(.screen)
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("R&S").font(LuxFont.display(30)).foregroundStyle(Lux.gold)
                        Text("Private Club").luxLabel(Lux.g1.opacity(0.7), size: 8)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 4) {
                        LuxIcon(.crown, size: 22, color: tier.color)
                        Text(tier.title).luxLabel(tier.color, size: 9)
                    }
                }
                Spacer()
                Text(member.fullName.uppercased())
                    .font(LuxFont.display(20)).tracking(2)
                    .foregroundStyle(Lux.ivory)
                    .lineLimit(1).minimumScaleFactor(0.6)
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Member number").luxLabel(Lux.muted, size: 7.5)
                        Text(member.memberNumber).font(LuxFont.mono(14)).tracking(2).foregroundStyle(Lux.g1)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("Member since").luxLabel(Lux.muted, size: 7.5)
                        Text(Fmt.year(member.joined)).font(LuxFont.mono(14)).foregroundStyle(Lux.g1)
                    }
                }
                .padding(.top, 8)
            }
            .padding(22)
        }
        .aspectRatio(1.586, contentMode: .fit)
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Lux.hairline, lineWidth: 1))
        .rotation3DEffect(.degrees(Double(tilt.width) / 9), axis: (x: 0, y: 1, z: 0), perspective: 0.6)
        .rotation3DEffect(.degrees(-Double(tilt.height) / 9), axis: (x: 1, y: 0, z: 0), perspective: 0.6)
        .shadow(color: .black.opacity(0.5), radius: 24, x: -tilt.width / 10, y: 16 - tilt.height / 10)
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { v in
                    withAnimation(.interactiveSpring(response: 0.25, dampingFraction: 0.8)) {
                        tilt = CGSize(width: max(-110, min(110, v.translation.width)),
                                      height: max(-110, min(110, v.translation.height)))
                    }
                }
                .onEnded { _ in
                    withAnimation(.spring(response: 0.7, dampingFraction: 0.45)) { tilt = .zero }
                }
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Club card, \(member.fullName), \(tier.title) tier, number \(member.memberNumber)")
    }
}

// MARK: - Full screen QR

struct FullScreenQRView: View {
    let payload: String
    let title: String
    let subtitle: String
    let code: String
    @Environment(\.dismiss) private var dismiss
    @State private var savedBrightness: CGFloat = 0.5
    @State private var shown = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [Lux.ivory, Color(hex: 0xE6D9BF)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            VStack(spacing: 18) {
                Text("Rotaro Roulette & Slots").luxLabel(Lux.g3, size: 11)
                Text(title).font(LuxFont.display(34)).foregroundStyle(Lux.bg1).multilineTextAlignment(.center)
                Text(subtitle).font(LuxFont.text(15, .medium)).foregroundStyle(Lux.bg1.opacity(0.7))
                if let img = QR.image(payload) {
                    Image(uiImage: img).interpolation(.none).resizable().scaledToFit()
                        .padding(14)
                        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Lux.metal, lineWidth: 2))
                        .padding(.horizontal, 34)
                        .scaleEffect(shown ? 1 : 0.85)
                        .opacity(shown ? 1 : 0)
                }
                Text(code).font(LuxFont.mono(17)).tracking(4).foregroundStyle(Lux.bg1)
                Text("Tap to close").font(LuxFont.text(13)).foregroundStyle(Lux.bg1.opacity(0.5)).padding(.top, 10)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { dismiss() }
        .statusBarHidden()
        .onAppear {
            savedBrightness = ScreenBrightness.value
            ScreenBrightness.value = 1
            withAnimation(.spring(response: 0.5, dampingFraction: 0.75)) { shown = true }
        }
        .onDisappear { ScreenBrightness.value = savedBrightness }
        .preferredColorScheme(.light)
    }
}

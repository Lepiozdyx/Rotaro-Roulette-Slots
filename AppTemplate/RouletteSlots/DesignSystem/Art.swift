import SwiftUI

// MARK: - Roulette wheel (fully vector, no photos)

struct WheelFace: View {
    static let order = [0, 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23, 10, 5, 24, 16, 33, 1, 20, 14, 31, 9, 22, 18, 29, 7, 28, 12, 35, 3, 26]

    var body: some View {
        Canvas { ctx, size in
            let R = min(size.width, size.height) / 2
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            func circle(_ r: CGFloat) -> Path {
                Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
            }
            func at(_ r: CGFloat, _ a: Double) -> CGPoint {
                CGPoint(x: c.x + r * cos(a), y: c.y + r * sin(a))
            }

            // Brass rim
            ctx.fill(circle(R), with: .linearGradient(
                Gradient(colors: [Lux.g1, Lux.g3, Lux.g4, Lux.g2, Lux.g1]),
                startPoint: .zero, endPoint: CGPoint(x: size.width, y: size.height)))
            // Wooden ball track
            ctx.fill(circle(R * 0.95), with: .radialGradient(
                Gradient(colors: [Color(hex: 0x3A2414), Color(hex: 0x1E120A)]),
                center: c, startRadius: R * 0.8, endRadius: R * 0.95))
            ctx.stroke(circle(R * 0.95), with: .color(.black.opacity(0.55)), lineWidth: R * 0.012)

            // Deflectors
            for k in 0..<8 {
                let a = Double(k) * .pi / 4 + .pi / 8
                let p = at(R * 0.875, a)
                let d = R * 0.028
                var rh = Path()
                rh.move(to: CGPoint(x: p.x, y: p.y - d)); rh.addLine(to: CGPoint(x: p.x + d * 0.6, y: p.y))
                rh.addLine(to: CGPoint(x: p.x, y: p.y + d)); rh.addLine(to: CGPoint(x: p.x - d * 0.6, y: p.y)); rh.closeSubpath()
                ctx.fill(rh, with: .color(Lux.g2))
            }

            // Pockets
            let r1 = R * 0.80, r2 = R * 0.60
            let n = Self.order.count
            for i in 0..<n {
                let a0 = Double(i) / Double(n) * 2 * .pi - .pi / 2
                let a1 = Double(i + 1) / Double(n) * 2 * .pi - .pi / 2
                var seg = Path()
                seg.addArc(center: c, radius: r1, startAngle: .radians(a0), endAngle: .radians(a1), clockwise: false)
                seg.addArc(center: c, radius: r2, startAngle: .radians(a1), endAngle: .radians(a0), clockwise: true)
                seg.closeSubpath()
                let color: Color = Self.order[i] == 0 ? Lux.felt : (i % 2 == 1 ? Lux.ruby : Color(hex: 0x15100C))
                ctx.fill(seg, with: .color(color))
                ctx.stroke(seg, with: .color(Lux.g2.opacity(0.9)), lineWidth: max(0.4, R * 0.005))
            }
            // Inner pocket shadow
            var ring = circle(R * 0.69)
            ring.addPath(circle(r2))
            ctx.fill(ring, with: .color(.black.opacity(0.3)), style: FillStyle(eoFill: true))

            // Numbers
            let rn = R * 0.745
            for i in 0..<n {
                let mid = (Double(i) + 0.5) / Double(n) * 2 * .pi - .pi / 2
                var l = ctx
                let p = at(rn, mid)
                l.translateBy(x: p.x, y: p.y)
                l.rotate(by: .radians(mid + .pi / 2))
                l.draw(Text("\(Self.order[i])").font(.custom("Didot-Bold", size: R * 0.058)).foregroundColor(Lux.ivory), at: .zero)
            }

            // Brass cone
            ctx.fill(circle(r2), with: .radialGradient(
                Gradient(colors: [Lux.g1, Lux.g2, Lux.g4]),
                center: CGPoint(x: c.x - R * 0.12, y: c.y - R * 0.16), startRadius: 0, endRadius: r2 * 1.15))
            ctx.stroke(circle(r2 * 0.78), with: .color(Lux.g4.opacity(0.55)), lineWidth: R * 0.005)
            ctx.stroke(circle(r2 * 0.48), with: .color(Lux.g4.opacity(0.4)), lineWidth: R * 0.004)

            // Turret
            for k in 0..<4 {
                let a = Double(k) * .pi / 2 + .pi / 4
                var arm = Path()
                arm.move(to: c)
                arm.addLine(to: at(r2 * 0.62, a))
                ctx.stroke(arm, with: .color(Lux.g1), style: StrokeStyle(lineWidth: R * 0.032, lineCap: .round))
                let e = at(r2 * 0.62, a)
                ctx.fill(Path(ellipseIn: CGRect(x: e.x - R * 0.038, y: e.y - R * 0.038, width: R * 0.076, height: R * 0.076)),
                         with: .radialGradient(Gradient(colors: [.white, Lux.g1, Lux.g3]),
                                               center: CGPoint(x: e.x - R * 0.012, y: e.y - R * 0.012),
                                               startRadius: 0, endRadius: R * 0.045))
            }
            ctx.fill(circle(R * 0.095), with: .radialGradient(Gradient(colors: [.white, Lux.g1, Lux.g3]),
                                                              center: CGPoint(x: c.x - R * 0.03, y: c.y - R * 0.03),
                                                              startRadius: 0, endRadius: R * 0.1))
        }
    }
}

struct RouletteWheel: View {
    var rpm: Double = 6
    var ball = true
    var active = true
    @State private var visible = false

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            TimelineView(.animation(minimumInterval: 1 / 60, paused: !active || !visible)) { tl in
                let t = tl.date.timeIntervalSinceReferenceDate
                let wheelAngle = (t * rpm * 6).truncatingRemainder(dividingBy: 360)
                let ballAngle = -(t * rpm * 6 * 2.4).truncatingRemainder(dividingBy: 360) * .pi / 180
                let br = side / 2 * 0.875
                ZStack {
                    WheelFace()
                        .drawingGroup()
                        .rotationEffect(.degrees(wheelAngle))
                    if ball {
                        Circle()
                            .fill(RadialGradient(colors: [.white, Color(hex: 0xE8E0D0), Color(hex: 0x8A8070)],
                                                 center: UnitPoint(x: 0.35, y: 0.3), startRadius: 0, endRadius: side * 0.028))
                            .frame(width: side * 0.042, height: side * 0.042)
                            .shadow(color: .black.opacity(0.6), radius: side * 0.006, x: side * 0.004, y: side * 0.006)
                            .offset(x: br * cos(ballAngle), y: br * sin(ballAngle))
                    }
                }
                .frame(width: side, height: side)
                .shadow(color: .black.opacity(0.5), radius: side * 0.05, y: side * 0.03)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .aspectRatio(1, contentMode: .fit)
        .onAppear { visible = true }
        .onDisappear { visible = false }
        .accessibilityHidden(true)
    }
}

// MARK: - Slot reels

enum ReelSymbol: Int, CaseIterable {
    case seven, spade, diamond, crown, club, heart

    var glyph: String {
        switch self {
        case .seven: "7"
        case .spade: "\u{2660}\u{FE0E}"
        case .diamond: "\u{2666}\u{FE0E}"
        case .crown: "\u{265B}\u{FE0E}"
        case .club: "\u{2663}\u{FE0E}"
        case .heart: "\u{2665}\u{FE0E}"
        }
    }

    var color: Color {
        switch self {
        case .seven, .diamond, .heart: Lux.ruby
        case .spade, .club: Lux.bg1
        case .crown: Lux.g3
        }
    }

    func view(size: CGFloat) -> some View {
        Text(glyph)
            .font(.custom("Didot-Bold", size: size))
            .foregroundStyle(color)
            .shadow(color: .white.opacity(0.6), radius: 0, x: 0, y: 1)
    }
}

/// One reel; `position` is measured in symbols and animates continuously.
struct ReelStrip: View, Animatable {
    var position: Double
    var symbols: [ReelSymbol] = ReelSymbol.allCases

    var animatableData: Double {
        get { position }
        set { position = newValue }
    }

    var body: some View {
        GeometryReader { geo in
            let h = geo.size.height / 1.5
            let count = symbols.count
            let base = floor(position)
            let frac = position - base
            ZStack {
                ForEach(-2...2, id: \.self) { k in
                    let idx = ((Int(base) + k) % count + count) % count
                    symbols[idx].view(size: h * 0.66)
                        .position(x: geo.size.width / 2, y: geo.size.height / 2 + (frac - Double(k)) * h)
                }
            }
        }
        .background(LinearGradient(colors: [Color(hex: 0xD8C597), Color(hex: 0xF5ECD6), Color(hex: 0xD8C597)],
                                   startPoint: .top, endPoint: .bottom))
        .overlay(LinearGradient(stops: [.init(color: .black.opacity(0.55), location: 0),
                                        .init(color: .clear, location: 0.3),
                                        .init(color: .clear, location: 0.7),
                                        .init(color: .black.opacity(0.55), location: 1)],
                                startPoint: .top, endPoint: .bottom))
        .clipped()
    }
}

struct SlotMachineArt: View {
    var active = true
    var autoSpin = true
    var initial: [Double] = [0, 2, 4]

    @State private var reels: [Double] = [0, 2, 4]
    @State private var lever: Double = 0
    @State private var glow = false
    @State private var round = 0

    private let outcomes: [[Int]] = [[0, 0, 0], [3, 3, 3], [2, 0, 2], [1, 1, 1]]

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let cx = w * 0.43
            ZStack {
                // Crest
                DecoFan(rays: 13)
                    .stroke(Lux.g2.opacity(0.7), lineWidth: 0.8)
                    .frame(width: w * 0.56, height: h * 0.16)
                    .position(x: cx, y: h * 0.1)
                // Cabinet
                RoundedRectangle(cornerRadius: w * 0.07, style: .continuous)
                    .fill(LinearGradient(colors: [Color(hex: 0x1A4D37), Color(hex: 0x0A2419)], startPoint: .top, endPoint: .bottom))
                    .overlay(RoundedRectangle(cornerRadius: w * 0.07, style: .continuous).strokeBorder(Lux.metal, lineWidth: w * 0.02))
                    .frame(width: w * 0.8, height: h * 0.8)
                    .position(x: cx, y: h * 0.58)
                    .shadow(color: .black.opacity(0.5), radius: 18, y: 12)
                // Marquee
                Text("ROYAL ✦ SEVEN")
                    .font(LuxFont.text(w * 0.045, .demibold))
                    .tracking(w * 0.01)
                    .foregroundStyle(Lux.gold)
                    .position(x: cx, y: h * 0.27)
                    .opacity(glow ? 1 : 0.75)
                // Reels
                HStack(spacing: w * 0.018) {
                    ForEach(0..<3, id: \.self) { i in
                        ReelStrip(position: reels[i])
                            .clipShape(RoundedRectangle(cornerRadius: w * 0.015, style: .continuous))
                    }
                }
                .padding(w * 0.02)
                .background(RoundedRectangle(cornerRadius: w * 0.03).fill(Color.black.opacity(0.55)))
                .overlay(RoundedRectangle(cornerRadius: w * 0.03).strokeBorder(Lux.metal, lineWidth: w * 0.012))
                .overlay(Rectangle().fill(Lux.wine.opacity(0.75)).frame(height: 1.2).padding(.horizontal, w * 0.01))
                .shadow(color: Lux.g1.opacity(glow ? 0.7 : 0), radius: 18)
                .frame(width: w * 0.64, height: h * 0.3)
                .position(x: cx, y: h * 0.5)
                // Buttons row
                HStack(spacing: w * 0.03) {
                    ForEach(0..<3, id: \.self) { i in
                        Capsule().fill(i == 1 ? Lux.ruby : Lux.g3).frame(width: w * 0.09, height: w * 0.035)
                            .overlay(Capsule().strokeBorder(Lux.g1.opacity(0.6), lineWidth: 0.6))
                    }
                }
                .position(x: cx, y: h * 0.73)
                // Coin tray
                RoundedRectangle(cornerRadius: w * 0.02)
                    .fill(Color.black.opacity(0.5))
                    .overlay(RoundedRectangle(cornerRadius: w * 0.02).strokeBorder(Lux.g3, lineWidth: 1))
                    .frame(width: w * 0.42, height: h * 0.06)
                    .position(x: cx, y: h * 0.86)
                // Lever
                ZStack(alignment: .top) {
                    Capsule().fill(Lux.metal).frame(width: w * 0.024, height: h * 0.3)
                        .offset(y: w * 0.05)
                    Circle()
                        .fill(RadialGradient(colors: [Color(hex: 0xE46A75), Lux.ruby, Color(hex: 0x4A0D14)],
                                             center: UnitPoint(x: 0.35, y: 0.3), startRadius: 0, endRadius: w * 0.06))
                        .frame(width: w * 0.1, height: w * 0.1)
                        .shadow(color: .black.opacity(0.5), radius: 4, y: 3)
                }
                .frame(height: h * 0.36, alignment: .top)
                .rotationEffect(.degrees(lever), anchor: .bottom)
                .position(x: w * 0.9, y: h * 0.38)
                RoundedRectangle(cornerRadius: w * 0.02)
                    .fill(Lux.metal)
                    .frame(width: w * 0.07, height: h * 0.1)
                    .position(x: w * 0.87, y: h * 0.56)
            }
        }
        .aspectRatio(0.86, contentMode: .fit)
        .onAppear { reels = initial }
        .task(id: active) {
            guard active, autoSpin else { return }
            lever = 0
            glow = false
            do {
                try await Task.sleep(for: .milliseconds(450))
                while !Task.isCancelled {
                    try await spin()
                    try await Task.sleep(for: .seconds(2.4))
                }
            } catch {
                // The view left the screen or the onboarding page changed.
            }
        }
        .accessibilityHidden(true)
    }

    @MainActor
    private func spin() async throws {
        withAnimation(.spring(response: 0.22, dampingFraction: 0.6)) { lever = 32; glow = false }
        try await Task.sleep(for: .milliseconds(220))
        withAnimation(.spring(response: 0.5, dampingFraction: 0.45)) { lever = 0 }
        let target = outcomes[round % outcomes.count]
        round += 1
        let n = Double(ReelSymbol.allCases.count)
        for i in 0..<3 {
            let goal = (floor(reels[i] / n) + Double(5 + i * 2)) * n + Double(target[i])
            withAnimation(.timingCurve(0.2, 0.55, 0.25, 1.0, duration: 1.5 + Double(i) * 0.45)) {
                reels[i] = goal
            }
        }
        try await Task.sleep(for: .seconds(2.45))
        if target.allSatisfy({ $0 == target[0] }) {
            withAnimation(.easeInOut(duration: 0.35).repeatCount(5, autoreverses: true)) { glow = true }
        }
    }
}

struct MiniReels: View {
    let symbols: [ReelSymbol]
    var height: CGFloat = 40
    var body: some View {
        HStack(spacing: 3) {
            ForEach(Array(symbols.enumerated()), id: \.offset) { _, s in
                s.view(size: height * 0.56)
                    .frame(width: height * 0.62, height: height)
                    .background(LinearGradient(colors: [Color(hex: 0xD8C597), Color(hex: 0xF5ECD6), Color(hex: 0xD8C597)],
                                               startPoint: .top, endPoint: .bottom))
                    .overlay(LinearGradient(colors: [.black.opacity(0.35), .clear, .black.opacity(0.35)], startPoint: .top, endPoint: .bottom))
                    .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
            }
        }
        .padding(4)
        .background(RoundedRectangle(cornerRadius: 7).fill(Color.black.opacity(0.5)))
        .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(Lux.metal, lineWidth: 1))
        .accessibilityHidden(true)
    }
}

// MARK: - Guilloche & chips

struct Guilloche: View {
    var color: Color = .white.opacity(0.16)
    var body: some View {
        Canvas { ctx, size in
            for k in 0..<30 {
                var p = Path()
                let phase = Double(k) * 0.21
                let amp = size.height * 0.2
                var x: CGFloat = 0
                while x <= size.width {
                    let u = Double(x / size.width)
                    let y = size.height * 0.55 + amp * sin(u * 2 * .pi * 2 + phase) * cos(u * .pi + phase * 0.5)
                    if x == 0 { p.move(to: CGPoint(x: x, y: y)) } else { p.addLine(to: CGPoint(x: x, y: y)) }
                    x += 2
                }
                ctx.stroke(p, with: .color(color), lineWidth: 0.5)
            }
            let c = CGPoint(x: size.width * 0.82, y: size.height * 0.3)
            let r = size.height * 0.16
            for k in 0..<28 {
                let a = Double(k) / 28 * 2 * .pi
                let cc = CGPoint(x: c.x + r * 0.5 * cos(a), y: c.y + r * 0.5 * sin(a))
                ctx.stroke(Path(ellipseIn: CGRect(x: cc.x - r, y: cc.y - r, width: 2 * r, height: 2 * r)),
                           with: .color(color), lineWidth: 0.45)
            }
        }
        .allowsHitTesting(false)
    }
}

struct ChipView: View {
    var color: Color = Lux.ruby
    var size: CGFloat = 28
    var body: some View {
        ZStack {
            Circle().fill(color)
            Circle().strokeBorder(Color.white.opacity(0.85),
                                  style: StrokeStyle(lineWidth: size * 0.12, dash: [size * 0.16, size * 0.16]))
                .padding(size * 0.02)
            Circle().strokeBorder(Lux.g1.opacity(0.9), lineWidth: size * 0.04).padding(size * 0.2)
            Circle().fill(color.opacity(0.9)).padding(size * 0.26)
        }
        .frame(width: size, height: size)
        .shadow(color: .black.opacity(0.4), radius: 2, y: 2)
    }
}

/// Falling casino chips & gold sparks — celebration effect.
struct FallingChips: View {
    struct Piece {
        let x: CGFloat, delay: Double, speed: Double, spin: Double, size: CGFloat, kind: Int, sway: Double
    }
    private let pieces: [Piece]
    @State private var start = Date()

    init(count: Int = 34) {
        var rng = SeededRandom(seed: 42)
        pieces = (0..<count).map { _ in
            Piece(x: rng.next(), delay: Double(rng.next()) * 0.9, speed: 0.55 + Double(rng.next()) * 0.6,
                  spin: Double(rng.next()) * 720 - 360, size: 14 + rng.next() * 18, kind: Int(rng.next() * 4),
                  sway: Double(rng.next()) * 2 * .pi)
        }
    }

    var body: some View {
        GeometryReader { geo in
            TimelineView(.animation) { tl in
                let t = tl.date.timeIntervalSince(start)
                ZStack {
                    ForEach(pieces.indices, id: \.self) { i in
                        let p = pieces[i]
                        let lt = max(0, t - p.delay)
                        let y = -40 + lt * p.speed * geo.size.height * 0.75
                        let x = p.x * geo.size.width + sin(lt * 3 + p.sway) * 16
                        Group {
                            switch p.kind {
                            case 0: ChipView(color: Lux.ruby, size: p.size)
                            case 1: ChipView(color: Lux.felt, size: p.size)
                            case 2: ChipView(color: Color(hex: 0x15100C), size: p.size)
                            default: Rhombus().fill(Lux.gold).frame(width: p.size * 0.45, height: p.size * 0.7)
                            }
                        }
                        .rotation3DEffect(.degrees(lt * p.spin), axis: (x: 1, y: 0.4, z: 0))
                        .position(x: x, y: y)
                        .opacity(lt > 0 && y < geo.size.height + 40 ? 1 : 0)
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .onAppear { start = Date() }
        .accessibilityHidden(true)
    }
}

struct CheckShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX + r.width * 0.12, y: r.minY + r.height * 0.55))
        p.addLine(to: CGPoint(x: r.minX + r.width * 0.4, y: r.minY + r.height * 0.82))
        p.addLine(to: CGPoint(x: r.minX + r.width * 0.9, y: r.minY + r.height * 0.18))
        return p
    }
}

struct ScanLine: View {
    var active = true

    var body: some View {
        GeometryReader { geo in
            TimelineView(.animation(minimumInterval: 1 / 30, paused: !active)) { tl in
                let t = tl.date.timeIntervalSinceReferenceDate
                let u = (sin(t * 1.6) + 1) / 2
                LinearGradient(colors: [.clear, Lux.g2.opacity(0.85), .clear], startPoint: .leading, endPoint: .trailing)
                    .frame(height: 2)
                    .shadow(color: Lux.g2, radius: 6)
                    .offset(y: u * geo.size.height)
            }
        }
        .allowsHitTesting(false)
    }
}

struct PulseRing: View {
    var color: Color = Lux.g1
    @State private var on = false
    var body: some View {
        Circle()
            .strokeBorder(color, lineWidth: 1.2)
            .scaleEffect(on ? 1.5 : 1)
            .opacity(on ? 0 : 0.8)
            .onAppear {
                withAnimation(.easeOut(duration: 1.3).repeatForever(autoreverses: false)) { on = true }
            }
            .allowsHitTesting(false)
    }
}

struct NumberGridMini: View {
    var body: some View {
        Canvas { ctx, size in
            let cols = 12, rows = 3
            let cw = size.width / CGFloat(cols), ch = size.height / CGFloat(rows)
            for r in 0..<rows {
                for c in 0..<cols {
                    let rect = CGRect(x: CGFloat(c) * cw, y: CGFloat(r) * ch, width: cw, height: ch).insetBy(dx: 0.8, dy: 0.8)
                    let red = (c + r) % 2 == 0
                    ctx.fill(Path(roundedRect: rect, cornerRadius: 1.5), with: .color(red ? Lux.ruby.opacity(0.85) : Color(hex: 0x15100C).opacity(0.9)))
                }
            }
            ctx.stroke(Path(CGRect(origin: .zero, size: size)), with: .color(Lux.g2.opacity(0.7)), lineWidth: 0.8)
        }
        .accessibilityHidden(true)
    }
}

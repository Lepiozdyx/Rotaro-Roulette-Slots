import SwiftUI

// MARK: - Background

struct FeltBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Lux.bg1, Lux.bg0], startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [Lux.g2.opacity(0.10), .clear],
                           center: UnitPoint(x: 0.5, y: -0.05), startRadius: 0, endRadius: 520)
            FeltNoise().opacity(0.07)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

struct SeededRandom {
    private var state: UInt64
    init(seed: UInt64) { state = seed &+ 0x9E3779B97F4A7C15 }
    mutating func next() -> CGFloat {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return CGFloat((state >> 33) % 10_000) / 10_000
    }
}

/// Fine grain that reads as baize under the gradient.
struct FeltNoise: View {
    var body: some View {
        Canvas(rendersAsynchronously: true) { ctx, size in
            var rng = SeededRandom(seed: 11)
            let count = Int(size.width * size.height / 70)
            var light = Path()
            var dark = Path()
            for _ in 0..<count {
                let x = rng.next() * size.width
                let y = rng.next() * size.height
                let dot = CGRect(x: x, y: y, width: 1, height: 1)
                if rng.next() > 0.5 { light.addRect(dot) } else { dark.addRect(dot) }
            }
            ctx.fill(light, with: .color(.white.opacity(0.5)))
            ctx.fill(dark, with: .color(.black.opacity(0.8)))
        }
    }
}

// MARK: - Art-deco ornaments

struct Rhombus: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.midX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.midY))
        p.addLine(to: CGPoint(x: r.midX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.midY))
        p.closeSubpath()
        return p
    }
}

struct DecoDivider: View {
    var width: CGFloat? = nil
    var body: some View {
        HStack(spacing: 10) {
            LinearGradient(colors: [.clear, Lux.g2.opacity(0.6)], startPoint: .leading, endPoint: .trailing)
                .frame(height: 0.75)
            Rhombus().stroke(Lux.g2, lineWidth: 0.9).frame(width: 7, height: 7)
                .overlay(Rhombus().fill(Lux.g2).frame(width: 3, height: 3))
            LinearGradient(colors: [Lux.g2.opacity(0.6), .clear], startPoint: .leading, endPoint: .trailing)
                .frame(height: 0.75)
        }
        .frame(width: width)
        .accessibilityHidden(true)
    }
}

/// Sunburst fan — the signature 1920s motif.
struct DecoFan: Shape {
    var rays: Int = 15
    func path(in r: CGRect) -> Path {
        var p = Path()
        let c = CGPoint(x: r.midX, y: r.maxY)
        let R = min(r.width / 2, r.height)
        for i in 0...rays {
            let a = Double.pi + Double.pi * Double(i) / Double(rays)
            p.move(to: CGPoint(x: c.x + R * 0.28 * cos(a), y: c.y + R * 0.28 * sin(a)))
            p.addLine(to: CGPoint(x: c.x + R * cos(a), y: c.y + R * sin(a)))
        }
        for k in [0.28, 0.55, 0.8, 1.0] {
            p.addArc(center: c, radius: R * k, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
        }
        return p
    }
}

struct DecoCorners: Shape {
    var length: CGFloat = 12
    func path(in r: CGRect) -> Path {
        var p = Path()
        let l = length
        p.move(to: CGPoint(x: r.minX, y: r.minY + l)); p.addLine(to: CGPoint(x: r.minX, y: r.minY)); p.addLine(to: CGPoint(x: r.minX + l, y: r.minY))
        p.move(to: CGPoint(x: r.maxX - l, y: r.minY)); p.addLine(to: CGPoint(x: r.maxX, y: r.minY)); p.addLine(to: CGPoint(x: r.maxX, y: r.minY + l))
        p.move(to: CGPoint(x: r.maxX, y: r.maxY - l)); p.addLine(to: CGPoint(x: r.maxX, y: r.maxY)); p.addLine(to: CGPoint(x: r.maxX - l, y: r.maxY))
        p.move(to: CGPoint(x: r.minX + l, y: r.maxY)); p.addLine(to: CGPoint(x: r.minX, y: r.maxY)); p.addLine(to: CGPoint(x: r.minX, y: r.maxY - l))
        return p
    }
}

// MARK: - Card

struct LuxCardModifier: ViewModifier {
    var radius: CGFloat = 20
    var corners = false
    func body(content: Content) -> some View {
        content
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(Lux.cardFill))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(Lux.hairline, lineWidth: 0.75))
            .overlay {
                if corners {
                    DecoCorners().stroke(Lux.g2.opacity(0.55), lineWidth: 0.9).padding(9).allowsHitTesting(false)
                }
            }
            .shadow(color: .black.opacity(0.35), radius: 20, y: 12)
    }
}

extension View {
    func luxCard(radius: CGFloat = 20, corners: Bool = false) -> some View {
        modifier(LuxCardModifier(radius: radius, corners: corners))
    }

    func luxScreen() -> some View {
        self.background(FeltBackground())
            .toolbar(.hidden, for: .navigationBar)
            .navigationBarBackButtonHidden(true)
    }

    func appearIn(_ delay: Double = 0, distance: CGFloat = 18) -> some View {
        modifier(AppearIn(delay: delay, distance: distance))
    }
}

struct AppearIn: ViewModifier {
    let delay: Double
    let distance: CGFloat
    @State private var shown = false
    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown ? 0 : distance)
            .onAppear {
                withAnimation(.spring(response: 0.65, dampingFraction: 0.85).delay(delay)) { shown = true }
            }
    }
}

// MARK: - Buttons

struct SheenSweep: View {
    var period: Double = 4.2
    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 45)) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: period)
            let p = min(t / 1.2, 1)
            GeometryReader { geo in
                LinearGradient(colors: [.clear, .white.opacity(0.55), .clear], startPoint: .leading, endPoint: .trailing)
                    .frame(width: geo.size.width * 0.28, height: geo.size.height * 2)
                    .rotationEffect(.degrees(20))
                    .offset(x: -geo.size.width * 0.4 + p * geo.size.width * 1.6, y: -geo.size.height * 0.5)
            }
        }
        .allowsHitTesting(false)
    }
}

struct GoldButtonStyle: ButtonStyle {
    var height: CGFloat = 54
    var sheen = true
    func makeBody(configuration: Configuration) -> some View {
        GoldButtonBody(configuration: configuration, height: height, sheen: sheen)
    }
}

private struct GoldButtonBody: View {
    let configuration: ButtonStyleConfiguration
    let height: CGFloat
    let sheen: Bool
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        configuration.label
            .font(LuxFont.text(16, .demibold))
            .tracking(0.4)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .foregroundStyle(isEnabled ? Lux.ink : Lux.muted.opacity(0.55))
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, minHeight: height)
            .background {
                if isEnabled {
                    ZStack {
                        Lux.gold
                        LinearGradient(colors: [.white.opacity(0.45), .clear], startPoint: .top, endPoint: .center)
                            .blendMode(.softLight)
                        if sheen { SheenSweep() }
                    }
                } else {
                    Color.white.opacity(0.045)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(isEnabled
                                  ? AnyShapeStyle(LinearGradient(colors: [.white.opacity(0.6), .clear], startPoint: .top, endPoint: .bottom))
                                  : AnyShapeStyle(Lux.g2.opacity(0.2)),
                                  lineWidth: 0.75)
            )
            .shadow(color: isEnabled ? Lux.g2.opacity(0.28) : .clear, radius: 14, y: 8)
            .scaleEffect(configuration.isPressed ? 0.965 : 1)
            .brightness(configuration.isPressed ? -0.06 : 0)
            .animation(.spring(response: 0.28, dampingFraction: 0.6), value: configuration.isPressed)
            .animation(.easeInOut(duration: 0.25), value: isEnabled)
    }
}

struct GhostButtonStyle: ButtonStyle {
    var height: CGFloat = 50
    var color: Color = Lux.g1
    func makeBody(configuration: Configuration) -> some View {
        GhostBody(configuration: configuration, height: height, color: color)
    }
}

private struct GhostBody: View {
    let configuration: ButtonStyleConfiguration
    let height: CGFloat
    let color: Color
    @Environment(\.isEnabled) private var isEnabled
    var body: some View {
        configuration.label
            .font(LuxFont.text(15, .demibold))
            .tracking(0.3)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .foregroundStyle(color.opacity(isEnabled ? 1 : 0.35))
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity, minHeight: height)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Lux.bg0.opacity(configuration.isPressed ? 0.7 : 0.35)))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(color.opacity(isEnabled ? 0.42 : 0.15), lineWidth: 0.9))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.28, dampingFraction: 0.65), value: configuration.isPressed)
    }
}

struct PressScale: ButtonStyle {
    var scale: CGFloat = 0.975
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.65), value: configuration.isPressed)
    }
}

struct CircleIconButton: View {
    let glyph: Glyph
    var filled = false
    var label: String
    let action: () -> Void

    init(_ glyph: Glyph, filled: Bool = false, label: String, action: @escaping () -> Void) {
        self.glyph = glyph; self.filled = filled; self.label = label; self.action = action
    }

    var body: some View {
        Button { Haptics.tap(); action() } label: {
            LuxIcon(glyph, size: 19, color: Lux.g1, fill: filled ? Lux.g2 : nil)
                .scaleEffect(filled ? 1.06 : 1)
                .frame(width: 44, height: 44)
                .background(Circle().fill(Lux.bg0.opacity(0.55)))
                .overlay(Circle().strokeBorder(Lux.hairline, lineWidth: 0.85))
                .animation(.spring(response: 0.35, dampingFraction: 0.5), value: filled)
        }
        .buttonStyle(PressScale(scale: 0.9))
        .accessibilityLabel(label)
    }
}

// MARK: - Small pieces

struct Medallion: View {
    let glyph: Glyph
    var size: CGFloat = 46
    var body: some View {
        LuxIcon(glyph, size: size * 0.48)
            .frame(width: size, height: size)
            .background(
                RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                    .fill(RadialGradient(colors: [Lux.g2.opacity(0.18), Lux.bg0.opacity(0.4)],
                                         center: .init(x: 0.5, y: 0.25), startRadius: 0, endRadius: size * 0.8))
            )
            .overlay(RoundedRectangle(cornerRadius: size * 0.28, style: .continuous).strokeBorder(Lux.hairline, lineWidth: 0.85))
    }
}

struct StatusChip: View {
    let text: String
    var color: Color = Lux.sage
    var pulse = false
    @State private var on = false

    var body: some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 5, height: 5)
                .scaleEffect(pulse && on ? 1.6 : 1)
                .opacity(pulse && on ? 0.4 : 1)
            Text(text).luxLabel(color, size: 9.5).lineLimit(1).fixedSize()
        }
        .padding(.horizontal, 10).padding(.vertical, 5)
        .background(Capsule().fill(color.opacity(0.08)))
        .overlay(Capsule().strokeBorder(color.opacity(0.4), lineWidth: 0.75))
        .onAppear {
            guard pulse else { return }
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { on = true }
        }
    }
}

struct LuxSegmented<T: Hashable>: View {
    let options: [(T, String)]
    @Binding var selection: T
    @Namespace private var ns

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options.indices, id: \.self) { i in
                let value = options[i].0
                let on = value == selection
                Text(options[i].1)
                    .font(LuxFont.text(14, .demibold))
                    .tracking(0.3)
                    .foregroundStyle(on ? Lux.ink : Lux.muted)
                    .frame(maxWidth: .infinity, minHeight: 42)
                    .background {
                        if on {
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .fill(Lux.gold)
                                .shadow(color: Lux.g2.opacity(0.3), radius: 8, y: 3)
                                .matchedGeometryEffect(id: "pill", in: ns)
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        guard !on else { return }
                        Haptics.select()
                        withAnimation(.spring(response: 0.42, dampingFraction: 0.8)) { selection = value }
                    }
                    .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
            }
        }
        .padding(4)
        .background(RoundedRectangle(cornerRadius: 15, style: .continuous).fill(Color.black.opacity(0.32)))
        .overlay(RoundedRectangle(cornerRadius: 15, style: .continuous).strokeBorder(Lux.g2.opacity(0.16), lineWidth: 0.75))
    }
}

struct GoldToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button {
            Haptics.select()
            withAnimation(.spring(response: 0.32, dampingFraction: 0.68)) { configuration.isOn.toggle() }
        } label: {
            HStack(alignment: .center, spacing: 14) {
                configuration.label
                Spacer(minLength: 0)
                ZStack(alignment: configuration.isOn ? .trailing : .leading) {
                    Capsule()
                        .fill(configuration.isOn ? AnyShapeStyle(Lux.gold) : AnyShapeStyle(Color.white.opacity(0.08)))
                        .overlay(Capsule().strokeBorder(Lux.g2.opacity(configuration.isOn ? 0 : 0.35), lineWidth: 0.8))
                        .frame(width: 54, height: 32)
                    Circle()
                        .fill(configuration.isOn ? Lux.ink : Lux.ivory)
                        .frame(width: 26, height: 26)
                        .overlay { if configuration.isOn { LuxIcon(.check, size: 13, color: Lux.g1, lineWidth: 1.8) } }
                        .shadow(color: .black.opacity(0.35), radius: 3, y: 1)
                        .padding(3)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityValue(configuration.isOn ? "On" : "Off")
    }
}

struct Shake: GeometryEffect {
    var amount: CGFloat = 8
    var animatableData: CGFloat
    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: amount * sin(animatableData * .pi * 6), y: 0))
    }
}

struct LuxNavHeader<Trailing: View>: View {
    let title: String
    let trailing: () -> Trailing
    @Environment(\.dismiss) private var dismiss

    init(title: String, @ViewBuilder trailing: @escaping () -> Trailing) {
        self.title = title; self.trailing = trailing
    }

    var body: some View {
        ZStack {
            Text(title).luxLabel(Lux.ivory, size: 12)
            HStack {
                CircleIconButton(.chevronLeft, label: "Back") { dismiss() }
                Spacer()
                trailing()
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 4)
        .padding(.bottom, 10)
        .background(
            Lux.bg1.opacity(0.97)
                .overlay(alignment: .bottom) {
                    LinearGradient(colors: [Lux.bg1.opacity(0.97), Lux.bg1.opacity(0)], startPoint: .top, endPoint: .bottom)
                        .frame(height: 22)
                        .offset(y: 22)
                        .allowsHitTesting(false)
                }
                .ignoresSafeArea(edges: .top)
        )
    }
}

struct SectionTitle: View {
    let title: String
    var trailing: String? = nil
    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(LuxFont.display(24)).foregroundStyle(Lux.ivory)
            Spacer()
            if let trailing {
                Text(trailing).luxLabel(Lux.muted, size: 10)
                    .contentTransition(.numericText())
            }
        }
    }
}

struct EmptyStateView: View {
    let glyph: Glyph
    let title: String
    let message: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle().strokeBorder(Lux.g2.opacity(0.25), style: StrokeStyle(lineWidth: 0.8, dash: [2, 4]))
                    .frame(width: 96, height: 96)
                Medallion(glyph: glyph, size: 60)
            }
            Text(title).font(LuxFont.display(24)).foregroundStyle(Lux.ivory)
            Text(message).font(LuxFont.text(14)).foregroundStyle(Lux.muted)
                .multilineTextAlignment(.center).lineSpacing(3)
            if let actionTitle, let action {
                Button(action: action) { Text(actionTitle) }
                    .buttonStyle(GoldButtonStyle(height: 50))
                    .padding(.top, 6)
            }
        }
        .padding(26)
        .frame(maxWidth: .infinity)
        .luxCard(corners: true)
    }
}

struct InfoRow: View {
    let glyph: Glyph
    let title: String
    let value: String
    var body: some View {
        HStack(spacing: 12) {
            LuxIcon(glyph, size: 18, color: Lux.g2)
            Text(title).font(LuxFont.text(14)).foregroundStyle(Lux.muted)
            Spacer()
            Text(value).font(LuxFont.text(15, .demibold)).foregroundStyle(Lux.ivory).multilineTextAlignment(.trailing)
        }
        .accessibilityElement(children: .combine)
    }
}

extension LuxNavHeader where Trailing == EmptyView {
    init(title: String) {
        self.init(title: title) { EmptyView() }
    }
}

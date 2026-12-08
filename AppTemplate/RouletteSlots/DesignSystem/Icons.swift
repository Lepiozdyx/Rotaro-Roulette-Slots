import SwiftUI

/// Hand-drawn fine-line icon set (24×24 grid), engraved-jewellery style.
enum Glyph {
    case roulette, slot, chip, spade, gem, crown, cup, hanger, sofa, champagne
    case qr, calendar, clock, heart, arrowUpRight, chevronLeft, chevronRight, chevronDown, chevronUpDown
    case eye, eyeSlash, lock, check, bell, logout, book, sparkle, user, close, expand, ticket, gift, pin
}

struct GlyphShape: Shape {
    let glyph: Glyph

    func path(in rect: CGRect) -> Path {
        let s = min(rect.width, rect.height) / 24
        var p = Path()
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
        func line(_ pts: CGPoint...) {
            guard let first = pts.first else { return }
            p.move(to: first)
            for q in pts.dropFirst() { p.addLine(to: q) }
        }
        func circle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) {
            p.addEllipse(in: CGRect(x: cx - r, y: cy - r, width: 2 * r, height: 2 * r))
        }
        func rrect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat) {
            p.addRoundedRect(in: CGRect(x: x, y: y, width: w, height: h), cornerSize: CGSize(width: r, height: r))
        }

        switch glyph {
        case .roulette:
            circle(12, 12, 9)
            circle(12, 12, 4.5)
            for i in 0..<8 {
                let a = CGFloat(i) * .pi / 4
                line(pt(12 + 4.5 * cos(a), 12 + 4.5 * sin(a)), pt(12 + 9 * cos(a), 12 + 9 * sin(a)))
            }
            circle(12, 12, 1.2)

        case .slot:
            rrect(3, 7.5, 14, 13.5, 2.5)
            rrect(5.5, 10.5, 9, 5.5, 1)
            line(pt(8.5, 10.5), pt(8.5, 16))
            line(pt(11.5, 10.5), pt(11.5, 16))
            p.move(to: pt(5, 7.5)); p.addQuadCurve(to: pt(15, 7.5), control: pt(10, 2.5))
            line(pt(6.5, 18.5), pt(13.5, 18.5))
            line(pt(17, 15), pt(20, 15), pt(20, 8))
            circle(20, 6, 1.6)

        case .chip:
            circle(12, 12, 9)
            circle(12, 12, 5.5)
            for i in 0..<8 {
                let a = CGFloat(i) * .pi / 4 + .pi / 8
                line(pt(12 + 6.8 * cos(a), 12 + 6.8 * sin(a)), pt(12 + 9 * cos(a), 12 + 9 * sin(a)))
            }
            line(pt(12, 10), pt(14, 12), pt(12, 14), pt(10, 12), pt(12, 10))

        case .spade:
            p.move(to: pt(12, 3))
            p.addCurve(to: pt(4, 13.5), control1: pt(9, 7), control2: pt(4, 9.5))
            p.addCurve(to: pt(11, 15.5), control1: pt(4, 17.5), control2: pt(9, 18))
            p.addLine(to: pt(9.5, 21)); p.addLine(to: pt(14.5, 21)); p.addLine(to: pt(13, 15.5))
            p.addCurve(to: pt(20, 13.5), control1: pt(15, 18), control2: pt(20, 17.5))
            p.addCurve(to: pt(12, 3), control1: pt(20, 9.5), control2: pt(15, 7))
            p.closeSubpath()

        case .gem:
            line(pt(7, 4), pt(17, 4), pt(21, 9), pt(12, 20.5), pt(3, 9), pt(7, 4))
            line(pt(3, 9), pt(21, 9))
            line(pt(7, 4), pt(9.5, 9), pt(12, 20.5), pt(14.5, 9), pt(17, 4))
            line(pt(9.5, 9), pt(12, 4), pt(14.5, 9))

        case .crown:
            line(pt(4.5, 17), pt(3, 7.5), pt(8, 11.5), pt(12, 5), pt(16, 11.5), pt(21, 7.5), pt(19.5, 17), pt(4.5, 17))
            line(pt(5, 20), pt(19, 20))
            circle(12, 13.5, 1)

        case .cup:
            p.move(to: pt(5, 9.5)); p.addLine(to: pt(17, 9.5))
            p.addCurve(to: pt(11, 17), control1: pt(17, 14), control2: pt(14.5, 17))
            p.addCurve(to: pt(5, 9.5), control1: pt(7.5, 17), control2: pt(5, 14))
            p.closeSubpath()
            p.move(to: pt(16.7, 11)); p.addCurve(to: pt(15.8, 14.8), control1: pt(20.5, 10.5), control2: pt(20.5, 15))
            line(pt(3, 19.8), pt(19, 19.8))
            p.move(to: pt(9, 7)); p.addQuadCurve(to: pt(9, 3.5), control: pt(10.6, 5.2))
            p.move(to: pt(13, 7)); p.addQuadCurve(to: pt(13, 3.5), control: pt(14.6, 5.2))

        case .hanger:
            p.move(to: pt(10, 6.2))
            p.addCurve(to: pt(12, 4), control1: pt(10, 4.8), control2: pt(10.8, 4))
            p.addCurve(to: pt(14, 6), control1: pt(13.2, 4), control2: pt(14, 4.8))
            p.addCurve(to: pt(12, 9), control1: pt(14, 7.5), control2: pt(12, 7.6))
            p.addLine(to: pt(12, 10))
            p.addLine(to: pt(3.5, 17))
            p.addQuadCurve(to: pt(4.5, 19), control: pt(2.5, 18.6))
            p.addLine(to: pt(19.5, 19))
            p.addQuadCurve(to: pt(20.5, 17), control: pt(21.5, 18.6))
            p.addLine(to: pt(12, 10))

        case .sofa:
            rrect(5, 6, 14, 7.5, 2)
            rrect(2.5, 10, 4, 7.5, 1.8)
            rrect(17.5, 10, 4, 7.5, 1.8)
            line(pt(6.5, 14), pt(17.5, 14))
            line(pt(6.5, 17.5), pt(17.5, 17.5))
            line(pt(4.5, 17.5), pt(4.5, 20))
            line(pt(19.5, 17.5), pt(19.5, 20))

        case .champagne:
            p.move(to: pt(8, 3)); p.addLine(to: pt(16, 3))
            p.addCurve(to: pt(12, 13), control1: pt(16.5, 9), control2: pt(15, 13))
            p.addCurve(to: pt(8, 3), control1: pt(9, 13), control2: pt(7.5, 9))
            p.closeSubpath()
            line(pt(8.4, 7), pt(15.6, 7))
            line(pt(12, 13), pt(12, 20.5))
            line(pt(8.5, 20.5), pt(15.5, 20.5))

        case .qr:
            rrect(3, 3, 7, 7, 1.5); rrect(14, 3, 7, 7, 1.5); rrect(3, 14, 7, 7, 1.5)
            rrect(5.6, 5.6, 1.8, 1.8, 0.4); rrect(16.6, 5.6, 1.8, 1.8, 0.4); rrect(5.6, 16.6, 1.8, 1.8, 0.4)
            rrect(14, 14, 3, 3, 0.6)
            line(pt(20.5, 14), pt(20.5, 15.5))
            line(pt(14, 20.5), pt(15.5, 20.5))
            line(pt(18, 18), pt(20.5, 18), pt(20.5, 20.5), pt(18, 20.5))

        case .calendar:
            rrect(3.5, 5, 17, 15.5, 2.5)
            line(pt(3.5, 10), pt(20.5, 10))
            line(pt(8, 3), pt(8, 7))
            line(pt(16, 3), pt(16, 7))
            for (x, y) in [(8.0, 14.0), (12.0, 14.0), (16.0, 14.0), (8.0, 17.5), (12.0, 17.5)] {
                circle(x, y, 0.55)
            }

        case .clock:
            circle(12, 12, 9)
            line(pt(12, 7), pt(12, 12), pt(15.5, 14))

        case .heart:
            p.move(to: pt(12, 20))
            p.addCurve(to: pt(3, 9.5), control1: pt(7, 16.8), control2: pt(3, 13.5))
            p.addCurve(to: pt(12, 6.5), control1: pt(3, 4.5), control2: pt(9.5, 3.5))
            p.addCurve(to: pt(21, 9.5), control1: pt(14.5, 3.5), control2: pt(21, 4.5))
            p.addCurve(to: pt(12, 20), control1: pt(21, 13.5), control2: pt(17, 16.8))
            p.closeSubpath()

        case .arrowUpRight:
            line(pt(7, 17), pt(17, 7))
            line(pt(9, 7), pt(17, 7), pt(17, 15))

        case .chevronLeft: line(pt(15, 5), pt(8, 12), pt(15, 19))
        case .chevronRight: line(pt(9, 5), pt(16, 12), pt(9, 19))
        case .chevronDown: line(pt(6, 9.5), pt(12, 15.5), pt(18, 9.5))
        case .chevronUpDown:
            line(pt(8, 9), pt(12, 5), pt(16, 9))
            line(pt(8, 15), pt(12, 19), pt(16, 15))

        case .eye, .eyeSlash:
            p.move(to: pt(2, 12))
            p.addCurve(to: pt(22, 12), control1: pt(5, 5.5), control2: pt(19, 5.5))
            p.addCurve(to: pt(2, 12), control1: pt(19, 18.5), control2: pt(5, 18.5))
            circle(12, 12, 3)
            if glyph == .eyeSlash { line(pt(4, 4), pt(20, 20)) }

        case .lock:
            rrect(5, 10.5, 14, 10, 2)
            p.move(to: pt(8, 10.5)); p.addLine(to: pt(8, 7.5))
            p.addCurve(to: pt(16, 7.5), control1: pt(8, 2.5), control2: pt(16, 2.5))
            p.addLine(to: pt(16, 10.5))
            line(pt(12, 14.5), pt(12, 16.5))

        case .check: line(pt(5, 12.5), pt(10, 17.5), pt(19.5, 7))

        case .bell:
            p.move(to: pt(6, 16.5)); p.addLine(to: pt(6, 11))
            p.addCurve(to: pt(18, 11), control1: pt(6, 4), control2: pt(18, 4))
            p.addLine(to: pt(18, 16.5)); p.addLine(to: pt(19.5, 18)); p.addLine(to: pt(4.5, 18)); p.closeSubpath()
            p.move(to: pt(10, 20.5)); p.addQuadCurve(to: pt(14, 20.5), control: pt(12, 22.2))

        case .logout:
            line(pt(13, 4), pt(5, 4), pt(5, 20), pt(13, 20))
            line(pt(10, 12), pt(20, 12))
            line(pt(16.5, 8.5), pt(20, 12), pt(16.5, 15.5))

        case .book:
            p.move(to: pt(12, 6.5)); p.addQuadCurve(to: pt(3, 5), control: pt(8, 4.5))
            p.addLine(to: pt(3, 18)); p.addQuadCurve(to: pt(12, 19.5), control: pt(8, 17))
            p.addLine(to: pt(12, 6.5))
            p.addQuadCurve(to: pt(21, 5), control: pt(16, 4.5))
            p.addLine(to: pt(21, 18)); p.addQuadCurve(to: pt(12, 19.5), control: pt(16, 17))

        case .sparkle:
            p.move(to: pt(12, 3))
            p.addQuadCurve(to: pt(21, 12), control: pt(13, 11))
            p.addQuadCurve(to: pt(12, 21), control: pt(13, 13))
            p.addQuadCurve(to: pt(3, 12), control: pt(11, 13))
            p.addQuadCurve(to: pt(12, 3), control: pt(11, 11))
            p.closeSubpath()

        case .user:
            circle(12, 8.5, 3.8)
            p.move(to: pt(4.5, 20.5))
            p.addCurve(to: pt(19.5, 20.5), control1: pt(5.5, 13.5), control2: pt(18.5, 13.5))

        case .close:
            line(pt(6, 6), pt(18, 18))
            line(pt(18, 6), pt(6, 18))

        case .expand:
            line(pt(14, 4), pt(20, 4), pt(20, 10)); line(pt(20, 4), pt(13.5, 10.5))
            line(pt(10, 20), pt(4, 20), pt(4, 14)); line(pt(4, 20), pt(10.5, 13.5))

        case .ticket:
            p.move(to: pt(3, 6)); p.addLine(to: pt(21, 6)); p.addLine(to: pt(21, 10))
            p.addQuadCurve(to: pt(21, 14), control: pt(18.5, 12))
            p.addLine(to: pt(21, 18)); p.addLine(to: pt(3, 18)); p.addLine(to: pt(3, 14))
            p.addQuadCurve(to: pt(3, 10), control: pt(5.5, 12))
            p.closeSubpath()
            line(pt(15, 8), pt(15, 9.4)); line(pt(15, 11.3), pt(15, 12.7)); line(pt(15, 14.6), pt(15, 16))

        case .gift:
            rrect(4, 9, 16, 4, 1)
            rrect(5.5, 13, 13, 7.5, 1)
            line(pt(12, 9), pt(12, 20.5))
            p.move(to: pt(12, 9)); p.addCurve(to: pt(8, 6.5), control1: pt(10.5, 6.5), control2: pt(9, 4.6))
            p.addCurve(to: pt(12, 9), control1: pt(7, 8.3), control2: pt(10, 9))
            p.move(to: pt(12, 9)); p.addCurve(to: pt(16, 6.5), control1: pt(13.5, 6.5), control2: pt(15, 4.6))
            p.addCurve(to: pt(12, 9), control1: pt(17, 8.3), control2: pt(14, 9))

        case .pin:
            p.move(to: pt(12, 21))
            p.addCurve(to: pt(5, 10), control1: pt(8, 17), control2: pt(5, 13.5))
            p.addCurve(to: pt(12, 3), control1: pt(5, 6.1), control2: pt(8.1, 3))
            p.addCurve(to: pt(19, 10), control1: pt(15.9, 3), control2: pt(19, 6.1))
            p.addCurve(to: pt(12, 21), control1: pt(19, 13.5), control2: pt(16, 17))
            circle(12, 10, 2.5)
        }

        return p.applying(CGAffineTransform(a: s, b: 0, c: 0, d: s,
                                            tx: rect.midX - 12 * s, ty: rect.midY - 12 * s))
    }
}

struct LuxIcon: View {
    let glyph: Glyph
    var size: CGFloat
    var color: Color
    var fill: Color?
    var lineWidth: CGFloat?

    init(_ glyph: Glyph, size: CGFloat = 22, color: Color = Lux.g1, fill: Color? = nil, lineWidth: CGFloat? = nil) {
        self.glyph = glyph
        self.size = size
        self.color = color
        self.fill = fill
        self.lineWidth = lineWidth
    }

    var body: some View {
        ZStack {
            if let fill { GlyphShape(glyph: glyph).fill(fill) }
            GlyphShape(glyph: glyph)
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth ?? max(1.25, size * 0.058),
                                                  lineCap: .round, lineJoin: .round))
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

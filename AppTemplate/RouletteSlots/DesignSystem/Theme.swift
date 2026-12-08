import SwiftUI
import UIKit

// MARK: - Palette

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }
}

enum Lux {
    // Felt
    static let bg0 = Color(hex: 0x06140F)
    static let bg1 = Color(hex: 0x0B231A)
    static let card = Color(hex: 0x10291F)
    static let cardHi = Color(hex: 0x173A2B)
    static let field = Color(hex: 0x08170F)
    static let felt = Color(hex: 0x1F6B45)

    // Ink
    static let ivory = Color(hex: 0xF3EBDD)
    static let muted = Color(hex: 0xA9B5AC)
    static let ink = Color(hex: 0x1A140A)

    // Accents
    static let wine = Color(hex: 0xC96670)
    static let ruby = Color(hex: 0x8A1F2B)
    static let sage = Color(hex: 0x9FC7A8)
    static let platinum = Color(hex: 0xD9E4EC)

    // Champagne gold
    static let g1 = Color(hex: 0xE9D3A0)
    static let g2 = Color(hex: 0xC9A45C)
    static let g3 = Color(hex: 0x9C7A3C)
    static let g4 = Color(hex: 0x6E5428)

    static let gold = LinearGradient(colors: [g1, g2, g3], startPoint: .top, endPoint: .bottom)
    static let metal = LinearGradient(colors: [Color(hex: 0xF3E4BF), g2, g4, g2, Color(hex: 0xEBD7A6)],
                                      startPoint: .topLeading, endPoint: .bottomTrailing)
    static let hairline = LinearGradient(colors: [g1.opacity(0.75), g2.opacity(0.10)],
                                         startPoint: .top, endPoint: .bottom)
    static let cardFill = LinearGradient(colors: [Color(hex: 0x173A2B, opacity: 0.94), Color(hex: 0x0D2219, opacity: 0.94)],
                                         startPoint: .top, endPoint: .bottom)
}

// MARK: - Typography (system Didot + Avenir Next + Menlo — no downloads needed)

enum LuxFont {
    enum Weight {
        case regular, medium, demibold, bold
        var postscript: String {
            switch self {
            case .regular: "AvenirNext-Regular"
            case .medium: "AvenirNext-Medium"
            case .demibold: "AvenirNext-DemiBold"
            case .bold: "AvenirNext-Bold"
            }
        }
    }

    static func display(_ size: CGFloat, relativeTo style: Font.TextStyle = .title) -> Font {
        .custom("Didot", size: size, relativeTo: style)
    }
    static func displayBold(_ size: CGFloat) -> Font {
        .custom("Didot-Bold", size: size, relativeTo: .title)
    }
    static func text(_ size: CGFloat, _ weight: Weight = .regular, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom(weight.postscript, size: size, relativeTo: style)
    }
    static func mono(_ size: CGFloat) -> Font {
        .custom("Menlo-Regular", size: size, relativeTo: .body)
    }
}

extension View {
    /// Small-caps style eyebrow label in champagne gold.
    func luxLabel(_ color: Color = Lux.g2, size: CGFloat = 11) -> some View {
        self.font(LuxFont.text(size, .demibold, relativeTo: .caption))
            .tracking(size * 0.2)
            .textCase(.uppercase)
            .foregroundStyle(color)
    }
}

// MARK: - Haptics

@MainActor
enum Haptics {
    static func tap() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func soft() { UIImpactFeedbackGenerator(style: .soft).impactOccurred() }
    static func select() { UISelectionFeedbackGenerator().selectionChanged() }
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func warning() { UINotificationFeedbackGenerator().notificationOccurred(.warning) }
}

// MARK: - Russian plurals

func plural(_ n: Int, _ one: String, _ many: String) -> String {
    n == 1 ? one : many
}

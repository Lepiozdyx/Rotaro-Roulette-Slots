import SwiftUI
import UIKit

/// Text field with floating label, gold focus glow and inline error.
struct LuxField: View {
    let title: String
    @Binding var text: String
    var isSecure = false
    var keyboard: UIKeyboardType = .default
    var contentType: UITextContentType? = nil
    var capitalization: TextInputAutocapitalization = .never
    var error: String? = nil

    @FocusState private var focused: Bool
    @State private var revealed = false

    private var floating: Bool { focused || !text.isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 12) {
                ZStack(alignment: .leading) {
                    Text(title)
                        .font(LuxFont.text(16, floating ? .demibold : .regular))
                        .foregroundStyle(floating ? Lux.g2 : Lux.ivory.opacity(0.5))
                        .scaleEffect(floating ? 0.74 : 1, anchor: .leading)
                        .offset(y: floating ? -13 : 0)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                    input
                        .offset(y: floating ? 8 : 0)
                }
                if isSecure {
                    Button {
                        Haptics.select()
                        revealed.toggle()
                    } label: {
                        LuxIcon(revealed ? .eyeSlash : .eye, size: 22, color: Lux.g2)
                            .contentTransition(.opacity)
                            .frame(width: 32, height: 32)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(revealed ? "Hide password" : "Show password")
                }
            }
            .padding(.horizontal, 18)
            .frame(height: 60)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Lux.field))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: focused ? 1.1 : 0.8)
            )
            .shadow(color: Lux.g2.opacity(focused ? 0.22 : 0), radius: 10)
            .contentShape(Rectangle())
            .onTapGesture { focused = true }

            if let error {
                Text(error)
                    .font(LuxFont.text(12, .medium))
                    .foregroundStyle(Lux.wine)
                    .padding(.leading, 6)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .animation(.spring(response: 0.32, dampingFraction: 0.82), value: floating)
        .animation(.easeOut(duration: 0.2), value: focused)
        .animation(.easeOut(duration: 0.22), value: error)
    }

    private var borderColor: Color {
        if error != nil { return Lux.wine.opacity(0.8) }
        return focused ? Lux.g2 : Lux.g2.opacity(0.22)
    }

    @ViewBuilder private var input: some View {
        Group {
            if isSecure && !revealed {
                SecureField("", text: $text)
            } else {
                TextField("", text: $text)
            }
        }
        .font(LuxFont.text(16, .medium))
        .foregroundStyle(Lux.ivory)
        .tint(Lux.g1)
        .keyboardType(keyboard)
        .textContentType(contentType)
        .textInputAutocapitalization(capitalization)
        .autocorrectionDisabled()
        .focused($focused)
        .accessibilityLabel(title)
    }
}

/// Field-looking button that opens a date picker.
struct LuxDateField: View {
    let title: String
    let date: Date?
    var error: String? = nil
    let action: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Button {
                Haptics.tap()
                action()
            } label: {
                HStack {
                    ZStack(alignment: .leading) {
                        Text(title)
                            .font(LuxFont.text(16, date == nil ? .regular : .demibold))
                            .foregroundStyle(date == nil ? Lux.ivory.opacity(0.5) : Lux.g2)
                            .scaleEffect(date == nil ? 1 : 0.74, anchor: .leading)
                            .offset(y: date == nil ? 0 : -13)
                        if let date {
                            Text(Fmt.longDate(date))
                                .font(LuxFont.text(16, .medium))
                                .foregroundStyle(Lux.ivory)
                                .offset(y: 8)
                        }
                    }
                    Spacer()
                    LuxIcon(.calendar, size: 22, color: Lux.g2)
                }
                .padding(.horizontal, 18)
                .frame(height: 60)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Lux.field))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(error != nil ? Lux.wine.opacity(0.8) : Lux.g2.opacity(0.22), lineWidth: 0.8))
            }
            .buttonStyle(PressScale(scale: 0.985))
            .accessibilityLabel(title)
            .accessibilityValue(date.map(Fmt.longDate) ?? "Not selected")

            if let error {
                Text(error).font(LuxFont.text(12, .medium)).foregroundStyle(Lux.wine).padding(.leading, 6)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .animation(.spring(response: 0.32, dampingFraction: 0.82), value: date)
        .animation(.easeOut(duration: 0.22), value: error)
    }
}

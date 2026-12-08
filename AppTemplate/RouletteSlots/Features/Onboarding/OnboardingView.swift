import SwiftUI

/// Three intro screens shown before registration: what the club app is for.
struct OnboardingView: View {
    @Environment(AppStore.self) private var store
    @State private var page = 0

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                HStack(spacing: 8) {
                    LuxIcon(.crown, size: 18, color: Lux.g2)
                    Text("Rotaro Roulette & Slots").font(LuxFont.display(19)).foregroundStyle(Lux.ivory)
                }
                Spacer()
                if page < 2 {
                    Button("Skip") { finish() }
                        .font(LuxFont.text(14, .medium))
                        .foregroundStyle(Lux.muted)
                        .transition(.opacity)
                }
            }
            .padding(.horizontal, 24)
            .frame(height: 48)

            TabView(selection: $page) {
                OnboardPage(numeral: "I", eyebrow: "Roulette",
                            title: "Your seat\nat the table",
                            text: "Choose your table, time and seat in advance. No queues — the croupier will be waiting for you.") {
                    RouletteWheel(rpm: 5, ball: true, active: page == 0)
                        .padding(18)
                }
                .tag(0)

                OnboardPage(numeral: "II", eyebrow: "Slots",
                            title: "A machine\nthat waits for you",
                            text: "Reserve your favourite machine for 30 minutes. For that time it's yours alone.") {
                    SlotMachineArt(active: page == 1)
                        .padding(.horizontal, 30)
                }
                .tag(1)

                OnboardPage(numeral: "III", eyebrow: "Privileges",
                            title: "Your pass\nand club rewards",
                            text: "A QR pass at the door, points for every visit and rewards: coffee, cloakroom, lounge. 100 points as a welcome gift.") {
                    PassPreviewArt(active: page == 2)
                }
                .tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .onChange(of: page) { _, _ in Haptics.select() }

            PageDots(count: 3, index: page)
                .padding(.bottom, 22)

            Button {
                if page < 2 {
                    withAnimation(.easeInOut(duration: 0.3)) { page += 1 }
                } else {
                    finish()
                }
            } label: {
                HStack(spacing: 10) {
                    Text(page < 2 ? "Next" : "Join the club")
                        .contentTransition(.opacity)
                    LuxIcon(page < 2 ? .chevronRight : .crown, size: 16, color: Lux.ink, lineWidth: 1.8)
                }
            }
            .buttonStyle(GoldButtonStyle(sheen: false))
            .padding(.horizontal, 24)
            .animation(.easeInOut(duration: 0.25), value: page)

            Text("Guests 18+ only · Play responsibly")
                .font(LuxFont.text(11.5))
                .foregroundStyle(Lux.muted.opacity(0.75))
                .padding(.top, 14)
                .padding(.bottom, 6)
        }
    }

    private func finish() {
        Haptics.tap()
        store.hasSeenOnboarding = true
    }
}

private struct OnboardPage<Art: View>: View {
    let numeral: String
    let eyebrow: String
    let title: String
    let text: String
    @ViewBuilder var art: () -> Art

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                DecoFan(rays: 21)
                    .stroke(Lux.g2.opacity(0.12), lineWidth: 0.8)
                    .frame(height: 220)
                    .offset(y: -40)
                Circle()
                    .fill(RadialGradient(colors: [Lux.g2.opacity(0.16), .clear], center: .center, startRadius: 0, endRadius: 190))
                    .frame(width: 380, height: 380)
                art()
            }
            .frame(maxHeight: .infinity)

            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    Text(numeral).font(LuxFont.display(15)).foregroundStyle(Lux.g2)
                    Rectangle().fill(Lux.g2.opacity(0.6)).frame(width: 22, height: 0.75)
                    Text(eyebrow).luxLabel()
                }
                Text(title)
                    .font(LuxFont.display(38))
                    .foregroundStyle(Lux.ivory)
                    .lineSpacing(-2)
                    .fixedSize(horizontal: false, vertical: true)
                Text(text)
                    .font(LuxFont.text(16))
                    .foregroundStyle(Lux.muted)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 28)
            .padding(.bottom, 26)
        }
    }
}

private struct PageDots: View {
    let count: Int
    let index: Int
    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<count, id: \.self) { i in
                Capsule()
                    .fill(i == index ? AnyShapeStyle(Lux.gold) : AnyShapeStyle(Lux.g2.opacity(0.28)))
                    .frame(width: i == index ? 28 : 7, height: 7)
            }
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.75), value: index)
        .accessibilityElement()
        .accessibilityLabel("Page \(index + 1) of \(count)")
    }
}

/// Third onboarding illustration: club card + entry ticket + welcome points.
private struct PassPreviewArt: View {
    let active: Bool
    private static let previewQR = QR.image("RS|WELCOME")

    var body: some View {
        ZStack {
            // Club card
            MiniClubCard()
                .frame(width: 250)
                .rotationEffect(.degrees(-11))
                .offset(x: -46, y: -62)

            // Ticket with QR
            VStack(spacing: 10) {
                HStack {
                    Text("Pass").luxLabel(Lux.bg1, size: 9)
                    Spacer()
                    Text("№ 7A3F21C0").font(LuxFont.mono(9)).foregroundStyle(Lux.bg1.opacity(0.7))
                }
                if let img = Self.previewQR {
                    Image(uiImage: img).interpolation(.none).resizable().scaledToFit()
                        .frame(width: 118, height: 118)
                        .overlay(ScanLine(active: active))
                }
                Text("Main Hall · 18:30").font(LuxFont.text(11, .demibold)).foregroundStyle(Lux.bg1)
            }
            .padding(16)
            .frame(width: 168)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(LinearGradient(colors: [Lux.ivory, Color(hex: 0xE6DAC2)], startPoint: .top, endPoint: .bottom)))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Lux.metal, lineWidth: 1.5))
            .shadow(color: .black.opacity(0.5), radius: 24, y: 14)
            .rotationEffect(.degrees(7))
            .offset(x: 58, y: 34)

            // Points medal
            VStack(spacing: 0) {
                Text("+100")
                    .font(LuxFont.display(28))
                    .foregroundStyle(Lux.ink)
                Text("points").font(LuxFont.text(9, .demibold)).tracking(1.5).textCase(.uppercase).foregroundStyle(Lux.ink.opacity(0.7))
            }
            .frame(width: 92, height: 92)
            .background(Circle().fill(Lux.gold))
            .overlay(Circle().strokeBorder(Color.white.opacity(0.55), lineWidth: 1).padding(4))
            .overlay(Circle().strokeBorder(Lux.g4.opacity(0.5), style: StrokeStyle(lineWidth: 1, dash: [2, 3])).padding(9))
            .shadow(color: Lux.g2.opacity(0.5), radius: 18)
            .offset(x: -78, y: 92)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityHidden(true)
    }
}

struct MiniClubCard: View {
    var name = "MEMBER OF THE CLUB"
    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(LinearGradient(colors: [Color(hex: 0x1E5A40), Color(hex: 0x0B2A1D)], startPoint: .topLeading, endPoint: .bottomTrailing))
            Guilloche(color: Lux.g2.opacity(0.22))
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("R&S").font(LuxFont.display(20)).foregroundStyle(Lux.gold)
                    Spacer()
                    Text("Emerald").luxLabel(Lux.sage, size: 8)
                }
                Spacer()
                Text(name).font(LuxFont.display(13)).tracking(1.5).foregroundStyle(Lux.ivory)
                Text("RS-000 001").font(LuxFont.mono(9)).tracking(1.5).foregroundStyle(Lux.g1.opacity(0.8)).padding(.top, 3)
            }
            .padding(16)
        }
        .aspectRatio(1.586, contentMode: .fit)
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Lux.hairline, lineWidth: 1))
        .shadow(color: .black.opacity(0.5), radius: 20, y: 12)
    }
}

import SwiftUI

struct RewardsView: View {
    @Environment(AppStore.self) private var store
    @State private var mode = 0
    @State private var pending: Reward?
    @State private var fresh: UUID?
    @State private var errorText: String?

    var body: some View {
        let points = store.member?.points ?? 0
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                balance(points).appearIn(0)

                LuxSegmented(options: [(0, "Catalogue"), (1, "My rewards")], selection: $mode)
                    .appearIn(0.06)

                Group {
                    if mode == 0 {
                        VStack(spacing: 14) {
                            ForEach(Array(Catalog.rewards.enumerated()), id: \.element.id) { i, r in
                                RewardCard(reward: r, points: points) {
                                    Haptics.tap()
                                    pending = r
                                }
                                .appearIn(0.1 + Double(i) * 0.05)
                            }
                        }
                    } else if store.myRewards.isEmpty {
                        EmptyStateView(glyph: .gift, title: "No rewards yet",
                                       message: "Redeem points in the catalogue — your voucher code will appear here.")
                    } else {
                        VStack(spacing: 14) {
                            ForEach(store.myRewards) { r in
                                VoucherCard(item: r, highlighted: r.id == fresh) {
                                    withAnimation(.spring) { store.markUsed(r.id) }
                                }
                                .transition(.asymmetric(insertion: .move(edge: .top).combined(with: .opacity), removal: .opacity))
                            }
                        }
                    }
                }
                .id(mode)
                .transition(.opacity.combined(with: .offset(y: 12)))
            }
            .padding(.horizontal, 20)
            .animation(.spring(response: 0.45, dampingFraction: 0.85), value: mode)
        }
        .scrollIndicators(.hidden)
        .contentMargins(.bottom, 40, for: .scrollContent)
        .safeAreaInset(edge: .top, spacing: 0) { LuxNavHeader(title: "Rewards") }
        .confirmationDialog(pending.map { "Redeem \($0.cost) points?" } ?? "",
                            isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }),
                            titleVisibility: .visible, presenting: pending) { r in
            Button("Get \(r.title)") { redeem(r) }
            Button("Cancel", role: .cancel) {}
        } message: { r in
            Text(r.detail)
        }
        .alert("Something went wrong", isPresented: Binding(get: { errorText != nil }, set: { if !$0 { errorText = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(errorText ?? "") }
        .luxScreen()
    }

    private func balance(_ points: Int) -> some View {
        ZStack(alignment: .topLeading) {
            Guilloche(color: Lux.g2.opacity(0.13))
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            VStack(alignment: .leading, spacing: 8) {
                Text("Points balance").luxLabel()
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text("\(points)")
                        .font(LuxFont.display(58))
                        .foregroundStyle(Lux.gold)
                        .contentTransition(.numericText(value: Double(points)))
                    Text(plural(points, "point", "points"))
                        .font(LuxFont.display(22)).foregroundStyle(Lux.g2)
                }
                Text("+\(BookingRules.pointsPerVisit) for every visit · \(BookingRules.welcomePoints) welcome points included")
                    .font(LuxFont.text(13)).foregroundStyle(Lux.muted).lineSpacing(2)
            }
            .padding(20)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .luxCard(corners: true)
        .animation(.spring(response: 0.6, dampingFraction: 0.8), value: points)
    }

    private func redeem(_ r: Reward) {
        do {
            var item: RedeemedReward?
            try withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) { item = try store.redeem(r) }
            Haptics.success()
            Task {
                try? await Task.sleep(for: .milliseconds(650))
                fresh = item?.id
                withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) { mode = 1 }
            }
        } catch {
            errorText = error.localizedDescription
            Haptics.warning()
        }
    }
}

private struct RewardCard: View {
    let reward: Reward
    let points: Int
    let onRedeem: () -> Void

    var body: some View {
        let affordable = points >= reward.cost
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 14) {
                Medallion(glyph: reward.glyph, size: 52)
                VStack(alignment: .leading, spacing: 4) {
                    Text(reward.title).font(LuxFont.text(18, .demibold)).foregroundStyle(Lux.ivory)
                    Text(reward.detail).font(LuxFont.text(14)).foregroundStyle(Lux.muted)
                    Text("\(reward.cost) points").font(LuxFont.display(18)).foregroundStyle(Lux.gold).padding(.top, 2)
                }
                Spacer(minLength: 0)
            }
            if affordable {
                Button("Redeem", action: onRedeem).buttonStyle(GoldButtonStyle(height: 48))
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.black.opacity(0.35))
                            Capsule().fill(Lux.gold.opacity(0.7))
                                .frame(width: max(6, geo.size.width * CGFloat(points) / CGFloat(reward.cost)))
                        }
                    }
                    .frame(height: 5)
                    let left = reward.cost - points
                    Text("\(left) more \(plural(left, "point", "points")) needed")
                        .font(LuxFont.text(13, .demibold)).foregroundStyle(Lux.muted)
                }
            }
        }
        .padding(18)
        .luxCard()
        .animation(.spring, value: affordable)
    }
}

private struct VoucherShape: Shape {
    var notchX: CGFloat
    var r: CGFloat = 18
    var n: CGFloat = 11

    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX + r, y: rect.minY))
        p.addLine(to: CGPoint(x: notchX - n, y: rect.minY))
        p.addArc(center: CGPoint(x: notchX, y: rect.minY), radius: n, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: true)
        p.addLine(to: CGPoint(x: rect.maxX - r, y: rect.minY))
        p.addArc(center: CGPoint(x: rect.maxX - r, y: rect.minY + r), radius: r, startAngle: .degrees(-90), endAngle: .degrees(0), clockwise: false)
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - r))
        p.addArc(center: CGPoint(x: rect.maxX - r, y: rect.maxY - r), radius: r, startAngle: .degrees(0), endAngle: .degrees(90), clockwise: false)
        p.addLine(to: CGPoint(x: notchX + n, y: rect.maxY))
        p.addArc(center: CGPoint(x: notchX, y: rect.maxY), radius: n, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: true)
        p.addLine(to: CGPoint(x: rect.minX + r, y: rect.maxY))
        p.addArc(center: CGPoint(x: rect.minX + r, y: rect.maxY - r), radius: r, startAngle: .degrees(90), endAngle: .degrees(180), clockwise: false)
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + r))
        p.addArc(center: CGPoint(x: rect.minX + r, y: rect.minY + r), radius: r, startAngle: .degrees(180), endAngle: .degrees(270), clockwise: false)
        p.closeSubpath()
        return p
    }
}

private struct VoucherCard: View {
    let item: RedeemedReward
    let highlighted: Bool
    let onUse: () -> Void
    @State private var glow = false
    private let stub: CGFloat = 86

    var body: some View {
        HStack(spacing: 0) {
            VStack {
                Medallion(glyph: item.reward?.glyph ?? .gift, size: 48)
            }
            .frame(width: stub)
            .frame(maxHeight: .infinity)
            .background(Lux.gold.opacity(0.12))

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(item.reward?.title ?? "Reward").font(LuxFont.text(17, .demibold)).foregroundStyle(Lux.ivory)
                    Spacer()
                    StatusChip(text: item.used ? "Used" : "Active", color: item.used ? Lux.muted : Lux.sage)
                }
                Text(item.code)
                    .font(LuxFont.mono(22)).tracking(4)
                    .foregroundStyle(Lux.gold)
                    .textSelection(.enabled)
                Text("Received \(Fmt.longDate(item.date))").font(LuxFont.text(12)).foregroundStyle(Lux.muted)
                if !item.used {
                    Button("Mark as used", action: onUse)
                        .font(LuxFont.text(12, .demibold))
                        .foregroundStyle(Lux.g2)
                        .padding(.top, 2)
                }
            }
            .padding(.leading, 18).padding(.trailing, 16).padding(.vertical, 16)
        }
        .background(Lux.cardFill)
        .clipShape(VoucherShape(notchX: stub))
        .overlay(VoucherShape(notchX: stub).stroke(Lux.hairline, lineWidth: 0.9))
        .overlay(alignment: .leading) {
            VLine().stroke(Lux.g2.opacity(0.5), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                .frame(width: 1)
                .padding(.vertical, 14)
                .offset(x: stub)
        }
        .shadow(color: highlighted && glow ? Lux.g2.opacity(0.55) : .black.opacity(0.35), radius: highlighted && glow ? 22 : 16, y: 10)
        .opacity(item.used ? 0.55 : 1)
        .onAppear {
            guard highlighted else { return }
            withAnimation(.easeInOut(duration: 0.8).repeatCount(4, autoreverses: true)) { glow = true }
        }
    }
}

private struct VLine: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        return p
    }
}

import SwiftUI

struct ClubView: View {
    @Environment(AppStore.self) private var store
    @State private var showRules = false
    @State private var confirmSignOut = false
    @State private var confirmDeletion = false
    @State private var deletionFailed = false
    @State private var progress: CGFloat = 0

    var body: some View {
        ScrollView {
            if let m = store.member {
                VStack(spacing: 20) {
                    profile(m).appearIn(0)
                    tierCard.appearIn(0.06)
                    stats(m).appearIn(0.12)
                    menu(m).appearIn(0.18)

                    Button {
                        Haptics.tap()
                        confirmSignOut = true
                    } label: {
                        HStack(spacing: 10) {
                            LuxIcon(.logout, size: 17, color: Lux.wine)
                            Text("Sign out")
                        }
                    }
                    .buttonStyle(GhostButtonStyle(color: Lux.wine))
                    .appearIn(0.24)

                    VStack(spacing: 8) {
                        Button(role: .destructive) {
                            Haptics.warning()
                            deletionFailed = false
                            confirmDeletion = true
                        } label: {
                            Label("Delete account", systemImage: "trash")
                                .font(LuxFont.text(16, .bold))
                                .foregroundStyle(Lux.ivory)
                                .padding(.horizontal, 16)
                                .frame(maxWidth: .infinity, minHeight: 50)
                                .background(Lux.ruby, in: RoundedRectangle(cornerRadius: 14))
                                .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Lux.wine, lineWidth: 1))
                        }
                        .buttonStyle(PressScale())

                        if deletionFailed {
                            Text("Couldn't delete your account. Please try again.")
                                .font(LuxFont.text(13, .medium))
                                .foregroundStyle(Lux.wine)
                        }
                    }
                    .appearIn(0.24)

                    VStack(spacing: 8) {
                        DecoDivider(width: 140)
                        Text("Rotaro · Private Club").font(LuxFont.display(14)).foregroundStyle(Lux.muted)
                        Text("Play responsibly · 18+").font(LuxFont.text(11)).foregroundStyle(Lux.muted.opacity(0.7))
                    }
                    .padding(.top, 6)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
            }
        }
        .scrollIndicators(.hidden)
        .contentMargins(.bottom, 120, for: .scrollContent)
        .sheet(isPresented: $showRules) {
            RulesView().presentationBackground(Lux.bg1).presentationCornerRadius(28)
        }
        .confirmationDialog("Sign out?", isPresented: $confirmSignOut, titleVisibility: .visible) {
            Button("Sign out", role: .destructive) { store.signOut() }
            Button("Stay", role: .cancel) {}
        } message: {
            Text("Your bookings and points are saved and will be waiting next time you sign in.")
        }
        .alert("Permanently delete your account?", isPresented: $confirmDeletion) {
            Button("Cancel", role: .cancel) {}
            Button("Delete account", role: .destructive) {
                do { try store.deleteAccount() }
                catch { deletionFailed = true }
            }
        } message: {
            Text("Your profile, bookings, favourites, points and rewards will be permanently deleted from this device. This cannot be undone.")
        }
        .luxScreen()
    }

    // MARK: Profile

    private func profile(_ m: Member) -> some View {
        VStack(spacing: 10) {
            ZStack {
                TimelineView(.animation(minimumInterval: 1 / 30)) { tl in
                    Circle()
                        .strokeBorder(Lux.g2.opacity(0.5), style: StrokeStyle(lineWidth: 1, dash: [1, 5]))
                        .frame(width: 116, height: 116)
                        .rotationEffect(.degrees(tl.date.timeIntervalSinceReferenceDate * 8))
                }
                Circle()
                    .fill(RadialGradient(colors: [Lux.cardHi, Lux.bg0], center: .top, startRadius: 0, endRadius: 70))
                    .overlay(Circle().strokeBorder(Lux.metal, lineWidth: 1.6))
                    .frame(width: 96, height: 96)
                    .shadow(color: Lux.g2.opacity(0.25), radius: 16)
                Text(m.initials).font(LuxFont.display(36)).foregroundStyle(Lux.gold)
            }
            Text(m.fullName).font(LuxFont.display(30)).foregroundStyle(Lux.ivory)
            HStack(spacing: 10) {
                Text(m.memberNumber).font(LuxFont.mono(13)).tracking(1.5).foregroundStyle(Lux.muted)
                StatusChip(text: store.tier.title, color: store.tier.color)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 6)
    }

    // MARK: Tier

    private var tierCard: some View {
        let visits = store.completedVisits
        let tier = store.tier
        let next = tier.next
        let span = CGFloat((next?.threshold ?? tier.threshold + 1) - tier.threshold)
        let value = next == nil ? 1 : CGFloat(visits - tier.threshold) / span
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Member tier").luxLabel()
                Spacer()
                if let next {
                    let left = next.threshold - visits
                    Text("\(left) \(plural(left, "visit", "visits")) to \(next.title)")
                        .font(LuxFont.text(12, .demibold)).foregroundStyle(Lux.muted)
                } else {
                    Text("Top tier").font(LuxFont.text(12, .demibold)).foregroundStyle(Lux.platinum)
                }
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.black.opacity(0.35))
                    Capsule().fill(Lux.gold)
                        .frame(width: max(8, geo.size.width * progress))
                        .shadow(color: Lux.g2.opacity(0.6), radius: 6)
                }
            }
            .frame(height: 8)
            .onAppear {
                withAnimation(.spring(response: 1.1, dampingFraction: 0.8).delay(0.3)) { progress = value }
            }
            .onChange(of: value) { _, v in withAnimation(.spring) { progress = v } }

            HStack {
                ForEach(Tier.allCases, id: \.self) { t in
                    HStack(spacing: 6) {
                        Rhombus()
                            .fill(t.rawValue <= tier.rawValue ? AnyShapeStyle(Lux.gold) : AnyShapeStyle(Color.clear))
                            .overlay(Rhombus().stroke(Lux.g2, lineWidth: 0.8))
                            .frame(width: 8, height: 10)
                        Text(t.title).font(LuxFont.text(12, .demibold))
                            .foregroundStyle(t == tier ? Lux.g1 : Lux.muted)
                    }
                    if t != .diamond { Spacer() }
                }
            }
        }
        .padding(18)
        .luxCard(corners: true)
    }

    private func stats(_ m: Member) -> some View {
        HStack(spacing: 12) {
            stat("\(store.completedVisits)", "Visits")
            stat("\(m.points)", "Points")
            stat("\(m.favorites.count)", "Favourites")
        }
    }

    private func stat(_ value: String, _ title: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(LuxFont.display(28)).foregroundStyle(Lux.gold)
                .contentTransition(.numericText())
            Text(title).luxLabel(Lux.muted, size: 9)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .luxCard(radius: 18)
    }

    // MARK: Menu

    private func menu(_ m: Member) -> some View {
        VStack(spacing: 0) {
            NavigationLink(value: Route.rewards) {
                MenuRow(glyph: .gift, title: "Rewards", trailing: "\(m.points) points")
            }
            divider
            NavigationLink(value: Route.favorites) {
                MenuRow(glyph: .heart, title: "Favourites", trailing: m.favorites.isEmpty ? nil : "\(m.favorites.count)")
            }
            divider
            Button { showRules = true } label: {
                MenuRow(glyph: .book, title: "Club rules")
            }
            divider
            Toggle(isOn: Binding(get: { m.notifications }, set: { store.setNotifications($0) })) {
                HStack(spacing: 14) {
                    Medallion(glyph: .bell, size: 38)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Reminders").font(LuxFont.text(16, .demibold)).foregroundStyle(Lux.ivory)
                        Text("An hour before your visit").font(LuxFont.text(12)).foregroundStyle(Lux.muted)
                    }
                }
            }
            .toggleStyle(GoldToggleStyle())
            .padding(.horizontal, 16).padding(.vertical, 12)
        }
        .buttonStyle(PressScale(scale: 0.985))
        .luxCard()
    }

    private var divider: some View {
        Rectangle().fill(Lux.g2.opacity(0.12)).frame(height: 0.75).padding(.leading, 68)
    }
}

private struct MenuRow: View {
    let glyph: Glyph
    let title: String
    var trailing: String? = nil

    var body: some View {
        HStack(spacing: 14) {
            Medallion(glyph: glyph, size: 38)
            Text(title).font(LuxFont.text(16, .demibold)).foregroundStyle(Lux.ivory)
            Spacer()
            if let trailing {
                Text(trailing).font(LuxFont.text(13, .medium)).foregroundStyle(Lux.g1)
            }
            LuxIcon(.chevronRight, size: 14, color: Lux.g2)
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}

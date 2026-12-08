import SwiftUI
import UIKit

struct RouletteSlotsApp: View {
    @State private var store = AppStore()

    var body: some View {
            RootView()
                .environment(store)
                .preferredColorScheme(.dark)
                .tint(Lux.g2)
    }
}

struct RootView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.scenePhase) private var scenePhase

    private enum Stage { case onboarding, auth, main }

    private var stage: Stage {
        if store.member != nil { return .main }
        return store.hasSeenOnboarding ? .auth : .onboarding
    }

    var body: some View {
        ZStack {
            FeltBackground()
            switch stage {
            case .onboarding:
                OnboardingView()
                    .transition(.opacity)
            case .auth:
                AuthView()
                    .transition(.opacity)
            case .main:
                MainTabView()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: stage)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { store.refresh() }
        }
    }
}

struct MainTabView: View {
    @State private var router = Router()

    var body: some View {
        @Bindable var router = router
        ZStack(alignment: .bottom) {
            TabView(selection: $router.tab) {
                NavigationStack(path: $router.floorPath) {
                    FloorView().navigationDestination(for: Route.self, destination: destination)
                }
                .toolbar(.hidden, for: .tabBar)
                .tag(Tab.floor)

                NavigationStack(path: $router.visitsPath) {
                    VisitsView().navigationDestination(for: Route.self, destination: destination)
                }
                .toolbar(.hidden, for: .tabBar)
                .tag(Tab.visits)

                NavigationStack {
                    PassView()
                }
                .toolbar(.hidden, for: .tabBar)
                .tag(Tab.pass)

                NavigationStack(path: $router.clubPath) {
                    ClubView().navigationDestination(for: Route.self, destination: destination)
                }
                .toolbar(.hidden, for: .tabBar)
                .tag(Tab.club)
            }

            if !router.tabBarHidden {
                LuxTabBar(selection: $router.tab)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.42, dampingFraction: 0.86), value: router.tabBarHidden)
        .ignoresSafeArea(.keyboard)
        .environment(router)
    }

    @ViewBuilder
    private func destination(_ route: Route) -> some View {
        switch route {
        case .tables: VenueListView(kind: .roulette)
        case .machines: VenueListView(kind: .slot)
        case .booking(let id):
            if let v = Catalog.venue(id) { BookingView(venue: v) }
        case .reschedule(let id):
            RescheduleContainer(bookingID: id)
        case .rewards: RewardsView()
        case .favorites: FavoritesView()
        }
    }
}

private struct RescheduleContainer: View {
    let bookingID: UUID
    @Environment(AppStore.self) private var store
    var body: some View {
        if let b = store.booking(bookingID), let v = b.venue {
            BookingView(venue: v, rescheduling: b)
        }
    }
}

struct LuxTabBar: View {
    @Binding var selection: Tab
    @Namespace private var ns

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Tab.allCases, id: \.self) { tab in
                let on = tab == selection
                Button {
                    guard !on else { return }
                    Haptics.select()
                    selection = tab
                } label: {
                    VStack(spacing: 5) {
                        LuxIcon(tab.glyph, size: 23, color: on ? Lux.g1 : Lux.muted.opacity(0.85))
                            .scaleEffect(on ? 1.1 : 1)
                            .offset(y: on ? -1 : 0)
                        Text(tab.title)
                            .font(LuxFont.text(10, .demibold))
                            .tracking(1.1)
                            .textCase(.uppercase)
                            .foregroundStyle(on ? Lux.g1 : Lux.muted.opacity(0.85))
                        ZStack {
                            if on {
                                Rhombus().fill(Lux.g2)
                                    .frame(width: 6, height: 6)
                                    .shadow(color: Lux.g2, radius: 4)
                                    .matchedGeometryEffect(id: "dot", in: ns)
                            }
                        }
                        .frame(height: 6)
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tab.title)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .animation(.spring(response: 0.38, dampingFraction: 0.78), value: selection)
        .padding(.top, 12)
        .padding(.bottom, 2)
        .background {
            ZStack {
                Rectangle().fill(.ultraThinMaterial)
                Lux.bg0.opacity(0.78)
            }
            .overlay(alignment: .top) {
                LinearGradient(colors: [.clear, Lux.g2.opacity(0.75), .clear], startPoint: .leading, endPoint: .trailing)
                    .frame(height: 0.75)
            }
            .ignoresSafeArea(edges: .bottom)
        }
    }
}

// Keep the swipe-back gesture even with the custom header.
extension UINavigationController: @retroactive UIGestureRecognizerDelegate {
    override open func viewDidLoad() {
        super.viewDidLoad()
        interactivePopGestureRecognizer?.delegate = self
    }

    public func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        viewControllers.count > 1
    }
}

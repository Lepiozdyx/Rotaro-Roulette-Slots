import SwiftUI

struct LaunchView: View {
    let route: LaunchRoute

    var body: some View {
        Group {
            switch route {
            case .loading:
                LoadingView()
            case .native:
                RouletteSlotsApp()
            case .web(let url):
                ZStack {
                    Color.black.ignoresSafeArea()
                    WebView(url: url)
                }
            }
        }
        .background {
            RouteWindowConfiguration(route: route)
                .frame(width: 0, height: 0)
                .allowsHitTesting(false)
        }
    }
}

private struct LoadingView: View {
    var body: some View {
        VStack(spacing: 0) {
            ClubWelcomeHeader()

            loadingTitle
                .foregroundStyle(Lux.gold)
                .overlay {
                    SheenSweep(period: 2.8)
                        .mask { loadingTitle }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(.horizontal, 24)
        .ignoresSafeArea(.container, edges: .top)
        .background(FeltBackground())
        .preferredColorScheme(.dark)
    }

    private var loadingTitle: some View {
        Text("Loading...")
            .font(LuxFont.display(38))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
    }
}

import SwiftUI

@main
struct OrbitPILEApp: App {
    @State private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            RootTabView(appState: appState)
                .tint(ZineTheme.coral)
                .onAppear {
                    applyLaunchArgumentsIfPresent()
                }
        }
    }

    private func applyLaunchArgumentsIfPresent() {
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-uitest-tab-history") {
            appState.selectedTab = .history
        } else if args.contains("-uitest-tab-server") {
            appState.selectedTab = .server
        } else if args.contains("-uitest-open-studio") || args.contains("-uitest-open-reveal") {
            if let first = appState.featuredNextItem ?? appState.items.first {
                appState.startRating(first)
            }
        }
    }
}

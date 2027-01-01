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

        if args.contains("-uitest-enable-all-modules") {
            for plugin in appState.modules {
                appState.setModuleEnabled(plugin.id, enabled: true)
            }
        }
        if args.contains("-uitest-movies-only") {
            appState.setOnlyModuleEnabled(MoviesModulePlugin.moduleID)
        } else if args.contains("-uitest-module-movies") {
            appState.setModuleEnabled(MoviesModulePlugin.moduleID, enabled: true)
            appState.selectModule(MoviesModulePlugin.moduleID)
        } else if args.contains("-uitest-module-games") {
            appState.setModuleEnabled(VideoGamesModulePlugin.moduleID, enabled: true)
            appState.selectModule(VideoGamesModulePlugin.moduleID)
        }

        if args.contains("-uitest-tab-history") {
            appState.selectedTab = .history
        } else if args.contains("-uitest-tab-server") {
            appState.selectedTab = .server
        } else if args.contains("-uitest-open-studio") || args.contains("-uitest-open-reveal") {
            if let first = appState.activeFeaturedNextItem ?? appState.activeItems.first {
                appState.startRating(first)
            }
        }
    }
}

import SwiftUI

struct RootTabView: View {
    @Bindable var appState: AppState

    var body: some View {
        TabView(selection: $appState.selectedTab) {
            ToRateQueueView(appState: appState)
                .tabItem {
                    Label("To Rate", systemImage: "books.vertical")
                }
                .tag(AppTab.toRate)

            HistoryLibraryView(appState: appState)
                .tabItem {
                    Label("History", systemImage: "checkmark.seal")
                }
                .tag(AppTab.history)

            ServerSettingsView(appState: appState)
                .tabItem {
                    Label("Server", systemImage: "slider.horizontal.3")
                }
                .tag(AppTab.server)
        }
        .fullScreenCover(item: $appState.activeRatingItem) { item in
            RatingStudioView(appState: appState, item: item)
        }
    }
}

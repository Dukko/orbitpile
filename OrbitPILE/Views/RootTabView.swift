import SwiftUI

struct RootTabView: View {
    @Bindable var appState: AppState
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    var body: some View {
        Group {
            if horizontalSizeClass == .regular {
                iPadSplitLayout
            } else {
                iPhoneTabLayout
            }
        }
        .fullScreenCover(item: $appState.activeRatingMediaItem) { item in
            RatingStudioView(appState: appState, item: item)
        }
    }

    private var iPhoneTabLayout: some View {
        TabView(selection: $appState.selectedTab) {
            ToRateQueueView(appState: appState)
                .tabItem {
                    Label("To Rate", systemImage: appState.activeModule.sfSymbol)
                }
                .tag(AppTab.toRate)

            HistoryLibraryView(appState: appState)
                .tabItem {
                    Label("History", systemImage: "checkmark.seal")
                }
                .tag(AppTab.history)

            ServerSettingsView(appState: appState)
                .tabItem {
                    Label("Settings", systemImage: "slider.horizontal.3")
                }
                .tag(AppTab.server)
        }
    }

    private var iPadSplitLayout: some View {
        NavigationSplitView {
            List {
                Section("Library") {
                    sidebarRow(
                        title: "To Rate",
                        systemImage: appState.activeModule.sfSymbol,
                        badge: appState.queueCount(for: appState.activeModuleID),
                        isSelected: appState.selectedTab == .toRate
                    ) {
                        appState.selectedTab = .toRate
                    }

                    sidebarRow(
                        title: "History",
                        systemImage: "checkmark.seal",
                        badge: nil,
                        isSelected: appState.selectedTab == .history
                    ) {
                        appState.selectedTab = .history
                    }

                    sidebarRow(
                        title: "Settings",
                        systemImage: "slider.horizontal.3",
                        badge: nil,
                        isSelected: appState.selectedTab == .server
                    ) {
                        appState.selectedTab = .server
                    }
                }

                Section("Modules") {
                    ForEach(appState.enabledModules, id: \.id) { plugin in
                        let isSelected = appState.activeModuleID == plugin.id && appState.selectedTab != .server
                        sidebarRow(
                            title: plugin.displayName,
                            systemImage: plugin.sfSymbol,
                            badge: appState.queueCount(for: plugin.id),
                            isSelected: isSelected
                        ) {
                            appState.selectModule(plugin.id)
                            if appState.selectedTab == .server {
                                appState.selectedTab = .toRate
                            }
                        }
                    }

                    Button {
                        appState.selectedTab = .server
                    } label: {
                        Label("Manage Modules", systemImage: "plus.circle")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(ZineTheme.cobalt)
                    }
                }
            }
            .listStyle(.sidebar)
            .scrollContentBackground(.hidden)
            .background(ZineTheme.paper.ignoresSafeArea())
            .navigationTitle("OrbitPILE")
            .safeAreaInset(edge: .bottom) {
                sidebarStatusFooter
            }
        } detail: {
            switch appState.selectedTab {
            case .toRate:
                ToRateQueueView(appState: appState)
            case .history:
                HistoryLibraryView(appState: appState)
            case .server:
                ServerSettingsView(appState: appState)
            }
        }
        .navigationSplitViewStyle(.balanced)
    }

    private func sidebarRow(
        title: String,
        systemImage: String,
        badge: Int?,
        isSelected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: systemImage)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(isSelected ? .white : ZineTheme.cobalt)
                    .frame(width: 24)
                Text(title)
                    .font(.body.weight(isSelected ? .bold : .medium))
                    .foregroundStyle(isSelected ? .white : ZineTheme.ink)
                Spacer(minLength: 4)
                if let badge, badge > 0 {
                    Text("\(badge)")
                        .font(.caption2.weight(.heavy))
                        .monospacedDigit()
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .foregroundStyle(isSelected ? ZineTheme.cobalt : .white)
                        .background(isSelected ? .white.opacity(0.95) : ZineTheme.coralSolid)
                        .clipShape(Capsule())
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(isSelected ? ZineTheme.cobaltSolid : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .listRowBackground(Color.clear)
        .listRowInsets(EdgeInsets(top: 2, leading: 8, bottom: 2, trailing: 8))
    }

    private var sidebarStatusFooter: some View {
        let isBooks = appState.activeModuleID == BooksModulePlugin.moduleID
        let isRefract = appState.isRefractModule(appState.activeModuleID)
        let label = isBooks ? appState.connectionMode.badgeLabel : (isRefract ? "Refract Live" : "Local Library")
        let dotColor = (isBooks && appState.connectionMode.isDemo) ? ZineTheme.cobalt : ZineTheme.teal

        return Button {
            appState.selectedTab = .server
        } label: {
            HStack(spacing: 8) {
                Circle()
                    .fill(dotColor)
                    .frame(width: 8, height: 8)
                Text(label)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(ZineTheme.cobalt)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(ZineTheme.secondaryInk)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(ZineTheme.card)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(ZineTheme.border, lineWidth: 1.25)
            )
            .padding(.horizontal, 12)
            .padding(.bottom, 10)
        }
        .buttonStyle(.plain)
    }
}

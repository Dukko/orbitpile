import SwiftUI

enum HistoryFilter: String, CaseIterable, Identifiable {
    case all
    case structured
    case unrated
    case starsOnly

    var id: String { rawValue }

    func label(systemName: String) -> String {
        switch self {
        case .all: return "All"
        case .structured: return systemName
        case .unrated: return "Unrated"
        case .starsOnly: return "Stars"
        }
    }
}

struct HistoryLibraryView: View {
    @Bindable var appState: AppState
    @State private var searchText = ""
    @State private var filter: HistoryFilter = .all
    @State private var selectedItem: MediaItem?

    private var activeModule: any RatingModulePlugin {
        appState.activeModule
    }

    private var availableFilters: [HistoryFilter] {
        if appState.activeStarsOnlyItems.isEmpty && !appState.activeItems.contains(where: \.isStarsOnly) {
            return [.all, .structured, .unrated]
        }
        return HistoryFilter.allCases
    }

    private var filteredItems: [MediaItem] {
        appState.activeItems.filter { item in
            let matchesFilter: Bool
            switch filter {
            case .all: matchesFilter = true
            case .structured: matchesFilter = item.hasStructuredRating
            case .unrated: matchesFilter = item.isUnrated
            case .starsOnly: matchesFilter = item.isStarsOnly
            }
            guard matchesFilter else { return false }

            let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !query.isEmpty else { return true }
            return item.displayTitle.lowercased().contains(query)
                || item.displaySubtitle.lowercased().contains(query)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if appState.enabledModules.count > 1 {
                        ModuleSwitcherBar(appState: appState)
                    }

                    Picker("Filter \(activeModule.itemNounPlural)", selection: $filter) {
                        ForEach(availableFilters) { option in
                            Text(option.label(systemName: activeModule.systemName)).tag(option)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.bottom, 4)

                    if filteredItems.isEmpty {
                        VStack(spacing: 10) {
                            Image(systemName: "magnifyingglass")
                                .font(.title2)
                                .foregroundStyle(ZineTheme.secondaryInk)
                            Text("No \(activeModule.itemNounPlural) match this filter")
                                .font(.headline)
                                .foregroundStyle(ZineTheme.ink)
                            Text("Try switching filters or clearing your search.")
                                .font(.subheadline)
                                .foregroundStyle(ZineTheme.secondaryInk)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 40)
                        .zineCard()
                    } else {
                        LazyVStack(spacing: 10) {
                            ForEach(filteredItems) { item in
                                Button {
                                    selectedItem = item
                                } label: {
                                    historyRow(item)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .background(ZineTheme.paper.ignoresSafeArea())
            .navigationTitle("History")
            .searchable(text: $searchText, prompt: "Search title or \(activeModule.creatorLabel.lowercased())")
            .refreshable {
                await appState.loadActiveModule()
            }
            .sheet(item: $selectedItem) { item in
                BookRatingDetailSheet(appState: appState, item: item)
            }
            .onChange(of: appState.activeModuleID) { _, _ in
                if !availableFilters.contains(filter) {
                    filter = .all
                }
            }
        }
    }

    private func historyRow(_ item: MediaItem) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                MediaCoverView(item: item, client: appState.liveClient, width: 48, height: 70, cornerRadius: 7)

                VStack(alignment: .leading, spacing: 3) {
                    Text(item.displayTitle)
                        .font(.body.weight(.bold))
                        .foregroundStyle(ZineTheme.ink)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    Text(item.displaySubtitle)
                        .font(.footnote)
                        .foregroundStyle(ZineTheme.secondaryInk)
                        .lineLimit(1)

                    if let finished = item.finishedLabel {
                        Text("Finished \(finished)")
                            .font(.caption)
                            .foregroundStyle(ZineTheme.secondaryInk)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                if let rating = item.rating {
                    VStack(alignment: .trailing, spacing: 4) {
                        Text(RatingEngine.formattedScore(rating.score))
                            .font(.title3.weight(.heavy))
                            .monospacedDigit()
                            .foregroundStyle(ZineTheme.cobalt)
                        if let stars = item.effectiveStars {
                            StarRatingView(stars: stars, size: .caption2)
                        }
                    }
                } else if let stars = item.effectiveStars {
                    VStack(alignment: .trailing, spacing: 4) {
                        StarRatingView(stars: stars, size: .caption2)
                        Text("Stars only")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(ZineTheme.coral)
                    }
                } else {
                    Text("Unrated")
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .foregroundStyle(ZineTheme.cobalt)
                        .background(ZineTheme.cobaltTint)
                        .clipShape(Capsule())
                }
            }

            if let rating = item.rating {
                MiniRatingStrip(
                    criteria: activeModule.criteria(for: rating.variantID),
                    scores: rating.scores
                )
            }
        }
        .padding(12)
        .zineCard()
    }
}

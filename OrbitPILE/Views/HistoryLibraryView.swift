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
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var searchText = ""
    @State private var filter: HistoryFilter = .all
    @State private var selectedSheetItem: MediaItem?
    @State private var selectedInlineItemID: String?

    private var isRegular: Bool {
        horizontalSizeClass == .regular
    }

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

    private var resolvedInlineItem: MediaItem? {
        if let id = selectedInlineItemID, let match = filteredItems.first(where: { $0.id == id }) {
            return match
        }
        return filteredItems.first
    }

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                if isRegular && geo.size.width >= 760 {
                    inlineSplitView(totalWidth: geo.size.width)
                } else {
                    singleColumnList
                }
            }
            .background(ZineTheme.paper.ignoresSafeArea())
            .navigationTitle("History")
            .searchable(text: $searchText, prompt: "Search title or \(activeModule.creatorLabel.lowercased())")
            .refreshable {
                await appState.loadActiveModule(force: true)
            }
            .sheet(item: $selectedSheetItem) { item in
                BookRatingDetailSheet(appState: appState, item: item)
            }
            .onChange(of: appState.activeModuleID) { _, _ in
                if !availableFilters.contains(filter) {
                    filter = .all
                }
                selectedInlineItemID = filteredItems.first?.id
            }
        }
    }

    private func inlineSplitView(totalWidth: CGFloat) -> some View {
        let listWidth = min(400, totalWidth * 0.44)

        return HStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    filterPicker

                    if filteredItems.isEmpty {
                        emptyState
                    } else {
                        LazyVStack(spacing: 10) {
                            ForEach(filteredItems) { item in
                                let isSelected = resolvedInlineItem?.id == item.id
                                Button {
                                    HapticEngine.stepTick(enabled: appState.hapticsEnabled)
                                    selectedInlineItemID = item.id
                                } label: {
                                    historyRow(item, isHighlighted: isSelected)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 10)
                .padding(.bottom, 28)
            }
            .frame(width: listWidth)

            Rectangle()
                .fill(ZineTheme.border)
                .frame(width: 1)

            Group {
                if let item = resolvedInlineItem {
                    MediaRatingDetailContent(appState: appState, item: item)
                        .id(item.id)
                } else {
                    VStack(spacing: 12) {
                        Image(systemName: activeModule.sfSymbol)
                            .font(.largeTitle)
                            .foregroundStyle(ZineTheme.secondaryInk.opacity(0.6))
                        Text("Select \(activeModule.itemNounSingular == "book" ? "a book" : "an item") to inspect")
                            .font(.headline)
                            .foregroundStyle(ZineTheme.secondaryInk)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(ZineTheme.paper)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var singleColumnList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if appState.enabledModules.count > 1 && !isRegular {
                    ModuleSwitcherBar(appState: appState)
                }

                filterPicker

                if filteredItems.isEmpty {
                    emptyState
                } else {
                    LazyVStack(spacing: 10) {
                        ForEach(filteredItems) { item in
                            Button {
                                selectedSheetItem = item
                            } label: {
                                historyRow(item, isHighlighted: false)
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
    }

    private var filterPicker: some View {
        Picker("Filter \(activeModule.itemNounPlural)", selection: $filter) {
            ForEach(availableFilters) { option in
                Text(option.label(systemName: activeModule.systemName)).tag(option)
            }
        }
        .pickerStyle(.segmented)
        .padding(.bottom, 4)
    }

    private var emptyState: some View {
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
    }

    private func historyRow(_ item: MediaItem, isHighlighted: Bool) -> some View {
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
                        Text("\(item.activityVerb) \(finished)")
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
        .background(isHighlighted ? ZineTheme.cobaltTint.opacity(0.45) : ZineTheme.card)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(isHighlighted ? ZineTheme.cobalt : ZineTheme.border, lineWidth: isHighlighted ? 2 : 1.5)
        )
    }
}

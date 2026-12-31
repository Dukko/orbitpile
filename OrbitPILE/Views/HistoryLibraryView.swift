import SwiftUI

enum HistoryFilter: String, CaseIterable, Identifiable {
    case all = "All"
    case cawpile = "CAWPILE"
    case unrated = "Unrated"
    case starsOnly = "Stars"

    var id: String { rawValue }
}

struct HistoryLibraryView: View {
    @Bindable var appState: AppState
    @State private var searchText = ""
    @State private var filter: HistoryFilter = .all
    @State private var selectedItem: ReadingHistoryItem?

    private var filteredItems: [ReadingHistoryItem] {
        appState.items.filter { item in
            let matchesFilter: Bool
            switch filter {
            case .all: matchesFilter = true
            case .cawpile: matchesFilter = item.hasCawpile
            case .unrated: matchesFilter = item.isUnrated
            case .starsOnly: matchesFilter = item.isStarsOnly
            }
            guard matchesFilter else { return false }

            let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !query.isEmpty else { return true }
            return item.displayTitle.lowercased().contains(query)
                || item.displayAuthor.lowercased().contains(query)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Picker("Filter books", selection: $filter) {
                        ForEach(HistoryFilter.allCases) { option in
                            Text(option.rawValue).tag(option)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.bottom, 4)

                    if filteredItems.isEmpty {
                        VStack(spacing: 10) {
                            Image(systemName: "magnifyingglass")
                                .font(.title2)
                                .foregroundStyle(ZineTheme.secondaryInk)
                            Text("No books match this filter")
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
            .searchable(text: $searchText, prompt: "Search title or author")
            .refreshable {
                await appState.loadBooks()
            }
            .sheet(item: $selectedItem) { item in
                BookRatingDetailSheet(appState: appState, item: item)
            }
        }
    }

    private func historyRow(_ item: ReadingHistoryItem) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                BookCoverView(item: item, client: appState.liveClient, width: 48, height: 70, cornerRadius: 7)

                VStack(alignment: .leading, spacing: 3) {
                    Text(item.displayTitle)
                        .font(.body.weight(.bold))
                        .foregroundStyle(ZineTheme.ink)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    Text(item.displayAuthor)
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

                if let cawpile = item.cawpile {
                    VStack(alignment: .trailing, spacing: 4) {
                        Text(CawpileEngine.formattedScore(cawpile.score))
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

            if let cawpile = item.cawpile {
                MiniCawpileStrip(scores: cawpile.scores.dictionary)
            }
        }
        .padding(12)
        .zineCard()
    }
}

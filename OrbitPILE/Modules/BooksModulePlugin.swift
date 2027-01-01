import Foundation

struct BooksModulePlugin: RatingModulePlugin {
    static let moduleID = "books"

    let id = BooksModulePlugin.moduleID
    let displayName = "Books"
    let shortName = "Books"
    let systemName = "CAWPILE"
    let sfSymbol = "books.vertical"
    let tagline = "Rate finished books with BookOrbit sync or Demo Library."
    let itemNounSingular = "book"
    let itemNounPlural = "books"
    let creatorLabel = "Author"
    let enabledByDefault = true
    let supportsManualAdd = false
    let plannedServiceNames = ["BookOrbit"]
    let defaultVariantID = CawpileVariant.fiction.rawValue

    let variants: [RatingVariantDefinition] = CawpileVariant.allCases.map { variant in
        RatingVariantDefinition(
            id: variant.rawValue,
            displayName: variant.displayName,
            shortName: variant.shortName,
            criteria: CawpileSlot.allCases.map { slot in
                let guide = CawpileGuide.guide(for: slot, variant: variant)
                var vibes: [String: RatingVibeCopy] = [:]
                for band in VibeBand.allCases {
                    let copy = guide.vibeCopy(for: band)
                    vibes[band.rawValue] = RatingVibeCopy(title: copy.title, subtitle: copy.subtitle)
                }
                return RatingCriterion(
                    id: slot.rawValue,
                    code: slot.letter,
                    name: guide.name,
                    sfSymbol: slot.sfSymbol(for: variant),
                    shortPrompt: guide.shortPrompt,
                    plainExplanation: guide.plainExplanation,
                    notToOverthink: guide.notToOverthink,
                    reflectionQuestions: guide.reflectionQuestions,
                    vibeLabels: vibes,
                    scoreAnchors: guide.scoreAnchors
                )
            }
        )
    }

    func sampleItems() -> [MediaItem] {
        DemoBookRepository.initialBooks().map(Self.mediaItem(from:))
    }

    func initialSeedDraft() -> ModuleDraft? {
        Self.moduleDraft(from: DemoBookRepository.initialSeedDraft())
    }

    // MARK: - Conversions

    static func itemID(forAttemptID attemptId: Int) -> String {
        "book-\(attemptId)"
    }

    static func mediaItem(from item: ReadingHistoryItem) -> MediaItem {
        var chips: [String] = []
        if let pages = item.pageCount, pages > 0 {
            chips.append("\(pages) pp")
        } else if item.format == "audiobook" {
            chips.append("Audio")
        }

        let moduleRating = item.cawpile.map { rating in
            ModuleRating(
                moduleID: moduleID,
                variantID: rating.variant.rawValue,
                scores: Dictionary(uniqueKeysWithValues: rating.scores.dictionary.map { ($0.key.rawValue, $0.value) }),
                score: rating.score,
                stars: item.effectiveStars ?? CawpileEngine.stars(for: rating.score)
            )
        }

        return MediaItem(
            id: itemID(forAttemptID: item.id),
            moduleID: moduleID,
            externalID: item.id,
            title: item.displayTitle,
            subtitle: item.displayAuthor,
            metadataChips: chips,
            completedOn: item.endedOn,
            mediaKindSymbol: item.format == "audiobook" ? "headphones" : "book.closed.fill",
            existingStars: item.effectiveStars,
            rating: moduleRating,
            demoCoverStyle: item.demoCoverStyle,
            bookOrbitItem: item
        )
    }

    static func moduleDraft(from draft: CawpileDraft) -> ModuleDraft {
        ModuleDraft(
            moduleID: moduleID,
            itemID: itemID(forAttemptID: draft.attemptId),
            itemTitle: draft.bookTitle,
            variantID: draft.variant.rawValue,
            scores: Dictionary(uniqueKeysWithValues: draft.scores.map { ($0.key.rawValue, $0.value) }),
            currentCriterionID: draft.currentSlot.rawValue,
            updatedAt: draft.updatedAt
        )
    }

    static func cawpileRequest(variantID: String, scores: [String: Int]) -> SaveCawpileRequest? {
        guard let variant = CawpileVariant(rawValue: variantID) else { return nil }
        var slotScores: [CawpileSlot: Int] = [:]
        for slot in CawpileSlot.allCases {
            guard let value = scores[slot.rawValue] else { return nil }
            slotScores[slot] = value
        }
        guard let complete = CawpileScores(dictionary: slotScores) else { return nil }
        return SaveCawpileRequest(variant: variant, scores: complete)
    }
}

struct BookOrbitServiceConnector: RatingServiceConnector {
    let id = "bookorbit"
    let displayName = "BookOrbit"
    let supportsLiveSync = true
    let plannedIntegrations = ["BookOrbit"]

    private let client: BookOrbitClient

    init(client: BookOrbitClient) {
        self.client = client
    }

    func fetchItems() async throws -> [MediaItem] {
        let page = try await client.fetchReadingHistory(offset: 0, limit: 150)
        return page.items.map(BooksModulePlugin.mediaItem(from:))
    }

    func submitRating(for item: MediaItem, rating: ModuleRating) async throws -> MediaItem {
        guard
            var bookItem = item.bookOrbitItem,
            let request = BooksModulePlugin.cawpileRequest(variantID: rating.variantID, scores: rating.scores)
        else {
            throw BookOrbitError.invalidURL
        }

        let response = try await client.saveCawpile(
            attemptId: bookItem.id,
            bookId: bookItem.bookId,
            request: request
        )
        let fallbackScore = CawpileEngine.score(for: request.scores)
        let fallbackStars = CawpileEngine.stars(for: fallbackScore)
        bookItem.cawpile = response.cawpile ?? CawpileRating(
            variant: request.variant,
            scores: request.scores,
            score: fallbackScore
        )
        bookItem.rating = response.rating ?? fallbackStars.rounded()
        bookItem.ratingExact = response.ratingExact ?? (fallbackStars.rounded() == fallbackStars ? nil : fallbackStars)
        return BooksModulePlugin.mediaItem(from: bookItem)
    }

    func removeRating(for item: MediaItem) async throws -> MediaItem {
        guard var bookItem = item.bookOrbitItem else {
            return item
        }
        try await client.deleteCawpile(attemptId: bookItem.id)
        bookItem.cawpile = nil
        return BooksModulePlugin.mediaItem(from: bookItem)
    }
}

import Foundation

struct RatingVibeCopy: Codable, Hashable, Sendable {
    let title: String
    let subtitle: String
}

struct RatingCriterion: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let code: String
    let name: String
    let sfSymbol: String
    let shortPrompt: String
    let plainExplanation: String
    let notToOverthink: String
    let reflectionQuestions: [String]
    let vibeLabels: [String: RatingVibeCopy]
    let scoreAnchors: [Int: String]

    func anchor(for score: Int) -> String {
        let clamped = min(max(score, RatingEngine.minScore), RatingEngine.maxScore)
        return scoreAnchors[clamped] ?? ""
    }

    func vibeCopy(for band: VibeBand) -> RatingVibeCopy {
        vibeLabels[band.rawValue] ?? RatingVibeCopy(title: band.rangeLabel, subtitle: "")
    }
}

struct RatingVariantDefinition: Identifiable, Hashable, Sendable {
    let id: String
    let displayName: String
    let shortName: String
    let criteria: [RatingCriterion]
}

struct ModuleRating: Codable, Equatable, Sendable {
    var moduleID: String
    var variantID: String
    var scores: [String: Int]
    var score: Double
    var stars: Double
    var ratedAt: Date

    init(
        moduleID: String,
        variantID: String,
        scores: [String: Int],
        score: Double,
        stars: Double,
        ratedAt: Date = Date()
    ) {
        self.moduleID = moduleID
        self.variantID = variantID
        self.scores = scores
        self.score = score
        self.stars = stars
        self.ratedAt = ratedAt
    }
}

struct MediaItem: Identifiable, Codable, Equatable, Sendable {
    let id: String
    let moduleID: String
    let externalID: Int?
    var title: String
    var subtitle: String
    var metadataChips: [String]
    var completedOn: String?
    var mediaKindSymbol: String
    var existingStars: Double?
    var rating: ModuleRating?
    var demoCoverStyle: DemoCoverStyle?
    var bookOrbitItem: ReadingHistoryItem?
    var refractID: String?
    var coverImageURL: String?

    init(
        id: String,
        moduleID: String,
        externalID: Int? = nil,
        title: String,
        subtitle: String,
        metadataChips: [String] = [],
        completedOn: String? = nil,
        mediaKindSymbol: String = "seal.fill",
        existingStars: Double? = nil,
        rating: ModuleRating? = nil,
        demoCoverStyle: DemoCoverStyle? = nil,
        bookOrbitItem: ReadingHistoryItem? = nil,
        refractID: String? = nil,
        coverImageURL: String? = nil
    ) {
        self.id = id
        self.moduleID = moduleID
        self.externalID = externalID
        self.title = title
        self.subtitle = subtitle
        self.metadataChips = metadataChips
        self.completedOn = completedOn
        self.mediaKindSymbol = mediaKindSymbol
        self.existingStars = existingStars
        self.rating = rating
        self.demoCoverStyle = demoCoverStyle
        self.bookOrbitItem = bookOrbitItem
        self.refractID = refractID
        self.coverImageURL = coverImageURL
    }

    var displayTitle: String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Untitled" : trimmed
    }

    var displaySubtitle: String {
        let trimmed = subtitle.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Unknown" : trimmed
    }

    var effectiveStars: Double? {
        if let bookOrbitItem {
            return bookOrbitItem.effectiveStars
        }
        return existingStars ?? rating?.stars
    }

    var hasStructuredRating: Bool {
        rating != nil
    }

    var isUnrated: Bool {
        rating == nil && effectiveStars == nil
    }

    var isStarsOnly: Bool {
        rating == nil && effectiveStars != nil
    }

    var activityVerb: String {
        switch moduleID {
        case VideoGamesModulePlugin.moduleID: return "Played"
        case MoviesModulePlugin.moduleID: return "Watched"
        default: return "Finished"
        }
    }

    var finishedLabel: String? {
        MediaDateFormat.shortLabel(from: completedOn)
    }

    var starsChangedByHand: Bool {
        guard let rating, let effectiveStars else { return false }
        return effectiveStars != RatingEngine.stars(for: rating.score)
    }
}

enum MediaDateFormat {
    static func shortLabel(from raw: String?) -> String? {
        guard let raw, !raw.isEmpty else { return nil }
        let parts = raw.prefix(10).split(separator: "-")
        guard parts.count == 3,
              let year = Int(parts[0]),
              let month = Int(parts[1]),
              let day = Int(parts[2]),
              let date = Calendar.current.date(from: DateComponents(year: year, month: month, day: day))
        else {
            return raw
        }
        if Calendar.current.isDate(date, equalTo: Date(), toGranularity: .year) {
            return date.formatted(.dateTime.month(.abbreviated).day())
        }
        return date.formatted(.dateTime.month(.abbreviated).day().year())
    }

    static func isoDay(from date: Date = Date()) -> String {
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 1, parts.day ?? 1)
    }
}

struct ModuleDraft: Codable, Equatable, Identifiable, Sendable {
    var id: String { Self.key(moduleID: moduleID, itemID: itemID) }
    let moduleID: String
    let itemID: String
    let itemTitle: String
    var variantID: String
    var scores: [String: Int]
    var currentCriterionID: String
    var updatedAt: Date

    static func key(moduleID: String, itemID: String) -> String {
        "\(moduleID)::\(itemID)"
    }

    func scoredCount(for criteria: [RatingCriterion]) -> Int {
        criteria.filter { scores[$0.id] != nil }.count
    }

    func isComplete(for criteria: [RatingCriterion]) -> Bool {
        !criteria.isEmpty && criteria.allSatisfy {
            if let value = scores[$0.id] {
                return (RatingEngine.minScore...RatingEngine.maxScore).contains(value)
            }
            return false
        }
    }
}

enum RatingEngine {
    static let minScore = 1
    static let maxScore = 10

    /// Mean of whole scores across the active criteria rounded to one decimal place.
    static func score(for scores: [String: Int], criteria: [RatingCriterion]) -> Double {
        guard !criteria.isEmpty else { return 0 }
        let clampedSum = criteria.reduce(0) { partial, criterion in
            let value = scores[criterion.id] ?? minScore
            return partial + min(max(value, minScore), maxScore)
        }
        let tenths = ((Double(clampedSum) * 10.0) / Double(criteria.count)).rounded()
        return Double(Int(tenths)) / 10.0
    }

    /// Exact BookOrbit-compatible rounding: whole number rounded, then halved into 0.5 to 5.0 stars.
    static func stars(for score: Double) -> Double {
        CawpileEngine.stars(for: score)
    }

    static func formattedScore(_ score: Double) -> String {
        CawpileEngine.formattedScore(score)
    }

    static func formattedStars(_ stars: Double) -> String {
        CawpileEngine.formattedStars(stars)
    }

    /// Refract stores ratings as integer 1...10 representing half stars (7 = 3.5 stars).
    static func refractValue(forStars stars: Double) -> Int {
        min(max(Int((stars * 2.0).rounded()), 1), 10)
    }

    static func stars(fromRefractValue value: Int) -> Double {
        Double(min(max(value, 1), 10)) / 2.0
    }
}

protocol RatingServiceConnector: Sendable {
    var id: String { get }
    var displayName: String { get }
    var supportsLiveSync: Bool { get }
    var plannedIntegrations: [String] { get }

    func fetchItems() async throws -> [MediaItem]
    func submitRating(for item: MediaItem, rating: ModuleRating) async throws -> MediaItem
    func removeRating(for item: MediaItem) async throws -> MediaItem
}

protocol RatingModulePlugin: Sendable {
    var id: String { get }
    var displayName: String { get }
    var shortName: String { get }
    var systemName: String { get }
    var sfSymbol: String { get }
    var tagline: String { get }
    var itemNounSingular: String { get }
    var itemNounPlural: String { get }
    var creatorLabel: String { get }
    var enabledByDefault: Bool { get }
    var supportsManualAdd: Bool { get }
    var plannedServiceNames: [String] { get }
    var variants: [RatingVariantDefinition] { get }
    var defaultVariantID: String { get }

    func sampleItems() -> [MediaItem]
    func initialSeedDraft() -> ModuleDraft?
}

extension RatingModulePlugin {
    var defaultVariant: RatingVariantDefinition {
        variant(for: defaultVariantID)
    }

    func variant(for id: String) -> RatingVariantDefinition {
        variants.first(where: { $0.id == id }) ?? variants[0]
    }

    func criteria(for variantID: String) -> [RatingCriterion] {
        variant(for: variantID).criteria
    }

    func criterion(id: String, variantID: String) -> RatingCriterion? {
        criteria(for: variantID).first(where: { $0.id == id })
    }

    func nextCriterion(after id: String, variantID: String) -> RatingCriterion? {
        let list = criteria(for: variantID)
        guard let index = list.firstIndex(where: { $0.id == id }), index + 1 < list.count else {
            return nil
        }
        return list[index + 1]
    }

    func previousCriterion(before id: String, variantID: String) -> RatingCriterion? {
        let list = criteria(for: variantID)
        guard let index = list.firstIndex(where: { $0.id == id }), index > 0 else {
            return nil
        }
        return list[index - 1]
    }
}

enum ModuleRegistry {
    static let builtIn: [any RatingModulePlugin] = [
        BooksModulePlugin(),
        MoviesModulePlugin(),
        VideoGamesModulePlugin(),
    ]

    static var defaultEnabledIDs: [String] {
        let defaults = builtIn.filter(\.enabledByDefault).map(\.id)
        if !defaults.isEmpty {
            return defaults
        }
        return builtIn.first.map { [$0.id] } ?? []
    }

    static func module(id: String, in modules: [any RatingModulePlugin] = builtIn) -> (any RatingModulePlugin)? {
        modules.first(where: { $0.id == id })
    }
}

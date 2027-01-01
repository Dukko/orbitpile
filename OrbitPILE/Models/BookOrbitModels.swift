import Foundation

struct AppInfoResponse: Codable, Sendable {
    let version: String?
    let features: [String]?

    var supportsCawpileRatings: Bool {
        features?.contains("cawpile-ratings") == true
    }
}

struct ReadingHistoryPage: Codable, Sendable {
    let items: [ReadingHistoryItem]
    let offset: Int
    let limit: Int
    let total: Int
}

struct DemoCoverStyle: Codable, Equatable, Sendable {
    let spineHex: String
    let baseHex: String
    let accentHex: String
    let inkHex: String
    let badgeText: String
}

struct ReadingHistoryItem: Codable, Identifiable, Equatable, Sendable {
    let id: Int
    let bookId: Int?
    let title: String?
    let authors: [String]
    let seriesName: String?
    let seriesIndex: String?
    let format: String?
    let pageCount: Int?
    let coverVersion: String?
    let startedOn: String?
    let endedOn: String?
    let outcome: String
    let readNumber: Int?
    let completedReads: Int?
    let seconds: Int?
    var rating: Double?
    var ratingExact: Double?
    var cawpile: CawpileRating?

    /// Present only in Demo Mode for authored typographic cover cards.
    var demoCoverStyle: DemoCoverStyle? = nil

    enum CodingKeys: String, CodingKey {
        case id, bookId, title, authors, seriesName, seriesIndex, format, pageCount
        case coverVersion, startedOn, endedOn, outcome, readNumber, completedReads
        case seconds, rating, ratingExact, cawpile
    }

    init(
        id: Int,
        bookId: Int?,
        title: String?,
        authors: [String],
        seriesName: String? = nil,
        seriesIndex: String? = nil,
        format: String? = nil,
        pageCount: Int? = nil,
        coverVersion: String? = nil,
        startedOn: String? = nil,
        endedOn: String? = nil,
        outcome: String = "completed",
        readNumber: Int? = 1,
        completedReads: Int? = 1,
        seconds: Int? = nil,
        rating: Double? = nil,
        ratingExact: Double? = nil,
        cawpile: CawpileRating? = nil,
        demoCoverStyle: DemoCoverStyle? = nil
    ) {
        self.id = id
        self.bookId = bookId
        self.title = title
        self.authors = authors
        self.seriesName = seriesName
        self.seriesIndex = seriesIndex
        self.format = format
        self.pageCount = pageCount
        self.coverVersion = coverVersion
        self.startedOn = startedOn
        self.endedOn = endedOn
        self.outcome = outcome
        self.readNumber = readNumber
        self.completedReads = completedReads
        self.seconds = seconds
        self.rating = rating
        self.ratingExact = ratingExact
        self.cawpile = cawpile
        self.demoCoverStyle = demoCoverStyle
    }

    var displayTitle: String {
        let trimmed = title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? "Untitled Book" : trimmed
    }

    var displayAuthor: String {
        authors.isEmpty ? "Unknown Author" : authors.joined(separator: ", ")
    }

    var effectiveStars: Double? {
        ratingExact ?? rating
    }

    var hasCawpile: Bool {
        cawpile != nil
    }

    var isUnrated: Bool {
        cawpile == nil && effectiveStars == nil
    }

    var isStarsOnly: Bool {
        cawpile == nil && effectiveStars != nil
    }

    var finishedLabel: String? {
        guard let endedOn, !endedOn.isEmpty else { return nil }
        let input = DateFormatter()
        input.locale = Locale(identifier: "en_US_POSIX")
        input.dateFormat = "yyyy-MM-dd"
        guard let date = input.date(from: String(endedOn.prefix(10))) else {
            return endedOn
        }
        let output = DateFormatter()
        output.dateFormat = Calendar.current.isDate(date, equalTo: Date(), toGranularity: .year) ? "MMM d" : "MMM d, yyyy"
        return output.string(from: date)
    }

    var starsChangedByHand: Bool {
        guard let cawpile else { return false }
        return effectiveStars != CawpileEngine.stars(for: cawpile.score)
    }
}

struct ReadingHistoryRatingResponse: Codable, Sendable {
    let rating: Double?
    let ratingExact: Double?
    let bookRatingChanged: Bool
    let cawpile: CawpileRating?
}

struct AuthLoginRequest: Codable, Sendable {
    let username: String
    let password: String
}

struct AuthLoginResponse: Codable, Sendable {
    let accessToken: String
    let refreshToken: String?
}

struct CawpileDraft: Codable, Equatable, Identifiable, Sendable {
    var id: String { "attempt-\(attemptId)" }
    let attemptId: Int
    let bookId: Int?
    let bookTitle: String
    var variant: CawpileVariant
    var scores: [CawpileSlot: Int]
    var currentSlot: CawpileSlot
    var updatedAt: Date

    var scoredCount: Int {
        CawpileSlot.allCases.filter { scores[$0] != nil }.count
    }

    var completeScores: CawpileScores? {
        CawpileScores(dictionary: scores)
    }
}

struct ServerConnectionInfo: Codable, Equatable, Sendable {
    enum AuthKind: String, Codable, Sendable {
        case apiKey
        case bearer
    }

    let baseURLString: String
    let authKind: AuthKind
    let username: String?
    let serverVersion: String?
    let supportsCawpile: Bool
}

import Foundation

struct RefractConnectionInfo: Codable, Equatable, Sendable {
    let baseURLString: String
    let username: String?
    let displayName: String?
    let scopes: [String]

    var canReadLibrary: Bool {
        scopes.contains("library:read")
    }

    var canReadRatings: Bool {
        scopes.contains("ratings:read")
    }

    var canWriteRatings: Bool {
        scopes.contains("ratings:write")
    }

    var accountLabel: String {
        if let username, !username.isEmpty {
            return "@\(username)"
        }
        if let displayName, !displayName.isEmpty {
            return displayName
        }
        return "Refract Account"
    }
}

enum RefractError: LocalizedError, Equatable, Sendable {
    case invalidURL
    case emptyKey
    case unauthorized
    case missingScope(String)
    case rateLimited
    case server(String)
    case network(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "That doesn't look like a valid Refract API URL."
        case .emptyKey:
            return "Enter a personal Refract key starting with rfk_."
        case .unauthorized:
            return "Refract rejected that key. Double-check your rfk_ personal key and try again."
        case .missingScope(let scope):
            return "This Refract key is missing the \(scope) scope. Enable it in Refract under Integrations -> Access and connected apps."
        case .rateLimited:
            return "Refract rate-limited this request. Wait a moment and try again."
        case .server(let message):
            return message
        case .network(let message):
            return "Couldn't reach Refract: \(message)"
        }
    }
}

// MARK: - OpenAPI Models (snake_case)

struct RefractMember: Codable, Equatable, Sendable {
    struct Credential: Codable, Equatable, Sendable {
        let scopes: [String]
    }

    let id: String
    let username: String?
    let displayName: String?
    let avatarUrl: String?
    let credential: Credential?

    enum CodingKeys: String, CodingKey {
        case id, username, credential
        case displayName = "display_name"
        case avatarUrl = "avatar_url"
    }
}

struct RefractCalendarFact: Codable, Equatable, Sendable {
    let local: String
    let tz: String?
}

struct RefractWorkIDs: Codable, Equatable, Sendable {
    let refract: String
    let tmdb: Int?
    let imdb: String?
    let tvdb: Int?
}

struct RefractGameIDs: Codable, Equatable, Sendable {
    let refract: String
    let rmdb: String?
}

struct RefractWork: Codable, Equatable, Sendable {
    let type: String
    let isAnime: Bool?
    let ids: RefractWorkIDs
    let title: String?
    let originalTitle: String?
    let year: Int?

    enum CodingKeys: String, CodingKey {
        case type, ids, title, year
        case isAnime = "is_anime"
        case originalTitle = "original_title"
    }
}

struct RefractGame: Codable, Equatable, Sendable {
    let type: String
    let ids: RefractGameIDs
    let title: String?
    let originalTitle: String?
    let year: Int?

    enum CodingKeys: String, CodingKey {
        case type, ids, title, year
        case originalTitle = "original_title"
    }
}

struct RefractLibraryItem: Codable, Equatable, Sendable {
    let type: String
    let isAnime: Bool?
    let ids: RefractWorkIDs
    let title: String?
    let originalTitle: String?
    let year: Int?
    let status: String
    let addedAt: String?
    let updatedAt: String?

    enum CodingKeys: String, CodingKey {
        case type, ids, title, year, status
        case isAnime = "is_anime"
        case originalTitle = "original_title"
        case addedAt = "added_at"
        case updatedAt = "updated_at"
    }
}

struct RefractLibraryPage: Codable, Sendable {
    let data: [RefractLibraryItem]
    let nextCursor: String?
    let hasMore: Bool

    enum CodingKeys: String, CodingKey {
        case data
        case nextCursor = "next_cursor"
        case hasMore = "has_more"
    }
}

struct RefractMoviePlay: Codable, Sendable {
    let id: String
    let movie: RefractWork
    let kind: String
    let watchedAt: RefractCalendarFact?

    enum CodingKeys: String, CodingKey {
        case id, movie, kind
        case watchedAt = "watched_at"
    }
}

struct RefractMoviePlayPage: Codable, Sendable {
    let data: [RefractMoviePlay]
    let nextCursor: String?
    let hasMore: Bool

    enum CodingKeys: String, CodingKey {
        case data
        case nextCursor = "next_cursor"
        case hasMore = "has_more"
    }
}

struct RefractRatingItem: Codable, Sendable {
    let target: String
    let value: Int
    let work: RefractWork?
    let completedOn: RefractCalendarFact?

    enum CodingKeys: String, CodingKey {
        case target, value, work
        case completedOn = "completed_on"
    }
}

struct RefractRatingPage: Codable, Sendable {
    let data: [RefractRatingItem]
    let nextCursor: String?
    let hasMore: Bool

    enum CodingKeys: String, CodingKey {
        case data
        case nextCursor = "next_cursor"
        case hasMore = "has_more"
    }
}

struct RefractGamePlatform: Codable, Equatable, Sendable {
    let name: String?
    let abbreviation: String?
}

struct RefractGamePlay: Codable, Equatable, Sendable {
    let playtimeMinutes: Int?
    let progressPercent: Int?
    let platforms: [RefractGamePlatform]?
    let finishedOn: RefractCalendarFact?
    let updatedAt: String?

    enum CodingKeys: String, CodingKey {
        case platforms
        case playtimeMinutes = "playtime_minutes"
        case progressPercent = "progress_percent"
        case finishedOn = "finished_on"
        case updatedAt = "updated_at"
    }
}

struct RefractGameLibraryItem: Codable, Equatable, Sendable {
    let type: String
    let ids: RefractGameIDs
    let title: String?
    let originalTitle: String?
    let year: Int?
    let status: String
    let rating: Int?
    let lastPlayedAt: String?
    let updatedAt: String?
    let play: RefractGamePlay?

    enum CodingKeys: String, CodingKey {
        case type, ids, title, year, status, rating, play
        case originalTitle = "original_title"
        case lastPlayedAt = "last_played_at"
        case updatedAt = "updated_at"
    }
}

struct RefractGameLibraryPage: Codable, Sendable {
    let data: [RefractGameLibraryItem]
    let nextCursor: String?
    let hasMore: Bool

    enum CodingKeys: String, CodingKey {
        case data
        case nextCursor = "next_cursor"
        case hasMore = "has_more"
    }
}

struct RefractGameRatingItem: Codable, Sendable {
    let game: RefractGame
    let value: Int
    let completedOn: RefractCalendarFact?

    enum CodingKeys: String, CodingKey {
        case game, value
        case completedOn = "completed_on"
    }
}

struct RefractGameRatingPage: Codable, Sendable {
    let data: [RefractGameRatingItem]
    let nextCursor: String?
    let hasMore: Bool

    enum CodingKeys: String, CodingKey {
        case data
        case nextCursor = "next_cursor"
        case hasMore = "has_more"
    }
}

private struct RefractProblem: Codable {
    let title: String?
    let status: Int?
    let code: String?
    let detail: String?
}

private struct RefractRatePayload: Encodable {
    let value: Int
}

// MARK: - Client

final class RefractClient: Sendable {
    static let defaultBaseURL = URL(string: "https://getrefract.app")!

    let baseURL: URL
    private let apiKey: String
    private let session: URLSession

    init(
        baseURL: URL = RefractClient.defaultBaseURL,
        apiKey: String,
        session: URLSession = .shared
    ) {
        self.baseURL = baseURL
        self.apiKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        self.session = session
    }

    static func normalizeBaseURL(_ raw: String) throws -> URL {
        var trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return defaultBaseURL }
        if !trimmed.contains("://") {
            trimmed = "https://\(trimmed)"
        }
        while trimmed.hasSuffix("/") {
            trimmed.removeLast()
        }
        if trimmed.lowercased().hasSuffix("/v1") {
            trimmed = String(trimmed.dropLast(3))
        }
        while trimmed.hasSuffix("/") {
            trimmed.removeLast()
        }
        guard
            let components = URLComponents(string: trimmed),
            let scheme = components.scheme?.lowercased(),
            scheme == "http" || scheme == "https",
            let host = components.host,
            !host.isEmpty,
            let url = components.url
        else {
            throw RefractError.invalidURL
        }
        return url
    }

    func testConnection() async throws -> RefractMember {
        guard !apiKey.isEmpty else { throw RefractError.emptyKey }
        let request = makeRequest(path: "/v1/me", method: "GET")
        let (data, _) = try await perform(request)
        return try JSONDecoder().decode(RefractMember.self, from: data)
    }

    func checkChangesHead(etag: String?) async throws -> (changed: Bool, etag: String?) {
        var request = makeRequest(path: "/v1/changes/head", method: "GET")
        if let etag, !etag.isEmpty {
            request.setValue(etag, forHTTPHeaderField: "If-None-Match")
        }
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch is CancellationError {
            throw CancellationError()
        } catch let urlError as URLError where urlError.code == .cancelled {
            throw CancellationError()
        } catch {
            throw RefractError.network(error.localizedDescription)
        }
        guard let http = response as? HTTPURLResponse else {
            throw RefractError.network("Invalid response from Refract.")
        }
        if http.statusCode == 304 {
            return (false, http.value(forHTTPHeaderField: "ETag") ?? etag)
        }
        if (200...299).contains(http.statusCode) {
            return (true, http.value(forHTTPHeaderField: "ETag"))
        }
        let problem = try? JSONDecoder().decode(RefractProblem.self, from: data)
        if http.statusCode == 401 { throw RefractError.unauthorized }
        if http.statusCode == 403 { throw RefractError.missingScope(problem?.detail ?? problem?.title ?? "required") }
        if http.statusCode == 429 { throw RefractError.rateLimited }
        throw RefractError.server(problem?.detail ?? problem?.title ?? "Refract returned HTTP \(http.statusCode).")
    }

    private func fetchAllMovieLibraryItems() async throws -> [RefractLibraryItem] {
        var allMovies: [RefractLibraryItem] = []
        var cursor: String?
        for _ in 0..<15 {
            var query = [
                URLQueryItem(name: "type", value: "movie"),
                URLQueryItem(name: "status", value: "completed"),
                URLQueryItem(name: "limit", value: "200"),
            ]
            if let cursor, !cursor.isEmpty {
                query.append(URLQueryItem(name: "cursor", value: cursor))
            }
            let page: RefractLibraryPage = try await getJSON(path: "/v1/library", query: query)
            allMovies.append(contentsOf: page.data)
            if page.hasMore, let next = page.nextCursor, !next.isEmpty {
                cursor = next
            } else {
                break
            }
        }
        return allMovies
    }

    private func fetchMovieWatchedDates() async -> [String: String] {
        var watchedDates: [String: String] = [:]
        var historyCursor: String?
        for _ in 0..<10 {
            var query = [URLQueryItem(name: "limit", value: "200")]
            if let historyCursor, !historyCursor.isEmpty {
                query.append(URLQueryItem(name: "cursor", value: historyCursor))
            }
            guard let page: RefractMoviePlayPage = try? await getJSON(path: "/v1/history/movies", query: query) else {
                break
            }
            for play in page.data {
                guard let local = play.watchedAt?.local, !local.isEmpty else { continue }
                let id = play.movie.ids.refract
                if let existing = watchedDates[id] {
                    if local > existing { watchedDates[id] = local }
                } else {
                    watchedDates[id] = local
                }
            }
            if page.hasMore, let next = page.nextCursor, !next.isEmpty {
                historyCursor = next
            } else {
                break
            }
        }
        return watchedDates
    }

    private func fetchMovieRatings() async -> [String: Int] {
        var remoteRatings: [String: Int] = [:]
        var ratingCursor: String?
        for _ in 0..<10 {
            var query = [
                URLQueryItem(name: "target", value: "movie"),
                URLQueryItem(name: "limit", value: "200"),
            ]
            if let ratingCursor, !ratingCursor.isEmpty {
                query.append(URLQueryItem(name: "cursor", value: ratingCursor))
            }
            guard let page: RefractRatingPage = try? await getJSON(path: "/v1/ratings", query: query) else {
                break
            }
            for item in page.data {
                if let workID = item.work?.ids.refract {
                    remoteRatings[workID] = item.value
                }
            }
            if page.hasMore, let next = page.nextCursor, !next.isEmpty {
                ratingCursor = next
            } else {
                break
            }
        }
        return remoteRatings
    }

    func fetchCompletedMovies(savedBreakdowns: [String: ModuleRating] = [:]) async throws -> [MediaItem] {
        async let libraryTask = fetchAllMovieLibraryItems()
        async let datesTask = fetchMovieWatchedDates()
        async let ratingsTask = fetchMovieRatings()
        let (allMovies, watchedDates, remoteRatings) = (try await libraryTask, await datesTask, await ratingsTask)

        let sortedMovies = allMovies.sorted { lhs, rhs in
            let lhsKey = watchedDates[lhs.ids.refract] ?? lhs.updatedAt ?? ""
            let rhsKey = watchedDates[rhs.ids.refract] ?? rhs.updatedAt ?? ""
            if lhsKey != rhsKey {
                return lhsKey > rhsKey
            }
            let lhsTitle = lhs.title ?? lhs.originalTitle ?? ""
            let rhsTitle = rhs.title ?? rhs.originalTitle ?? ""
            return lhsTitle.localizedCaseInsensitiveCompare(rhsTitle) == .orderedAscending
        }

        return sortedMovies.map { entry in
            let refractID = entry.ids.refract
            let remoteValue = remoteRatings[refractID]
            let remoteStars = remoteValue.map { RatingEngine.stars(fromRefractValue: $0) }
            let breakdownKey = LocalBreakdownStore.key(moduleID: MoviesModulePlugin.moduleID, refractID: refractID)
            let localBreakdown = remoteStars != nil ? savedBreakdowns[breakdownKey] : nil

            var chips: [String] = []
            if let year = entry.year { chips.append(String(year)) }
            if entry.isAnime == true { chips.append("Anime") }

            let title = entry.title ?? entry.originalTitle ?? "Untitled Movie"
            let subtitle = entry.year.map { String($0) } ?? "Refract Movie"
            let rawDate = watchedDates[refractID] ?? entry.updatedAt
            let completedOn = rawDate.map { String($0.prefix(10)) }
            let palette = Self.coverPalette(for: title)
            let coverURL: String? = {
                guard let imdb = entry.ids.imdb, !imdb.isEmpty else { return nil }
                return "https://images.metahub.space/poster/medium/\(imdb)/img"
            }()

            return MediaItem(
                id: "refract-movie-\(refractID)",
                moduleID: MoviesModulePlugin.moduleID,
                title: title,
                subtitle: subtitle,
                metadataChips: chips,
                completedOn: completedOn,
                mediaKindSymbol: "film.fill",
                existingStars: remoteStars,
                rating: localBreakdown,
                demoCoverStyle: DemoCoverStyle(
                    spineHex: palette.spine,
                    baseHex: palette.base,
                    accentHex: palette.accent,
                    inkHex: palette.ink,
                    badgeText: entry.isAnime == true ? "Anime" : "Movie"
                ),
                refractID: refractID,
                coverImageURL: coverURL
            )
        }
    }

    private func fetchAllGameLibraryItems() async throws -> [RefractGameLibraryItem] {
        var allGames: [RefractGameLibraryItem] = []
        var cursor: String?
        for _ in 0..<20 {
            var query = [URLQueryItem(name: "limit", value: "200")]
            if let cursor, !cursor.isEmpty {
                query.append(URLQueryItem(name: "cursor", value: cursor))
            }
            let page: RefractGameLibraryPage = try await getJSON(path: "/v1/games/library", query: query)
            allGames.append(contentsOf: page.data)
            if page.hasMore, let next = page.nextCursor, !next.isEmpty {
                cursor = next
            } else {
                break
            }
        }
        return allGames
    }

    private func fetchGameRatings() async -> [String: Int] {
        var remoteRatings: [String: Int] = [:]
        var ratingCursor: String?
        for _ in 0..<10 {
            var query = [URLQueryItem(name: "limit", value: "200")]
            if let ratingCursor, !ratingCursor.isEmpty {
                query.append(URLQueryItem(name: "cursor", value: ratingCursor))
            }
            guard let page: RefractGameRatingPage = try? await getJSON(path: "/v1/ratings/games", query: query) else {
                break
            }
            for item in page.data {
                remoteRatings[item.game.ids.refract] = item.value
            }
            if page.hasMore, let next = page.nextCursor, !next.isEmpty {
                ratingCursor = next
            } else {
                break
            }
        }
        return remoteRatings
    }

    func fetchRecentlyPlayedGames(savedBreakdowns: [String: ModuleRating] = [:]) async throws -> [MediaItem] {
        async let gamesTask = fetchAllGameLibraryItems()
        async let ratingsTask = fetchGameRatings()
        let (allGames, remoteRatings) = (try await gamesTask, await ratingsTask)

        let playedStatuses: Set<String> = ["in_progress", "completed", "on_hold", "dropped"]
        let filtered = allGames.filter { entry in
            if entry.lastPlayedAt != nil { return true }
            if (entry.play?.playtimeMinutes ?? 0) > 0 { return true }
            if playedStatuses.contains(entry.status) { return true }
            if entry.rating != nil || remoteRatings[entry.ids.refract] != nil { return true }
            return false
        }

        let sorted = filtered.sorted { lhs, rhs in
            let lhsKey = Self.gameRecencyKey(for: lhs)
            let rhsKey = Self.gameRecencyKey(for: rhs)
            if lhsKey != rhsKey {
                return lhsKey > rhsKey
            }
            let lhsMin = lhs.play?.playtimeMinutes ?? 0
            let rhsMin = rhs.play?.playtimeMinutes ?? 0
            if lhsMin != rhsMin {
                return lhsMin > rhsMin
            }
            let lhsTitle = lhs.title ?? lhs.originalTitle ?? ""
            let rhsTitle = rhs.title ?? rhs.originalTitle ?? ""
            return lhsTitle.localizedCaseInsensitiveCompare(rhsTitle) == .orderedAscending
        }

        return sorted.map { entry in
            let refractID = entry.ids.refract
            let remoteValue = entry.rating ?? remoteRatings[refractID]
            let remoteStars = remoteValue.map { RatingEngine.stars(fromRefractValue: $0) }
            let breakdownKey = LocalBreakdownStore.key(moduleID: VideoGamesModulePlugin.moduleID, refractID: refractID)
            let localBreakdown = remoteStars != nil ? savedBreakdowns[breakdownKey] : nil

            var chips: [String] = []
            if let minutes = entry.play?.playtimeMinutes, minutes >= 60 {
                chips.append("\(minutes / 60) hr")
            } else if let minutes = entry.play?.playtimeMinutes, minutes > 0 {
                chips.append("\(minutes) min")
            }
            if let platform = entry.play?.platforms?.first {
                if let abbr = platform.abbreviation ?? platform.name, !abbr.isEmpty {
                    chips.append(abbr)
                }
            }
            if let year = entry.year { chips.append(String(year)) }

            let title = entry.title ?? entry.originalTitle ?? "Untitled Game"
            let primaryPlatform = entry.play?.platforms?.first?.name ?? entry.play?.platforms?.first?.abbreviation
            let subtitle = primaryPlatform ?? entry.year.map { String($0) } ?? "Refract Game"
            let recency = Self.gameRecencyKey(for: entry)
            let completedOn: String? = recency.isEmpty ? nil : String(recency.prefix(10))
            let palette = Self.coverPalette(for: title)

            return MediaItem(
                id: "refract-game-\(refractID)",
                moduleID: VideoGamesModulePlugin.moduleID,
                title: title,
                subtitle: subtitle,
                metadataChips: Array(chips.prefix(3)),
                completedOn: completedOn,
                mediaKindSymbol: "gamecontroller.fill",
                existingStars: remoteStars,
                rating: localBreakdown,
                demoCoverStyle: DemoCoverStyle(
                    spineHex: palette.spine,
                    baseHex: palette.base,
                    accentHex: palette.accent,
                    inkHex: palette.ink,
                    badgeText: Self.gameBadgeText(for: entry.status)
                ),
                refractID: refractID
            )
        }
    }

    private static func gameRecencyKey(for entry: RefractGameLibraryItem) -> String {
        if let lastPlayed = entry.lastPlayedAt, !lastPlayed.isEmpty {
            return lastPlayed
        }
        if let finished = entry.play?.finishedOn?.local, !finished.isEmpty {
            return finished
        }
        if let playUpdated = entry.play?.updatedAt, !playUpdated.isEmpty {
            return playUpdated
        }
        if let updated = entry.updatedAt, !updated.isEmpty {
            return updated
        }
        return ""
    }

    private static func gameBadgeText(for status: String) -> String {
        switch status {
        case "in_progress": return "Playing"
        case "completed": return "Played"
        case "on_hold": return "On Hold"
        case "dropped": return "Dropped"
        default: return "Game"
        }
    }

    func rateMovie(refractID: String, value: Int) async throws {
        try await sendRating(path: "/v1/ratings/movies/\(refractID)", value: value)
    }

    func deleteMovieRating(refractID: String) async throws {
        try await sendDelete(path: "/v1/ratings/movies/\(refractID)")
    }

    func rateGame(refractID: String, value: Int) async throws {
        try await sendRating(path: "/v1/ratings/games/\(refractID)", value: value)
    }

    func deleteGameRating(refractID: String) async throws {
        try await sendDelete(path: "/v1/ratings/games/\(refractID)")
    }

    // MARK: - HTTP Helpers

    private func getJSON<T: Decodable>(path: String, query: [URLQueryItem] = []) async throws -> T {
        let request = makeRequest(path: path, method: "GET", query: query)
        let (data, _) = try await perform(request)
        return try JSONDecoder().decode(T.self, from: data)
    }

    private func sendRating(path: String, value: Int) async throws {
        let clamped = min(max(value, 1), 10)
        var request = makeRequest(path: path, method: "PUT")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(RefractRatePayload(value: clamped))
        _ = try await perform(request)
    }

    private func sendDelete(path: String) async throws {
        let request = makeRequest(path: path, method: "DELETE")
        _ = try await perform(request)
    }

    private func makeRequest(path: String, method: String, query: [URLQueryItem] = []) -> URLRequest {
        var components = URLComponents(url: baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false)!
        if !query.isEmpty {
            components.queryItems = query
        }
        var request = URLRequest(url: components.url!)
        request.httpMethod = method
        request.timeoutInterval = 20
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        return request
    }

    private func perform(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch is CancellationError {
            throw CancellationError()
        } catch let urlError as URLError where urlError.code == .cancelled {
            throw CancellationError()
        } catch {
            throw RefractError.network(error.localizedDescription)
        }

        guard let http = response as? HTTPURLResponse else {
            throw RefractError.network("Invalid response from Refract.")
        }

        if (200...299).contains(http.statusCode) {
            return (data, http)
        }

        let problem = try? JSONDecoder().decode(RefractProblem.self, from: data)
        if http.statusCode == 401 {
            throw RefractError.unauthorized
        }
        if http.statusCode == 403 {
            let scopeHint = problem?.detail ?? problem?.title ?? "required"
            throw RefractError.missingScope(scopeHint)
        }
        if http.statusCode == 429 {
            throw RefractError.rateLimited
        }
        let message = problem?.detail ?? problem?.title ?? "Refract returned HTTP \(http.statusCode)."
        throw RefractError.server(message)
    }

    private static let palettes: [(spine: String, base: String, accent: String, ink: String)] = [
        ("#E0523E", "#1F4E8C", "#F4C26B", "#F6F1E7"),
        ("#1F4E8C", "#C94C38", "#F7E6C4", "#FFFDF8"),
        ("#D9961A", "#28665A", "#E9D9A9", "#F7F5EE"),
        ("#E0523E", "#2E3557", "#F2A68D", "#F7F3EB"),
        ("#28665A", "#B56A2B", "#F6E5B8", "#FFFDF8"),
    ]

    private static func coverPalette(for title: String) -> (spine: String, base: String, accent: String, ink: String) {
        let hash = title.unicodeScalars.reduce(0) { ($0 &* 31) &+ Int($1.value) }
        return palettes[abs(hash) % palettes.count]
    }
}

struct RefractServiceConnector: RatingServiceConnector {
    let id = "refract"
    let displayName = "Refract"
    let supportsLiveSync = true
    let plannedIntegrations = ["Refract"]

    private let client: RefractClient
    private let moduleID: String
    private let breakdownStore: LocalBreakdownStore

    init(client: RefractClient, moduleID: String, breakdownStore: LocalBreakdownStore) {
        self.client = client
        self.moduleID = moduleID
        self.breakdownStore = breakdownStore
    }

    func fetchItems() async throws -> [MediaItem] {
        let saved = breakdownStore.loadAll()
        if moduleID == MoviesModulePlugin.moduleID {
            return try await client.fetchCompletedMovies(savedBreakdowns: saved)
        }
        return try await client.fetchRecentlyPlayedGames(savedBreakdowns: saved)
    }

    func submitRating(for item: MediaItem, rating: ModuleRating) async throws -> MediaItem {
        guard let refractID = item.refractID else { return item }
        let value = RatingEngine.refractValue(forStars: rating.stars)
        if moduleID == MoviesModulePlugin.moduleID {
            try await client.rateMovie(refractID: refractID, value: value)
        } else {
            try await client.rateGame(refractID: refractID, value: value)
        }
        breakdownStore.save(rating, moduleID: moduleID, refractID: refractID)

        var updated = item
        updated.rating = rating
        updated.existingStars = RatingEngine.stars(fromRefractValue: value)
        return updated
    }

    func removeRating(for item: MediaItem) async throws -> MediaItem {
        guard let refractID = item.refractID else { return item }
        if moduleID == MoviesModulePlugin.moduleID {
            try await client.deleteMovieRating(refractID: refractID)
        } else {
            try await client.deleteGameRating(refractID: refractID)
        }
        breakdownStore.remove(moduleID: moduleID, refractID: refractID)

        var updated = item
        updated.rating = nil
        updated.existingStars = nil
        return updated
    }
}

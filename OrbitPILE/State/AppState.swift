import Foundation
import Observation

enum ConnectionMode: Equatable {
    case demo
    case live(ServerConnectionInfo)

    var isDemo: Bool {
        if case .demo = self { return true }
        return false
    }

    var badgeLabel: String {
        switch self {
        case .demo: return "Demo Library"
        case .live: return "BookOrbit Live"
        }
    }
}

enum AppTab: Hashable {
    case toRate
    case history
    case server
}

@MainActor
@Observable
final class AppState {
    var selectedTab: AppTab = .toRate
    var connectionMode: ConnectionMode = .demo
    var items: [ReadingHistoryItem] = []
    var drafts: [Int: CawpileDraft] = [:]
    var isLoading = false
    var errorMessage: String?
    var activeRatingItem: ReadingHistoryItem?
    var statusBanner: String?

    var hapticsEnabled: Bool {
        didSet { UserDefaults.standard.set(hapticsEnabled, forKey: DefaultsKey.hapticsEnabled) }
    }

    var showVibeHelperByDefault: Bool {
        didSet { UserDefaults.standard.set(showVibeHelperByDefault, forKey: DefaultsKey.showVibeHelper) }
    }

    private(set) var liveClient: BookOrbitClient?
    private let keychain: SecretStoring
    private let draftStore: DraftStore

    private enum DefaultsKey {
        static let connectionInfo = "orbitpile.connectionInfo"
        static let hapticsEnabled = "orbitpile.hapticsEnabled"
        static let showVibeHelper = "orbitpile.showVibeHelper"
        static let seededDemoDraft = "orbitpile.seededDemoDraft"
    }

    init(
        keychain: SecretStoring = KeychainStore(),
        draftStore: DraftStore = DraftStore()
    ) {
        self.keychain = keychain
        self.draftStore = draftStore

        let defaults = UserDefaults.standard
        if defaults.object(forKey: DefaultsKey.hapticsEnabled) == nil {
            self.hapticsEnabled = true
        } else {
            self.hapticsEnabled = defaults.bool(forKey: DefaultsKey.hapticsEnabled)
        }
        if defaults.object(forKey: DefaultsKey.showVibeHelper) == nil {
            self.showVibeHelperByDefault = true
        } else {
            self.showVibeHelperByDefault = defaults.bool(forKey: DefaultsKey.showVibeHelper)
        }

        self.drafts = draftStore.loadAll()
        restoreConnectionOrStartDemo()
    }

    // MARK: - Derived Queues

    var draftItems: [ReadingHistoryItem] {
        items.filter { drafts[$0.id] != nil }
            .sorted { (drafts[$0.id]?.updatedAt ?? .distantPast) > (drafts[$1.id]?.updatedAt ?? .distantPast) }
    }

    var unratedItems: [ReadingHistoryItem] {
        items.filter { $0.isUnrated && drafts[$0.id] == nil }
    }

    var starsOnlyItems: [ReadingHistoryItem] {
        items.filter { $0.isStarsOnly && drafts[$0.id] == nil }
    }

    var cawpileRatedItems: [ReadingHistoryItem] {
        items.filter(\.hasCawpile)
    }

    var featuredNextItem: ReadingHistoryItem? {
        draftItems.first ?? unratedItems.first ?? starsOnlyItems.first
    }

    var nextUnratedAfterCurrent: ReadingHistoryItem? {
        draftItems.first ?? unratedItems.first
    }

    var totalQueueCount: Int {
        draftItems.count + unratedItems.count
    }

    // MARK: - Lifecycle & Loading

    private func restoreConnectionOrStartDemo() {
        if
            let data = UserDefaults.standard.data(forKey: DefaultsKey.connectionInfo),
            let info = try? JSONDecoder().decode(ServerConnectionInfo.self, from: data),
            let url = URL(string: info.baseURLString)
        {
            let auth: BookOrbitAuthMethod?
            switch info.authKind {
            case .apiKey:
                auth = keychain.load(forKey: KeychainKeys.apiKey).map { .apiKey($0) }
            case .bearer:
                auth = keychain.load(forKey: KeychainKeys.accessToken).map {
                    .bearer(accessToken: $0, refreshToken: keychain.load(forKey: KeychainKeys.refreshToken))
                }
            }

            if let auth {
                self.liveClient = BookOrbitClient(config: BookOrbitServerConfig(baseURL: url, authMethod: auth))
                self.connectionMode = .live(info)
                Task { await loadBooks() }
                return
            }
        }

        activateDemo(resetSeedDraft: !UserDefaults.standard.bool(forKey: DefaultsKey.seededDemoDraft))
    }

    func activateDemo(resetSeedDraft: Bool = false) {
        liveClient = nil
        connectionMode = .demo
        errorMessage = nil
        items = DemoBookRepository.initialBooks()
        if resetSeedDraft {
            let seed = DemoBookRepository.initialSeedDraft()
            draftStore.save(seed)
            drafts[seed.attemptId] = seed
            UserDefaults.standard.set(true, forKey: DefaultsKey.seededDemoDraft)
        }
    }

    func resetDemoLibrary() {
        for book in DemoBookRepository.initialBooks() {
            draftStore.remove(attemptId: book.id)
            drafts.removeValue(forKey: book.id)
        }
        activateDemo(resetSeedDraft: true)
        statusBanner = "Demo Library reset with fresh sample books."
    }

    func loadBooks() async {
        guard let client = liveClient else {
            if items.isEmpty {
                items = DemoBookRepository.initialBooks()
            }
            return
        }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let page = try await client.fetchReadingHistory(offset: 0, limit: 150)
            items = page.items
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Live Server Auth

    func connectWithAPIKey(rawURL: String, apiKey: String) async throws {
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty else {
            throw BookOrbitError.unauthorized
        }

        let baseURL = try BookOrbitClient.normalizeBaseURL(rawURL)
        let client = BookOrbitClient(config: BookOrbitServerConfig(baseURL: baseURL, authMethod: .apiKey(trimmedKey)))
        let info = try await client.testConnection()

        try keychain.save(trimmedKey, forKey: KeychainKeys.apiKey)
        keychain.delete(forKey: KeychainKeys.accessToken)
        keychain.delete(forKey: KeychainKeys.refreshToken)

        let storedInfo = ServerConnectionInfo(
            baseURLString: baseURL.absoluteString,
            authKind: .apiKey,
            username: nil,
            serverVersion: info.version,
            supportsCawpile: info.supportsCawpileRatings
        )
        persistConnectionInfo(storedInfo)
        liveClient = client
        connectionMode = .live(storedInfo)
        statusBanner = info.supportsCawpileRatings
            ? "Connected to BookOrbit."
            : "Connected, though this server doesn't report cawpile-ratings yet."
        await loadBooks()
    }

    func connectWithLogin(rawURL: String, username: String, password: String) async throws {
        let baseURL = try BookOrbitClient.normalizeBaseURL(rawURL)
        let loginResponse = try await BookOrbitClient.login(baseURL: baseURL, username: username, password: password)
        let auth = BookOrbitAuthMethod.bearer(accessToken: loginResponse.accessToken, refreshToken: loginResponse.refreshToken)
        let client = BookOrbitClient(config: BookOrbitServerConfig(baseURL: baseURL, authMethod: auth))
        let info = try await client.testConnection()

        try keychain.save(loginResponse.accessToken, forKey: KeychainKeys.accessToken)
        if let refresh = loginResponse.refreshToken {
            try keychain.save(refresh, forKey: KeychainKeys.refreshToken)
        }
        keychain.delete(forKey: KeychainKeys.apiKey)

        let storedInfo = ServerConnectionInfo(
            baseURLString: baseURL.absoluteString,
            authKind: .bearer,
            username: username,
            serverVersion: info.version,
            supportsCawpile: info.supportsCawpileRatings
        )
        persistConnectionInfo(storedInfo)
        liveClient = client
        connectionMode = .live(storedInfo)
        statusBanner = "Signed in to BookOrbit."
        await loadBooks()
    }

    func disconnectToDemo() {
        keychain.delete(forKey: KeychainKeys.apiKey)
        keychain.delete(forKey: KeychainKeys.accessToken)
        keychain.delete(forKey: KeychainKeys.refreshToken)
        UserDefaults.standard.removeObject(forKey: DefaultsKey.connectionInfo)
        activateDemo(resetSeedDraft: false)
        statusBanner = "Switched back to Demo Library."
    }

    private func persistConnectionInfo(_ info: ServerConnectionInfo) {
        if let data = try? JSONEncoder().encode(info) {
            UserDefaults.standard.set(data, forKey: DefaultsKey.connectionInfo)
        }
    }

    // MARK: - Rating & Drafts

    func startRating(_ item: ReadingHistoryItem) {
        activeRatingItem = item
    }

    func saveDraft(
        for item: ReadingHistoryItem,
        variant: CawpileVariant,
        scores: [CawpileSlot: Int],
        currentSlot: CawpileSlot
    ) {
        guard !scores.isEmpty else {
            discardDraft(for: item.id)
            return
        }
        let draft = CawpileDraft(
            attemptId: item.id,
            bookId: item.bookId,
            bookTitle: item.displayTitle,
            variant: variant,
            scores: scores,
            currentSlot: currentSlot,
            updatedAt: Date()
        )
        draftStore.save(draft)
        drafts[item.id] = draft
    }

    func discardDraft(for attemptId: Int) {
        draftStore.remove(attemptId: attemptId)
        drafts.removeValue(forKey: attemptId)
    }

    func saveCawpile(for item: ReadingHistoryItem, request: SaveCawpileRequest) async throws {
        if let client = liveClient {
            let response = try await client.saveCawpile(
                attemptId: item.id,
                bookId: item.bookId,
                request: request
            )
            let fallbackScore = CawpileEngine.score(for: request.scores)
            let fallbackStars = CawpileEngine.stars(for: fallbackScore)
            updateItem(id: item.id) { current in
                current.cawpile = response.cawpile ?? CawpileRating(
                    variant: request.variant,
                    scores: request.scores,
                    score: fallbackScore
                )
                current.rating = response.rating ?? fallbackStars.rounded()
                current.ratingExact = response.ratingExact ?? (fallbackStars.rounded() == fallbackStars ? nil : fallbackStars)
            }
        } else {
            // Demo mode writes immediately in memory.
            let computedScore = CawpileEngine.score(for: request.scores)
            let computedStars = CawpileEngine.stars(for: computedScore)
            updateItem(id: item.id) { current in
                current.cawpile = CawpileRating(
                    variant: request.variant,
                    scores: request.scores,
                    score: computedScore
                )
                current.rating = computedStars.rounded()
                current.ratingExact = computedStars.rounded() == computedStars ? nil : computedStars
            }
        }
        discardDraft(for: item.id)
    }

    func removeCawpile(for item: ReadingHistoryItem) async throws {
        if let client = liveClient {
            try await client.deleteCawpile(attemptId: item.id)
        }
        updateItem(id: item.id) { current in
            current.cawpile = nil
        }
        discardDraft(for: item.id)
    }

    private func updateItem(id: Int, mutate: (inout ReadingHistoryItem) -> Void) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        mutate(&items[index])
    }
}

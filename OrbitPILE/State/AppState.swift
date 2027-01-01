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
    var activeRatingMediaItem: MediaItem?
    var statusBanner: String?
    var bookOrbitStatusMessage: String?
    var refractStatusMessage: String?

    let modules: [any RatingModulePlugin]
    var enabledModuleIDs: [String]
    var activeModuleID: String
    var moduleItems: [String: [MediaItem]] = [:]
    var moduleDrafts: [String: ModuleDraft] = [:]

    var refractConnection: RefractConnectionInfo?
    var refractErrorMessage: String?
    var isLoadingRefract = false
    var bookOrbitLastSyncedAt: Date?
    var refractLastSyncedAt: Date?

    var hapticsEnabled: Bool {
        didSet { defaults.set(hapticsEnabled, forKey: DefaultsKey.hapticsEnabled) }
    }

    var showVibeHelperByDefault: Bool {
        didSet { defaults.set(showVibeHelperByDefault, forKey: DefaultsKey.showVibeHelper) }
    }

    private(set) var liveClient: BookOrbitClient?
    private(set) var refractClient: RefractClient?
    private let keychain: SecretStoring
    private let draftStore: DraftStore
    private let localModuleStore: LocalModuleStore
    private let moduleDraftStore: ModuleDraftStore
    private let breakdownStore: LocalBreakdownStore
    private let liveCache: LiveLibraryCache
    private let defaults: UserDefaults

    private enum DefaultsKey {
        static let connectionInfo = "orbitpile.connectionInfo"
        static let refractConnectionInfo = "orbitpile.refractConnectionInfo"
        static let hapticsEnabled = "orbitpile.hapticsEnabled"
        static let showVibeHelper = "orbitpile.showVibeHelper"
        static let seededDemoDraft = "orbitpile.seededDemoDraft"
        static let enabledModuleIDs = "orbitpile.enabledModuleIDs"
        static let activeModuleID = "orbitpile.activeModuleID"
        static let seededModules = "orbitpile.seededLocalModules"
    }

    init(
        keychain: SecretStoring = KeychainStore(),
        draftStore: DraftStore = DraftStore(),
        localModuleStore: LocalModuleStore = LocalModuleStore(),
        moduleDraftStore: ModuleDraftStore = ModuleDraftStore(),
        breakdownStore: LocalBreakdownStore = LocalBreakdownStore(),
        liveCache: LiveLibraryCache = LiveLibraryCache(),
        defaults: UserDefaults = .standard,
        modules: [any RatingModulePlugin] = ModuleRegistry.builtIn
    ) {
        self.keychain = keychain
        self.draftStore = draftStore
        self.localModuleStore = localModuleStore
        self.moduleDraftStore = moduleDraftStore
        self.breakdownStore = breakdownStore
        self.liveCache = liveCache
        self.defaults = defaults
        self.modules = modules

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

        let storedEnabled = defaults.stringArray(forKey: DefaultsKey.enabledModuleIDs)
        let normalizedEnabled = Self.normalizeModuleIDs(storedEnabled, available: modules)
        self.enabledModuleIDs = normalizedEnabled

        let storedActive = defaults.string(forKey: DefaultsKey.activeModuleID)
        if let storedActive, normalizedEnabled.contains(storedActive) {
            self.activeModuleID = storedActive
        } else {
            self.activeModuleID = normalizedEnabled[0]
        }

        self.drafts = draftStore.loadAll()
        self.moduleDrafts = moduleDraftStore.loadAll()
        restoreRefractConnectionIfSaved()
        loadAllLocalModules()
        restoreConnectionOrStartDemo()
        syncBooksModuleState()
    }

    var isRefractConnected: Bool {
        refractClient != nil && refractConnection != nil
    }

    func isRefractModule(_ moduleID: String) -> Bool {
        isRefractConnected && (moduleID == MoviesModulePlugin.moduleID || moduleID == VideoGamesModulePlugin.moduleID)
    }

    // MARK: - Module Registry & Toggle Controls

    var enabledModules: [any RatingModulePlugin] {
        modules.filter { enabledModuleIDs.contains($0.id) }
    }

    var activeModule: any RatingModulePlugin {
        module(for: activeModuleID) ?? enabledModules.first ?? modules[0]
    }

    func module(for id: String) -> (any RatingModulePlugin)? {
        ModuleRegistry.module(id: id, in: modules)
    }

    func isModuleEnabled(_ id: String) -> Bool {
        enabledModuleIDs.contains(id)
    }

    func canDisableModule(_ id: String) -> Bool {
        !isModuleEnabled(id) || enabledModuleIDs.count > 1
    }

    @discardableResult
    func setModuleEnabled(_ id: String, enabled: Bool) -> Bool {
        guard module(for: id) != nil else { return false }

        if enabled {
            if !enabledModuleIDs.contains(id) {
                var next = Set(enabledModuleIDs)
                next.insert(id)
                enabledModuleIDs = modules.map(\.id).filter { next.contains($0) }
                defaults.set(enabledModuleIDs, forKey: DefaultsKey.enabledModuleIDs)
            }
            if id != BooksModulePlugin.moduleID {
                ensureModuleDataLoaded(id)
            }
            return true
        } else {
            guard enabledModuleIDs.count > 1 else {
                return false
            }
            enabledModuleIDs.removeAll { $0 == id }
            defaults.set(enabledModuleIDs, forKey: DefaultsKey.enabledModuleIDs)
            if activeModuleID == id, let fallback = enabledModuleIDs.first {
                activeModuleID = fallback
                defaults.set(activeModuleID, forKey: DefaultsKey.activeModuleID)
            }
            if activeRatingMediaItem?.moduleID == id {
                activeRatingMediaItem = nil
                activeRatingItem = nil
            }
            return true
        }
    }

    func selectModule(_ id: String) {
        guard isModuleEnabled(id), module(for: id) != nil else { return }
        activeModuleID = id
        defaults.set(id, forKey: DefaultsKey.activeModuleID)
        if id != BooksModulePlugin.moduleID {
            ensureModuleDataLoaded(id)
        }
    }

    func setOnlyModuleEnabled(_ id: String) {
        guard module(for: id) != nil else { return }
        enabledModuleIDs = [id]
        activeModuleID = id
        defaults.set(enabledModuleIDs, forKey: DefaultsKey.enabledModuleIDs)
        defaults.set(activeModuleID, forKey: DefaultsKey.activeModuleID)
        if id != BooksModulePlugin.moduleID {
            ensureModuleDataLoaded(id)
        }
    }

    private func ensureModuleDataLoaded(_ id: String) {
        if isRefractModule(id) {
            if moduleItems[id]?.isEmpty ?? true {
                if let cached = liveCache.loadRefract() {
                    moduleItems[MoviesModulePlugin.moduleID] = cached.movies
                    moduleItems[VideoGamesModulePlugin.moduleID] = cached.games
                    refractLastSyncedAt = cached.syncedAt
                } else {
                    Task { await loadRefractModules(force: false) }
                }
            }
            return
        }
        ensureLocalModuleLoaded(id)
    }

    // MARK: - Derived Active-Module Queues

    func items(for moduleID: String) -> [MediaItem] {
        moduleItems[moduleID] ?? []
    }

    func draft(for item: MediaItem) -> ModuleDraft? {
        moduleDrafts[ModuleDraft.key(moduleID: item.moduleID, itemID: item.id)]
    }

    func draftItems(for moduleID: String) -> [MediaItem] {
        items(for: moduleID)
            .filter { draft(for: $0) != nil }
            .sorted { (draft(for: $0)?.updatedAt ?? .distantPast) > (draft(for: $1)?.updatedAt ?? .distantPast) }
    }

    func unratedItems(for moduleID: String) -> [MediaItem] {
        items(for: moduleID).filter { $0.isUnrated && draft(for: $0) == nil }
    }

    func starsOnlyItems(for moduleID: String) -> [MediaItem] {
        items(for: moduleID).filter { $0.isStarsOnly && draft(for: $0) == nil }
    }

    func queueCount(for moduleID: String) -> Int {
        draftItems(for: moduleID).count + unratedItems(for: moduleID).count
    }

    var activeItems: [MediaItem] {
        items(for: activeModuleID)
    }

    var activeDraftItems: [MediaItem] {
        draftItems(for: activeModuleID)
    }

    var activeUnratedItems: [MediaItem] {
        unratedItems(for: activeModuleID)
    }

    var activeStarsOnlyItems: [MediaItem] {
        starsOnlyItems(for: activeModuleID)
    }

    var activeFeaturedNextItem: MediaItem? {
        activeDraftItems.first ?? activeUnratedItems.first ?? activeStarsOnlyItems.first
    }

    func nextUnratedAfterCurrent(in moduleID: String) -> MediaItem? {
        draftItems(for: moduleID).first ?? unratedItems(for: moduleID).first
    }

    // MARK: - Derived Books Queues (kept for backwards compatibility)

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
            let data = defaults.data(forKey: DefaultsKey.connectionInfo),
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
                let cached = liveCache.loadBookOrbit(baseURL: url.absoluteString)
                if let cached {
                    self.items = cached.items
                    self.bookOrbitLastSyncedAt = cached.syncedAt
                    syncBooksModuleState()
                }
                if !liveCache.isFresh(cached?.syncedAt) {
                    Task { await loadBooks(force: false) }
                }
                return
            }
        }

        activateDemo(resetSeedDraft: !defaults.bool(forKey: DefaultsKey.seededDemoDraft))
    }

    private func loadAllLocalModules() {
        for plugin in modules where plugin.id != BooksModulePlugin.moduleID && !isRefractModule(plugin.id) {
            if isModuleEnabled(plugin.id) || localModuleStore.loadItems(for: plugin.id) != nil {
                ensureLocalModuleLoaded(plugin.id)
            }
        }
    }

    private func ensureLocalModuleLoaded(_ moduleID: String) {
        guard moduleID != BooksModulePlugin.moduleID, let plugin = module(for: moduleID) else { return }

        if let stored = localModuleStore.loadItems(for: moduleID) {
            let migrated = migrateLocalItemsIfNeeded(stored, plugin: plugin)
            moduleItems[moduleID] = migrated
            if migrated != stored {
                localModuleStore.saveItems(migrated, for: moduleID)
            }
        } else {
            let seeded = plugin.sampleItems()
            moduleItems[moduleID] = seeded
            localModuleStore.saveItems(seeded, for: moduleID)
        }

        // Clean up any stale drafts created against an older rubric layout.
        let staleKeys = moduleDrafts.values.filter { draft in
            guard draft.moduleID == moduleID else { return false }
            let validIDs = Set(plugin.criteria(for: draft.variantID).map(\.id))
            let hasInvalidScoreKey = !Set(draft.scores.keys).isSubset(of: validIDs)
            let hasInvalidCursor = !validIDs.contains(draft.currentCriterionID)
            return hasInvalidScoreKey || hasInvalidCursor
        }.map(\.id)

        var removedStaleDraft = false
        for key in staleKeys {
            if let draft = moduleDrafts.removeValue(forKey: key) {
                moduleDraftStore.remove(moduleID: draft.moduleID, itemID: draft.itemID)
                removedStaleDraft = true
            }
        }

        var seededSet = Set(defaults.stringArray(forKey: DefaultsKey.seededModules) ?? [])
        if !seededSet.contains(moduleID) || removedStaleDraft {
            if let seedDraft = plugin.initialSeedDraft(), moduleDrafts[seedDraft.id] == nil {
                moduleDraftStore.save(seedDraft)
                moduleDrafts[seedDraft.id] = seedDraft
            }
            seededSet.insert(moduleID)
            defaults.set(Array(seededSet), forKey: DefaultsKey.seededModules)
        }
    }

    private func migrateLocalItemsIfNeeded(_ items: [MediaItem], plugin: any RatingModulePlugin) -> [MediaItem] {
        let samplesByID = Dictionary(uniqueKeysWithValues: plugin.sampleItems().map { ($0.id, $0) })
        return items.map { item in
            guard let rating = item.rating else { return item }
            let validIDs = Set(plugin.criteria(for: rating.variantID).map(\.id))
            if Set(rating.scores.keys) == validIDs {
                return item
            }
            if let sample = samplesByID[item.id] {
                return sample
            }
            var cleared = item
            cleared.rating = nil
            cleared.existingStars = nil
            return cleared
        }
    }

    private func syncBooksModuleState() {
        moduleItems[BooksModulePlugin.moduleID] = items.map(BooksModulePlugin.mediaItem(from:))
        let nonBookDrafts = moduleDrafts.filter { $0.value.moduleID != BooksModulePlugin.moduleID }
        var merged = nonBookDrafts
        for draft in drafts.values {
            let converted = BooksModulePlugin.moduleDraft(from: draft)
            merged[converted.id] = converted
        }
        moduleDrafts = merged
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
            defaults.set(true, forKey: DefaultsKey.seededDemoDraft)
        }
        syncBooksModuleState()
    }

    func resetDemoLibrary() {
        for book in DemoBookRepository.initialBooks() {
            draftStore.remove(attemptId: book.id)
            drafts.removeValue(forKey: book.id)
        }
        activateDemo(resetSeedDraft: true)
        statusBanner = "Demo Library reset with fresh sample books."
    }

    func resetLocalModule(_ moduleID: String) {
        guard moduleID != BooksModulePlugin.moduleID, let plugin = module(for: moduleID) else { return }
        moduleDraftStore.removeAll(for: moduleID)
        moduleDrafts = moduleDrafts.filter { $0.value.moduleID != moduleID }

        let seeded = plugin.sampleItems()
        moduleItems[moduleID] = seeded
        localModuleStore.saveItems(seeded, for: moduleID)

        if let seedDraft = plugin.initialSeedDraft() {
            moduleDraftStore.save(seedDraft)
            moduleDrafts[seedDraft.id] = seedDraft
        }
        statusBanner = "\(plugin.displayName) reset with sample \(plugin.itemNounPlural)."
    }

    func loadActiveModule(force: Bool = false) async {
        if activeModuleID == BooksModulePlugin.moduleID {
            await loadBooks(force: force)
        } else if isRefractModule(activeModuleID) {
            await loadRefractModules(force: force)
        } else {
            ensureLocalModuleLoaded(activeModuleID)
        }
    }

    func loadBooks(force: Bool = false) async {
        guard let client = liveClient else {
            if items.isEmpty {
                items = DemoBookRepository.initialBooks()
            }
            syncBooksModuleState()
            return
        }

        if !force, !items.isEmpty, liveCache.isFresh(bookOrbitLastSyncedAt) {
            return
        }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            // Detach from SwiftUI .refreshable cancellation so layout settles do not abort in-flight loads.
            let page = try await Task { try await client.fetchReadingHistory(offset: 0, limit: 150) }.value
            let syncedAt = Date()
            items = page.items
            bookOrbitLastSyncedAt = syncedAt
            liveCache.saveBookOrbit(items: page.items, baseURL: client.config.baseURL.absoluteString, syncedAt: syncedAt)
            syncBooksModuleState()
        } catch is CancellationError {
            return
        } catch let urlError as URLError where urlError.code == .cancelled {
            return
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Live Server Auth

    func connectWithAPIKey(rawURL: String, apiKey: String) async throws {
        bookOrbitStatusMessage = nil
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
        await loadBooks(force: true)
        let count = items.count
        let noun = count == 1 ? "book" : "books"
        bookOrbitStatusMessage = info.supportsCawpileRatings
            ? "Connected to BookOrbit (\(count) \(noun) loaded)."
            : "Connected (\(count) \(noun) loaded), though this server doesn't report cawpile-ratings yet."
    }

    func connectWithLogin(rawURL: String, username: String, password: String) async throws {
        bookOrbitStatusMessage = nil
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
        await loadBooks(force: true)
        let count = items.count
        let noun = count == 1 ? "book" : "books"
        bookOrbitStatusMessage = info.supportsCawpileRatings
            ? "Signed in to BookOrbit as \(username) (\(count) \(noun) loaded)."
            : "Signed in as \(username) (\(count) \(noun) loaded), though this server doesn't report cawpile-ratings yet."
    }

    func disconnectToDemo() {
        keychain.delete(forKey: KeychainKeys.apiKey)
        keychain.delete(forKey: KeychainKeys.accessToken)
        keychain.delete(forKey: KeychainKeys.refreshToken)
        defaults.removeObject(forKey: DefaultsKey.connectionInfo)
        liveCache.clearBookOrbit()
        bookOrbitLastSyncedAt = nil
        activateDemo(resetSeedDraft: false)
        bookOrbitStatusMessage = "Switched back to Demo Library."
    }

    private func persistConnectionInfo(_ info: ServerConnectionInfo) {
        if let data = try? JSONEncoder().encode(info) {
            defaults.set(data, forKey: DefaultsKey.connectionInfo)
        }
    }

    // MARK: - Refract Live Sync (Movies & Video Games)

    private func restoreRefractConnectionIfSaved() {
        guard
            let data = defaults.data(forKey: DefaultsKey.refractConnectionInfo),
            let info = try? JSONDecoder().decode(RefractConnectionInfo.self, from: data),
            let url = URL(string: info.baseURLString),
            let apiKey = keychain.load(forKey: KeychainKeys.refractApiKey),
            !apiKey.isEmpty
        else {
            return
        }
        refractConnection = info
        refractClient = RefractClient(baseURL: url, apiKey: apiKey)

        let cached = liveCache.loadRefract()
        if let cached {
            moduleItems[MoviesModulePlugin.moduleID] = cached.movies
            moduleItems[VideoGamesModulePlugin.moduleID] = cached.games
            refractLastSyncedAt = cached.syncedAt
        } else {
            moduleItems[MoviesModulePlugin.moduleID] = []
            moduleItems[VideoGamesModulePlugin.moduleID] = []
        }

        if (isModuleEnabled(MoviesModulePlugin.moduleID) || isModuleEnabled(VideoGamesModulePlugin.moduleID)),
           !liveCache.isFresh(cached?.syncedAt) {
            Task { await loadRefractModules(force: false) }
        }
    }

    func connectRefract(apiKey: String, rawBaseURL: String = "https://getrefract.app") async throws {
        refractStatusMessage = nil
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty else { throw RefractError.emptyKey }

        let baseURL = try RefractClient.normalizeBaseURL(rawBaseURL)
        let client = RefractClient(baseURL: baseURL, apiKey: trimmedKey)
        let member = try await client.testConnection()

        try keychain.save(trimmedKey, forKey: KeychainKeys.refractApiKey)
        let info = RefractConnectionInfo(
            baseURLString: baseURL.absoluteString,
            username: member.username,
            displayName: member.displayName,
            scopes: member.credential?.scopes ?? []
        )
        if let data = try? JSONEncoder().encode(info) {
            defaults.set(data, forKey: DefaultsKey.refractConnectionInfo)
        }
        refractClient = client
        refractConnection = info
        refractErrorMessage = nil
        await loadRefractModules(force: true)
        let movieCount = items(for: MoviesModulePlugin.moduleID).count
        let gameCount = items(for: VideoGamesModulePlugin.moduleID).count
        refractStatusMessage = info.canWriteRatings
            ? "Connected to Refract as \(info.accountLabel) (\(movieCount) movies, \(gameCount) games)."
            : "Connected to Refract as \(info.accountLabel), though this key is missing ratings:write."
    }

    func disconnectRefract() {
        keychain.delete(forKey: KeychainKeys.refractApiKey)
        defaults.removeObject(forKey: DefaultsKey.refractConnectionInfo)
        refractClient = nil
        refractConnection = nil
        refractErrorMessage = nil
        liveCache.clearRefract()
        refractLastSyncedAt = nil
        ensureLocalModuleLoaded(MoviesModulePlugin.moduleID)
        ensureLocalModuleLoaded(VideoGamesModulePlugin.moduleID)
        refractStatusMessage = "Disconnected from Refract. Movies and Games are using local libraries."
    }

    func loadRefractModules(force: Bool = false) async {
        guard let client = refractClient else { return }
        if !force,
           liveCache.isFresh(refractLastSyncedAt),
           moduleItems[MoviesModulePlugin.moduleID] != nil,
           moduleItems[VideoGamesModulePlugin.moduleID] != nil {
            return
        }
        isLoadingRefract = true
        refractErrorMessage = nil
        defer { isLoadingRefract = false }

        let saved = breakdownStore.loadAll()
        do {
            let (loadedMovies, loadedGames) = try await Task {
                async let movies = client.fetchCompletedMovies(savedBreakdowns: saved)
                async let games = client.fetchRecentlyPlayedGames(savedBreakdowns: saved)
                return try await (movies, games)
            }.value
            let syncedAt = Date()
            moduleItems[MoviesModulePlugin.moduleID] = loadedMovies
            moduleItems[VideoGamesModulePlugin.moduleID] = loadedGames
            refractLastSyncedAt = syncedAt
            liveCache.saveRefract(
                movies: loadedMovies,
                games: loadedGames,
                username: refractConnection?.username,
                syncedAt: syncedAt
            )
        } catch is CancellationError {
            return
        } catch let urlError as URLError where urlError.code == .cancelled {
            return
        } catch {
            refractErrorMessage = error.localizedDescription
        }
    }

    // MARK: - Local Item Creation

    @discardableResult
    func addLocalItem(
        to moduleID: String,
        title: String,
        subtitle: String,
        detail: String
    ) -> MediaItem {
        let plugin = module(for: moduleID) ?? activeModule
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedSubtitle = subtitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedDetail = detail.trimmingCharacters(in: .whitespacesAndNewlines)

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"

        let palette = Self.coverPalettes[abs(trimmedTitle.hashValue) % Self.coverPalettes.count]
        let chips = trimmedDetail
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        let newItem = MediaItem(
            id: "\(moduleID)-\(UUID().uuidString.prefix(8).lowercased())",
            moduleID: moduleID,
            title: trimmedTitle.isEmpty ? "Untitled \(plugin.itemNounSingular.capitalized)" : trimmedTitle,
            subtitle: trimmedSubtitle.isEmpty ? "Added manually" : trimmedSubtitle,
            metadataChips: Array(chips.prefix(3)),
            completedOn: formatter.string(from: Date()),
            mediaKindSymbol: plugin.sfSymbol,
            demoCoverStyle: DemoCoverStyle(
                spineHex: palette.spine,
                baseHex: palette.base,
                accentHex: palette.accent,
                inkHex: palette.ink,
                badgeText: plugin.shortName
            )
        )

        var list = moduleItems[moduleID] ?? []
        list.insert(newItem, at: 0)
        moduleItems[moduleID] = list
        localModuleStore.saveItems(list, for: moduleID)
        return newItem
    }

    // MARK: - Rating & Drafts (Unified)

    func startRating(_ item: MediaItem) {
        activeRatingMediaItem = item
        if let book = item.bookOrbitItem {
            activeRatingItem = book
        } else {
            activeRatingItem = nil
        }
    }

    func startRating(_ item: ReadingHistoryItem) {
        let media = BooksModulePlugin.mediaItem(from: item)
        activeRatingItem = item
        activeRatingMediaItem = media
    }

    func saveDraft(
        for item: MediaItem,
        variantID: String,
        scores: [String: Int],
        currentCriterionID: String
    ) {
        if item.moduleID == BooksModulePlugin.moduleID,
           let bookItem = item.bookOrbitItem,
           let variant = CawpileVariant(rawValue: variantID),
           let slot = CawpileSlot(rawValue: currentCriterionID) {
            var slotScores: [CawpileSlot: Int] = [:]
            for (k, v) in scores {
                if let s = CawpileSlot(rawValue: k) {
                    slotScores[s] = v
                }
            }
            saveDraft(for: bookItem, variant: variant, scores: slotScores, currentSlot: slot)
            return
        }

        let key = ModuleDraft.key(moduleID: item.moduleID, itemID: item.id)
        guard !scores.isEmpty else {
            discardDraft(for: item)
            return
        }

        let draft = ModuleDraft(
            moduleID: item.moduleID,
            itemID: item.id,
            itemTitle: item.displayTitle,
            variantID: variantID,
            scores: scores,
            currentCriterionID: currentCriterionID,
            updatedAt: Date()
        )
        moduleDraftStore.save(draft)
        moduleDrafts[key] = draft
    }

    func discardDraft(for item: MediaItem) {
        if item.moduleID == BooksModulePlugin.moduleID, let attemptId = item.externalID ?? item.bookOrbitItem?.id {
            discardDraft(for: attemptId)
            return
        }
        let key = ModuleDraft.key(moduleID: item.moduleID, itemID: item.id)
        moduleDraftStore.remove(moduleID: item.moduleID, itemID: item.id)
        moduleDrafts.removeValue(forKey: key)
    }

    func saveRating(
        for item: MediaItem,
        variantID: String,
        scores: [String: Int]
    ) async throws {
        if item.moduleID == BooksModulePlugin.moduleID,
           let bookItem = item.bookOrbitItem,
           let request = BooksModulePlugin.cawpileRequest(variantID: variantID, scores: scores) {
            try await saveCawpile(for: bookItem, request: request)
            return
        }

        guard let plugin = module(for: item.moduleID) else { return }
        let criteria = plugin.criteria(for: variantID)
        let computedScore = RatingEngine.score(for: scores, criteria: criteria)
        let computedStars = RatingEngine.stars(for: computedScore)
        let rating = ModuleRating(
            moduleID: item.moduleID,
            variantID: variantID,
            scores: scores,
            score: computedScore,
            stars: computedStars
        )

        if item.refractID != nil, let client = refractClient {
            let connector = RefractServiceConnector(
                client: client,
                moduleID: item.moduleID,
                breakdownStore: breakdownStore
            )
            let updated = try await connector.submitRating(for: item, rating: rating)
            var list = moduleItems[item.moduleID] ?? []
            if let index = list.firstIndex(where: { $0.id == item.id }) {
                list[index] = updated
                moduleItems[item.moduleID] = list
                persistRefractCacheIfConnected()
            }
            discardDraft(for: item)
            return
        }

        var list = moduleItems[item.moduleID] ?? []
        if let index = list.firstIndex(where: { $0.id == item.id }) {
            list[index].rating = rating
            list[index].existingStars = computedStars
            moduleItems[item.moduleID] = list
            localModuleStore.saveItems(list, for: item.moduleID)
        }
        discardDraft(for: item)
    }

    func removeRating(for item: MediaItem) async throws {
        if item.moduleID == BooksModulePlugin.moduleID, let bookItem = item.bookOrbitItem {
            try await removeCawpile(for: bookItem)
            return
        }

        if item.refractID != nil, let client = refractClient {
            let connector = RefractServiceConnector(
                client: client,
                moduleID: item.moduleID,
                breakdownStore: breakdownStore
            )
            let updated = try await connector.removeRating(for: item)
            var list = moduleItems[item.moduleID] ?? []
            if let index = list.firstIndex(where: { $0.id == item.id }) {
                list[index] = updated
                moduleItems[item.moduleID] = list
                persistRefractCacheIfConnected()
            }
            discardDraft(for: item)
            return
        }

        var list = moduleItems[item.moduleID] ?? []
        if let index = list.firstIndex(where: { $0.id == item.id }) {
            list[index].rating = nil
            list[index].existingStars = nil
            moduleItems[item.moduleID] = list
            localModuleStore.saveItems(list, for: item.moduleID)
        }
        discardDraft(for: item)
    }

    // MARK: - Books Legacy Helpers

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
        let converted = BooksModulePlugin.moduleDraft(from: draft)
        moduleDrafts[converted.id] = converted
    }

    func discardDraft(for attemptId: Int) {
        draftStore.remove(attemptId: attemptId)
        drafts.removeValue(forKey: attemptId)
        let key = ModuleDraft.key(moduleID: BooksModulePlugin.moduleID, itemID: BooksModulePlugin.itemID(forAttemptID: attemptId))
        moduleDrafts.removeValue(forKey: key)
    }

    func saveCawpile(for item: ReadingHistoryItem, request: SaveCawpileRequest) async throws {
        if let client = liveClient {
            let connector = BookOrbitServiceConnector(client: client)
            let mediaItem = BooksModulePlugin.mediaItem(from: item)
            let score = CawpileEngine.score(for: request.scores)
            let moduleRating = ModuleRating(
                moduleID: BooksModulePlugin.moduleID,
                variantID: request.variant.rawValue,
                scores: Dictionary(uniqueKeysWithValues: request.scores.dictionary.map { ($0.key.rawValue, $0.value) }),
                score: score,
                stars: CawpileEngine.stars(for: score)
            )
            let updatedMedia = try await connector.submitRating(for: mediaItem, rating: moduleRating)
            if let updatedBook = updatedMedia.bookOrbitItem {
                updateItem(id: item.id) { current in
                    current = updatedBook
                }
                liveCache.saveBookOrbit(
                    items: items,
                    baseURL: client.config.baseURL.absoluteString,
                    syncedAt: bookOrbitLastSyncedAt ?? Date()
                )
            }
        } else {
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
        syncBooksModuleState()
    }

    func removeCawpile(for item: ReadingHistoryItem) async throws {
        if let client = liveClient {
            let connector = BookOrbitServiceConnector(client: client)
            _ = try await connector.removeRating(for: BooksModulePlugin.mediaItem(from: item))
        }
        updateItem(id: item.id) { current in
            current.cawpile = nil
        }
        if let client = liveClient {
            liveCache.saveBookOrbit(
                items: items,
                baseURL: client.config.baseURL.absoluteString,
                syncedAt: bookOrbitLastSyncedAt ?? Date()
            )
        }
        discardDraft(for: item.id)
        syncBooksModuleState()
    }

    private func persistRefractCacheIfConnected() {
        guard isRefractConnected else { return }
        liveCache.saveRefract(
            movies: moduleItems[MoviesModulePlugin.moduleID] ?? [],
            games: moduleItems[VideoGamesModulePlugin.moduleID] ?? [],
            username: refractConnection?.username,
            syncedAt: refractLastSyncedAt ?? Date()
        )
    }

    private func updateItem(id: Int, mutate: (inout ReadingHistoryItem) -> Void) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        mutate(&items[index])
    }

    private static func normalizeModuleIDs(
        _ stored: [String]?,
        available: [any RatingModulePlugin]
    ) -> [String] {
        let validSet = Set(available.map(\.id))
        let filtered = (stored ?? []).filter { validSet.contains($0) }
        if !filtered.isEmpty {
            let selected = Set(filtered)
            return available.map(\.id).filter { selected.contains($0) }
        }
        let defaults = available.filter(\.enabledByDefault).map(\.id)
        if !defaults.isEmpty { return defaults }
        return available.first.map { [$0.id] } ?? []
    }

    private static let coverPalettes: [(spine: String, base: String, accent: String, ink: String)] = [
        ("#E0523E", "#1F4E8C", "#F4C26B", "#F6F1E7"),
        ("#1F4E8C", "#C94C38", "#F7E6C4", "#FFFDF8"),
        ("#D9961A", "#28665A", "#E9D9A9", "#F7F5EE"),
        ("#E0523E", "#2E3557", "#F2A68D", "#F7F3EB"),
        ("#28665A", "#B56A2B", "#F6E5B8", "#FFFDF8"),
    ]
}

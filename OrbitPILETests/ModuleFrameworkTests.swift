import XCTest
@testable import OrbitPILE

final class ModuleFrameworkTests: XCTestCase {
    private func makeTempDirectory() throws -> URL {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("orbitpile-module-tests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private func makeIsolatedDefaults() -> (UserDefaults, String) {
        let suite = "com.dukko.orbitpile.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        return (defaults, suite)
    }

    private func criteriaScores(for criteria: [RatingCriterion], summing targetSum: Int) -> [String: Int] {
        var rest = targetSum - criteria.count
        var result: [String: Int] = [:]
        for criterion in criteria {
            let extra = min(9, rest)
            rest -= extra
            result[criterion.id] = 1 + extra
        }
        return result
    }

    func testBuiltInRegistryAndDefaultEnabled() {
        let ids = ModuleRegistry.builtIn.map(\.id)
        XCTAssertEqual(ids, ["books", "movies", "games"])
        XCTAssertEqual(ModuleRegistry.defaultEnabledIDs, ["books"])
        XCTAssertNotNil(ModuleRegistry.module(id: "books"))
        XCTAssertNotNil(ModuleRegistry.module(id: "movies"))
        XCTAssertNotNil(ModuleRegistry.module(id: "games"))

        for plugin in ModuleRegistry.builtIn {
            XCTAssertEqual(plugin.systemName, "CAWPILE", "\(plugin.id) must use CAWPILE")
            for variant in plugin.variants {
                XCTAssertEqual(variant.criteria.map(\.id), ["c", "a", "w", "p", "i", "l", "e"])
                XCTAssertEqual(variant.criteria.map(\.code), ["C", "A", "W", "P", "I", "L", "E"])
            }
        }
    }

    func testAllModuleGuidesCompleteAndClean() {
        for plugin in ModuleRegistry.builtIn {
            XCTAssertFalse(plugin.variants.isEmpty, "\(plugin.id) must have at least one variant")
            XCTAssertFalse(plugin.displayName.isEmpty)
            XCTAssertFalse(plugin.systemName.isEmpty)
            XCTAssertFalse(plugin.tagline.contains("—"), "\(plugin.id) tagline contains em-dash")

            for variant in plugin.variants {
                XCTAssertFalse(variant.criteria.isEmpty, "\(plugin.id).\(variant.id) missing criteria")
                for criterion in variant.criteria {
                    XCTAssertEqual(criterion.code.count, 1, "\(plugin.id).\(criterion.id) code should be 1 letter")
                    XCTAssertFalse(criterion.name.isEmpty)
                    XCTAssertFalse(criterion.shortPrompt.isEmpty)
                    XCTAssertFalse(criterion.plainExplanation.isEmpty)
                    XCTAssertFalse(criterion.notToOverthink.isEmpty)
                    XCTAssertEqual(criterion.reflectionQuestions.count, 3)

                    for band in VibeBand.allCases {
                        XCTAssertFalse(criterion.vibeCopy(for: band).title.isEmpty)
                    }
                    for score in 1...10 {
                        XCTAssertFalse(criterion.anchor(for: score).isEmpty)
                    }

                    let allStrings = [
                        criterion.name,
                        criterion.shortPrompt,
                        criterion.plainExplanation,
                        criterion.notToOverthink,
                    ]
                        + criterion.reflectionQuestions
                        + VibeBand.allCases.flatMap { [criterion.vibeCopy(for: $0).title, criterion.vibeCopy(for: $0).subtitle] }
                        + (1...10).map { criterion.anchor(for: $0) }

                    for text in allStrings {
                        XCTAssertFalse(text.contains("—"), "\(plugin.id).\(variant.id).\(criterion.id) contains em-dash: \(text)")
                        XCTAssertFalse(text.contains("*"), "\(plugin.id).\(variant.id).\(criterion.id) contains raw asterisk: \(text)")
                    }
                }
            }
        }
    }

    func testRatingEngineMatchesBookOrbitForSevenAndHandlesSixCriteria() {
        let books = BooksModulePlugin()
        let sevenCriteria = books.criteria(for: CawpileVariant.fiction.rawValue)
        let sevenCases: [(sum: Int, score: Double, stars: Double)] = [
            (7, 1.0, 0.5),
            (10, 1.4, 0.5),
            (11, 1.6, 1.0),
            (18, 2.6, 1.5),
            (35, 5.0, 2.5),
            (45, 6.4, 3.0),
            (46, 6.6, 3.5),
            (49, 7.0, 3.5),
            (59, 8.4, 4.0),
            (60, 8.6, 4.5),
            (63, 9.0, 4.5),
            (66, 9.4, 4.5),
            (67, 9.6, 5.0),
            (70, 10.0, 5.0),
        ]
        for testCase in sevenCases {
            let map = criteriaScores(for: sevenCriteria, summing: testCase.sum)
            let score = RatingEngine.score(for: map, criteria: sevenCriteria)
            let stars = RatingEngine.stars(for: score)
            XCTAssertEqual(score, testCase.score, accuracy: 0.001)
            XCTAssertEqual(stars, testCase.stars, accuracy: 0.001)
        }

        let movies = MoviesModulePlugin()
        let movieCriteria = movies.criteria(for: "narrative")
        XCTAssertEqual(movieCriteria.count, 7)
        for testCase in sevenCases {
            let map = criteriaScores(for: movieCriteria, summing: testCase.sum)
            let score = RatingEngine.score(for: map, criteria: movieCriteria)
            let stars = RatingEngine.stars(for: score)
            XCTAssertEqual(score, testCase.score, accuracy: 0.001)
            XCTAssertEqual(stars, testCase.stars, accuracy: 0.001)
        }
    }

    func testLocalModuleStoreAndDraftStoreIsolation() throws {
        let dir = try makeTempDirectory()
        defer { try? FileManager.default.removeItem(at: dir) }

        let itemStore = LocalModuleStore(directoryURL: dir)
        let draftStore = ModuleDraftStore(directoryURL: dir)

        let movies = MoviesModulePlugin().sampleItems()
        let games = VideoGamesModulePlugin().sampleItems()
        itemStore.saveItems(movies, for: MoviesModulePlugin.moduleID)
        itemStore.saveItems(games, for: VideoGamesModulePlugin.moduleID)

        XCTAssertEqual(itemStore.loadItems(for: MoviesModulePlugin.moduleID)?.count, movies.count)
        XCTAssertEqual(itemStore.loadItems(for: VideoGamesModulePlugin.moduleID)?.count, games.count)

        let movieDraft = MoviesModulePlugin().initialSeedDraft()!
        let gameDraft = VideoGamesModulePlugin().initialSeedDraft()!
        draftStore.save(movieDraft)
        draftStore.save(gameDraft)

        XCTAssertEqual(draftStore.loadAll().count, 2)
        draftStore.remove(moduleID: movieDraft.moduleID, itemID: movieDraft.itemID)
        XCTAssertEqual(draftStore.loadAll().count, 1)
        XCTAssertNotNil(draftStore.loadAll()[gameDraft.id])
    }

    @MainActor
    func testAppStateTogglePersistenceAndEndToEndLocalFlow() async throws {
        let dir = try makeTempDirectory()
        let (defaults, suite) = makeIsolatedDefaults()
        defer {
            try? FileManager.default.removeItem(at: dir)
            defaults.removePersistentDomain(forName: suite)
        }

        final class MemoryKeychain: SecretStoring, @unchecked Sendable {
            private let lock = NSLock()
            private var store: [String: String] = [:]
            func save(_ value: String, forKey key: String) throws {
                lock.lock(); defer { lock.unlock() }
                store[key] = value
            }
            func load(forKey key: String) -> String? {
                lock.lock(); defer { lock.unlock() }
                return store[key]
            }
            func delete(forKey key: String) {
                lock.lock(); defer { lock.unlock() }
                store.removeValue(forKey: key)
            }
        }

        let localStore = LocalModuleStore(directoryURL: dir)
        let state = AppState(
            keychain: MemoryKeychain(),
            draftStore: DraftStore(directoryURL: dir),
            localModuleStore: localStore,
            moduleDraftStore: ModuleDraftStore(directoryURL: dir),
            defaults: defaults
        )

        // Default is books-only
        XCTAssertEqual(state.enabledModuleIDs, ["books"])
        XCTAssertEqual(state.activeModuleID, "books")
        XCTAssertFalse(state.canDisableModule("books"))
        XCTAssertFalse(state.setModuleEnabled("books", enabled: false))

        // Enable movies and games
        XCTAssertTrue(state.setModuleEnabled("movies", enabled: true))
        XCTAssertTrue(state.setModuleEnabled("games", enabled: true))
        XCTAssertEqual(state.enabledModuleIDs, ["books", "movies", "games"])
        XCTAssertTrue(state.canDisableModule("books"))

        // Switch to movies and disable it -> auto-switches to fallback
        state.selectModule("movies")
        XCTAssertEqual(state.activeModuleID, "movies")
        XCTAssertTrue(state.setModuleEnabled("movies", enabled: false))
        XCTAssertEqual(state.activeModuleID, "books")

        // Re-enable movies and add + draft + rate + remove a movie
        XCTAssertTrue(state.setModuleEnabled("movies", enabled: true))
        state.selectModule("movies")
        let added = state.addLocalItem(to: "movies", title: "Midnight Tram", subtitle: "A. Rivera", detail: "2027, 108 min")
        XCTAssertEqual(added.displayTitle, "Midnight Tram")
        XCTAssertTrue(state.activeItems.contains(where: { $0.id == added.id }))

        state.saveDraft(for: added, variantID: "narrative", scores: ["c": 8, "a": 9, "w": 8], currentCriterionID: "p")
        XCTAssertNotNil(state.draft(for: added))

        let fullScores: [String: Int] = ["c": 8, "a": 9, "w": 8, "p": 9, "i": 9, "l": 8, "e": 9]
        try await state.saveRating(for: added, variantID: "narrative", scores: fullScores)
        XCTAssertNil(state.draft(for: added))

        let ratedItem = state.items(for: "movies").first(where: { $0.id == added.id })
        XCTAssertEqual(ratedItem?.rating?.score, 8.6)
        XCTAssertEqual(ratedItem?.rating?.stars, 4.5)

        if let ratedItem {
            try await state.removeRating(for: ratedItem)
            let cleared = state.items(for: "movies").first(where: { $0.id == added.id })
            XCTAssertNil(cleared?.rating)
            XCTAssertTrue(cleared?.isUnrated == true)
        }

        // Persistence check with a fresh AppState instance
        localStore.flush()
        let reloaded = AppState(
            keychain: MemoryKeychain(),
            draftStore: DraftStore(directoryURL: dir),
            localModuleStore: LocalModuleStore(directoryURL: dir),
            moduleDraftStore: ModuleDraftStore(directoryURL: dir),
            defaults: defaults
        )
        XCTAssertEqual(reloaded.enabledModuleIDs, ["books", "movies", "games"])
        XCTAssertEqual(reloaded.activeModuleID, "movies")
        XCTAssertTrue(reloaded.items(for: "movies").contains(where: { $0.id == added.id }))
    }
}

import XCTest
@testable import OrbitPILE

final class RefractClientTests: XCTestCase {
    private final class RefractMockProtocol: URLProtocol, @unchecked Sendable {
        static let lock = NSLock()
        nonisolated(unsafe) static var handler: ((URLRequest) throws -> (HTTPURLResponse, Data))?

        override class func canInit(with request: URLRequest) -> Bool { true }
        override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

        override func startLoading() {
            Self.lock.lock()
            let current = Self.handler
            Self.lock.unlock()
            guard let current else {
                client?.urlProtocol(self, didFailWithError: URLError(.badURL))
                return
            }
            do {
                let (response, data) = try current(request)
                client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
                client?.urlProtocol(self, didLoad: data)
                client?.urlProtocolDidFinishLoading(self)
            } catch {
                client?.urlProtocol(self, didFailWithError: error)
            }
        }

        override func stopLoading() {}
    }

    private func makeSession() -> URLSession {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [RefractMockProtocol.self]
        return URLSession(configuration: config)
    }

    private func readBody(_ request: URLRequest) -> Data? {
        if let body = request.httpBody { return body }
        guard let stream = request.httpBodyStream else { return nil }
        stream.open()
        defer { stream.close() }
        var data = Data()
        let buf = UnsafeMutablePointer<UInt8>.allocate(capacity: 1024)
        defer { buf.deallocate() }
        while stream.hasBytesAvailable {
            let n = stream.read(buf, maxLength: 1024)
            if n > 0 { data.append(buf, count: n) } else { break }
        }
        return data
    }

    func testStarToRefractValueConversions() {
        XCTAssertEqual(RatingEngine.refractValue(forStars: 0.5), 1)
        XCTAssertEqual(RatingEngine.refractValue(forStars: 3.5), 7)
        XCTAssertEqual(RatingEngine.refractValue(forStars: 4.5), 9)
        XCTAssertEqual(RatingEngine.refractValue(forStars: 5.0), 10)
        XCTAssertEqual(RatingEngine.stars(fromRefractValue: 7), 3.5)
        XCTAssertEqual(RatingEngine.stars(fromRefractValue: 10), 5.0)
    }

    func testTestConnectionSendsBearerHeaderAndDecodesScopes() async throws {
        RefractMockProtocol.handler = { req in
            XCTAssertEqual(req.url?.path, "/v1/me")
            XCTAssertEqual(req.value(forHTTPHeaderField: "Authorization"), "Bearer rfk_test_123")
            let body = """
            {
              "id": "mem_1",
              "username": "duccio",
              "display_name": "Duccio",
              "avatar_url": null,
              "credential": { "scopes": ["profile:read", "library:read", "ratings:read", "ratings:write"] }
            }
            """.data(using: .utf8)!
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, body)
        }

        let client = RefractClient(apiKey: "rfk_test_123", session: makeSession())
        let member = try await client.testConnection()
        XCTAssertEqual(member.username, "duccio")
        XCTAssertEqual(member.credential?.scopes.contains("ratings:write"), true)
    }

    func testFetchMoviesAndGamesMergeLocalBreakdownsAndSubmitPutDelete() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("orbitpile-refract-tests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let breakdownStore = LocalBreakdownStore(directoryURL: dir)
        let savedMovieRating = ModuleRating(
            moduleID: "movies",
            variantID: "narrative",
            scores: ["c": 8, "a": 9, "w": 8, "p": 9, "i": 9, "l": 8, "e": 9],
            score: 8.6,
            stars: 4.5
        )
        breakdownStore.save(savedMovieRating, moduleID: "movies", refractID: "mov-1")

        var lastPutPayload: [String: Int]?
        var deletedPath: String?

        RefractMockProtocol.handler = { req in
            let path = req.url?.path ?? ""
            let method = req.httpMethod ?? "GET"
            let ok: (String) -> (HTTPURLResponse, Data) = { json in
                (HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!, Data(json.utf8))
            }

            if method == "GET" && path == "/v1/library" {
                return ok("""
                {
                  "data": [{
                    "type": "movie", "is_anime": false,
                    "ids": { "refract": "mov-1", "tmdb": 100, "imdb": "tt123", "tvdb": null },
                    "title": "Dusk Runner", "original_title": "Dusk Runner", "year": 2026,
                    "status": "completed", "updated_at": "2026-12-20T00:00:00Z"
                  }],
                  "next_cursor": null, "has_more": false
                }
                """)
            }
            if method == "GET" && path == "/v1/history/movies" {
                return ok("""
                {
                  "data": [{
                    "id": "play-1", "kind": "first_watch",
                    "movie": { "type": "movie", "is_anime": false, "ids": { "refract": "mov-1", "tmdb": 100, "imdb": "tt123", "tvdb": null }, "title": "Dusk Runner", "original_title": "Dusk Runner", "year": 2026 },
                    "watched_at": { "local": "2026-12-22T20:00:00+00:00", "tz": "UTC" }
                  }],
                  "next_cursor": null, "has_more": false
                }
                """)
            }
            if method == "GET" && path == "/v1/ratings" {
                return ok("""
                {
                  "data": [{
                    "target": "movie", "value": 9,
                    "work": { "type": "movie", "is_anime": false, "ids": { "refract": "mov-1", "tmdb": 100, "imdb": "tt123", "tvdb": null }, "title": "Dusk Runner", "original_title": "Dusk Runner", "year": 2026 },
                    "completed_on": null
                  }],
                  "next_cursor": null, "has_more": false
                }
                """)
            }
            if method == "GET" && path == "/v1/games/library" {
                return ok("""
                {
                  "data": [{
                    "type": "game",
                    "ids": { "refract": "gam-1", "rmdb": "rm-1" },
                    "title": "Skyline Drift", "original_title": "Skyline Drift", "year": 2025,
                    "status": "completed", "rating": null, "last_played_at": "2026-12-28T00:00:00Z",
                    "play": { "playtime_minutes": 1080, "progress_percent": 100, "platforms": [{ "name": "PC (Microsoft Windows)", "abbreviation": "PC" }], "finished_on": { "local": "2026-12-28", "tz": null } }
                  }],
                  "next_cursor": null, "has_more": false
                }
                """)
            }
            if method == "GET" && path == "/v1/ratings/games" {
                return ok(#"{"data":[],"next_cursor":null,"has_more":false}"#)
            }
            if method == "PUT" && path == "/v1/ratings/games/gam-1" {
                if let body = self.readBody(req) {
                    lastPutPayload = try JSONDecoder().decode([String: Int].self, from: body)
                }
                return ok(#"{"game":{"type":"game","ids":{"refract":"gam-1","rmdb":"rm-1"},"title":"Skyline Drift","original_title":"Skyline Drift","year":2025},"value":9,"completed_on":null,"rated_at":"2026-12-28T00:00:00Z","updated_at":"2026-12-28T00:00:00Z"}"#)
            }
            if method == "DELETE" && path == "/v1/ratings/movies/mov-1" {
                deletedPath = path
                return (HTTPURLResponse(url: req.url!, statusCode: 204, httpVersion: nil, headerFields: nil)!, Data())
            }
            XCTFail("Unexpected request: \(method) \(path)")
            return (HTTPURLResponse(url: req.url!, statusCode: 404, httpVersion: nil, headerFields: nil)!, Data())
        }

        let client = RefractClient(apiKey: "rfk_test_123", session: makeSession())
        let movieConnector = RefractServiceConnector(client: client, moduleID: "movies", breakdownStore: breakdownStore)
        let gameConnector = RefractServiceConnector(client: client, moduleID: "games", breakdownStore: breakdownStore)

        let movies = try await movieConnector.fetchItems()
        XCTAssertEqual(movies.count, 1)
        XCTAssertEqual(movies[0].title, "Dusk Runner")
        XCTAssertEqual(movies[0].existingStars, 4.5)
        XCTAssertEqual(movies[0].completedOn, "2026-12-22")
        XCTAssertEqual(movies[0].rating?.score, 8.6)
        XCTAssertEqual(movies[0].coverImageURL, "https://images.metahub.space/poster/medium/tt123/img")

        let games = try await gameConnector.fetchItems()
        XCTAssertEqual(games.count, 1)
        XCTAssertEqual(games[0].title, "Skyline Drift")
        XCTAssertTrue(games[0].isUnrated)
        XCTAssertEqual(games[0].metadataChips, ["18 hr", "PC", "2025"])

        let updatedGame = try await gameConnector.submitRating(for: games[0], rating: savedMovieRating)
        XCTAssertEqual(lastPutPayload, ["value": 9])
        XCTAssertEqual(updatedGame.existingStars, 4.5)

        let clearedMovie = try await movieConnector.removeRating(for: movies[0])
        XCTAssertEqual(deletedPath, "/v1/ratings/movies/mov-1")
        XCTAssertNil(clearedMovie.rating)
        XCTAssertNil(clearedMovie.existingStars)
    }

    func testFetchRecentlyPlayedGamesPaginatesFiltersBacklogAndSortsByLastPlayed() async throws {
        var sawStatusFilter = false
        var requestedCursors: [String?] = []

        RefractMockProtocol.handler = { req in
            let path = req.url?.path ?? ""
            let components = URLComponents(url: req.url!, resolvingAgainstBaseURL: false)
            let ok: (String) -> (HTTPURLResponse, Data) = { json in
                (HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!, Data(json.utf8))
            }

            if path == "/v1/games/library" {
                let items = components?.queryItems ?? []
                if items.contains(where: { $0.name == "status" }) {
                    sawStatusFilter = true
                }
                let cursor = items.first(where: { $0.name == "cursor" })?.value
                requestedCursors.append(cursor)

                if cursor == nil {
                    return ok("""
                    {
                      "data": [
                        {
                          "type": "game",
                          "ids": { "refract": "gam-planned", "rmdb": "rm-p" },
                          "title": "Backlog Quest", "original_title": "Backlog Quest", "year": 2026,
                          "status": "planned", "rating": null, "last_played_at": null, "updated_at": "2026-12-30T00:00:00Z",
                          "play": null
                        },
                        {
                          "type": "game",
                          "ids": { "refract": "gam-older", "rmdb": "rm-o" },
                          "title": "Cozy Harbor", "original_title": "Cozy Harbor", "year": 2024,
                          "status": "on_hold", "rating": null, "last_played_at": "2026-12-10T18:00:00Z", "updated_at": "2026-12-10T18:00:00Z",
                          "play": { "playtime_minutes": 180, "progress_percent": 30, "platforms": [{ "name": "Switch", "abbreviation": "NSW" }], "finished_on": null, "updated_at": "2026-12-10T18:00:00Z" }
                        }
                      ],
                      "next_cursor": "page2",
                      "has_more": true
                    }
                    """)
                }
                return ok("""
                {
                  "data": [
                    {
                      "type": "game",
                      "ids": { "refract": "gam-newest", "rmdb": "rm-n" },
                      "title": "Starfield Echo", "original_title": "Starfield Echo", "year": 2026,
                      "status": "in_progress", "rating": null, "last_played_at": "2026-12-29T22:00:00Z", "updated_at": "2026-12-20T00:00:00Z",
                      "play": { "playtime_minutes": 900, "progress_percent": 55, "platforms": [{ "name": "PC", "abbreviation": "PC" }], "finished_on": null, "updated_at": "2026-12-29T22:00:00Z" }
                    }
                  ],
                  "next_cursor": null,
                  "has_more": false
                }
                """)
            }
            if path == "/v1/ratings/games" {
                return ok(#"{"data":[],"next_cursor":null,"has_more":false}"#)
            }
            XCTFail("Unexpected request: \(path)")
            return (HTTPURLResponse(url: req.url!, statusCode: 404, httpVersion: nil, headerFields: nil)!, Data())
        }

        let client = RefractClient(apiKey: "rfk_test_123", session: makeSession())
        let games = try await client.fetchRecentlyPlayedGames()

        XCTAssertFalse(sawStatusFilter, "games library query should not filter by status=completed")
        XCTAssertEqual(requestedCursors, [nil, "page2"])
        XCTAssertEqual(games.map(\.refractID), ["gam-newest", "gam-older"])
        XCTAssertEqual(games[0].demoCoverStyle?.badgeText, "Playing")
        XCTAssertEqual(games[0].completedOn, "2026-12-29")
        XCTAssertEqual(games[1].demoCoverStyle?.badgeText, "On Hold")
    }

    @MainActor
    func testLiveLibraryCacheAndRefractSelectionDoesNotResetToDemo() {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("orbitpile-cache-tests-\(UUID().uuidString)", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let cache = LiveLibraryCache(directoryURL: dir, ttlSeconds: 900)
        let now = Date()
        let book = ReadingHistoryItem(id: 1, bookId: 10, title: "Cached Book", authors: ["Author A"])
        cache.saveBookOrbit(items: [book], baseURL: "https://books.example.com", syncedAt: now)
        let loadedBook = cache.loadBookOrbit(baseURL: "https://books.example.com")
        XCTAssertEqual(loadedBook?.items.map(\.title), ["Cached Book"])
        XCTAssertTrue(cache.isFresh(loadedBook?.syncedAt, now: now.addingTimeInterval(300)))
        XCTAssertFalse(cache.isFresh(loadedBook?.syncedAt, now: now.addingTimeInterval(1200)))

        let movie = MediaItem(id: "refract-movie-1", moduleID: "movies", title: "Live Movie", subtitle: "2026", refractID: "1")
        let game = MediaItem(id: "refract-game-2", moduleID: "games", title: "Live Game", subtitle: "PC", refractID: "2")
        cache.saveRefract(movies: [movie], games: [game], username: "duccio", syncedAt: now)

        final class StubKeychain: SecretStoring, @unchecked Sendable {
            private let lock = NSLock()
            private var values: [String: String] = [:]
            func save(_ value: String, forKey key: String) throws {
                lock.lock(); values[key] = value; lock.unlock()
            }
            func load(forKey key: String) -> String? {
                lock.lock(); defer { lock.unlock() }; return values[key]
            }
            func delete(forKey key: String) {
                lock.lock(); values.removeValue(forKey: key); lock.unlock()
            }
        }

        let suiteName = "orbitpile.cache.test.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let keychain = StubKeychain()
        try? keychain.save("rfk_cached", forKey: KeychainKeys.refractApiKey)
        let connInfo = RefractConnectionInfo(
            baseURLString: "https://getrefract.app",
            username: "duccio",
            displayName: "Duccio",
            scopes: ["profile:read", "library:read", "ratings:read", "ratings:write"]
        )
        defaults.set(try? JSONEncoder().encode(connInfo), forKey: "orbitpile.refractConnectionInfo")
        defaults.set(["books", "movies", "games"], forKey: "orbitpile.enabledModuleIDs")

        let state = AppState(
            keychain: keychain,
            draftStore: DraftStore(directoryURL: dir),
            localModuleStore: LocalModuleStore(directoryURL: dir),
            moduleDraftStore: ModuleDraftStore(directoryURL: dir),
            breakdownStore: LocalBreakdownStore(directoryURL: dir),
            liveCache: cache,
            defaults: defaults
        )

        XCTAssertEqual(state.items(for: "movies").map(\.id), ["refract-movie-1"])
        XCTAssertEqual(state.items(for: "games").map(\.id), ["refract-game-2"])
        state.selectModule("movies")
        XCTAssertEqual(state.items(for: "movies").map(\.id), ["refract-movie-1"])
        state.selectModule("games")
        XCTAssertEqual(state.items(for: "games").map(\.id), ["refract-game-2"])
    }

    func testCancelledRequestThrowsCancellationErrorAndMoviesPaginate() async throws {
        RefractMockProtocol.handler = { _ in
            throw URLError(.cancelled)
        }
        let cancelledClient = RefractClient(apiKey: "rfk_test_123", session: makeSession())
        do {
            _ = try await cancelledClient.testConnection()
            XCTFail("Expected CancellationError")
        } catch is CancellationError {
            // Expected
        } catch {
            XCTFail("Expected CancellationError, got \(error)")
        }

        var movieCursors: [String?] = []
        RefractMockProtocol.handler = { req in
            let path = req.url?.path ?? ""
            let components = URLComponents(url: req.url!, resolvingAgainstBaseURL: false)
            let ok: (String) -> (HTTPURLResponse, Data) = { json in
                (HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!, Data(json.utf8))
            }
            if path == "/v1/library" {
                let cursor = components?.queryItems?.first(where: { $0.name == "cursor" })?.value
                movieCursors.append(cursor)
                if cursor == nil {
                    return ok("""
                    {
                      "data": [{ "type": "movie", "is_anime": false, "ids": { "refract": "m1", "tmdb": 1, "imdb": "tt001", "tvdb": null }, "title": "First", "original_title": "First", "year": 2025, "status": "completed", "updated_at": "2026-12-01T00:00:00Z" }],
                      "next_cursor": "mov-p2",
                      "has_more": true
                    }
                    """)
                }
                return ok("""
                {
                  "data": [{ "type": "movie", "is_anime": false, "ids": { "refract": "m2", "tmdb": 2, "imdb": "tt002", "tvdb": null }, "title": "Second", "original_title": "Second", "year": 2026, "status": "completed", "updated_at": "2026-12-02T00:00:00Z" }],
                  "next_cursor": null,
                  "has_more": false
                }
                """)
            }
            return ok(#"{"data":[],"next_cursor":null,"has_more":false}"#)
        }

        let pagedClient = RefractClient(apiKey: "rfk_test_123", session: makeSession())
        let movies = try await pagedClient.fetchCompletedMovies()
        XCTAssertEqual(movieCursors, [nil, "mov-p2"])
        XCTAssertEqual(movies.map(\.refractID), ["m2", "m1"])
        XCTAssertEqual(MediaDateFormat.shortLabel(from: "2025-09-12"), "Sep 12, 2025")
    }

    func testChangesHeadReturnsFalseOn304AndETagOn200() async throws {
        var sawIfNoneMatch: String?
        RefractMockProtocol.handler = { req in
            XCTAssertEqual(req.url?.path, "/v1/changes/head")
            sawIfNoneMatch = req.value(forHTTPHeaderField: "If-None-Match")
            if sawIfNoneMatch == #"W/"cursor-abc""# {
                let resp = HTTPURLResponse(url: req.url!, statusCode: 304, httpVersion: nil, headerFields: ["ETag": #"W/"cursor-abc""#])!
                return (resp, Data())
            }
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: ["ETag": #"W/"cursor-def""#])!
            return (resp, Data(#"{"cursor":"cursor-def"}"#.utf8))
        }

        let client = RefractClient(apiKey: "rfk_test_123", session: makeSession())
        let first = try await client.checkChangesHead(etag: nil)
        XCTAssertTrue(first.changed)
        XCTAssertEqual(first.etag, #"W/"cursor-def""#)

        let second = try await client.checkChangesHead(etag: #"W/"cursor-abc""#)
        XCTAssertEqual(sawIfNoneMatch, #"W/"cursor-abc""#)
        XCTAssertFalse(second.changed)
        XCTAssertEqual(second.etag, #"W/"cursor-abc""#)
    }

    func testDraftStoreAndLiveCachePersistAcrossInstances() {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("orbitpile-store-io-\(UUID().uuidString)", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let store = DraftStore(directoryURL: dir)
        let draft = CawpileDraft(
            attemptId: 99,
            bookId: 5,
            bookTitle: "Async Draft",
            variant: .fiction,
            scores: [.c: 8],
            currentSlot: .a,
            updatedAt: Date()
        )
        store.save(draft)
        XCTAssertEqual(store.draft(for: 99)?.bookTitle, "Async Draft")
        store.flush()

        let reloadedDrafts = DraftStore(directoryURL: dir)
        XCTAssertEqual(reloadedDrafts.draft(for: 99)?.scores[.c], 8)

        let cache = LiveLibraryCache(directoryURL: dir)
        let movie = MediaItem(id: "refract-movie-9", moduleID: "movies", title: "Cached Film", subtitle: "2026", refractID: "9")
        cache.saveRefract(movies: [movie], games: [], username: "duccio", etag: #"W/"e1""#)
        XCTAssertEqual(cache.loadRefract()?.etag, #"W/"e1""#)
        cache.flush()

        let reloadedCache = LiveLibraryCache(directoryURL: dir)
        XCTAssertEqual(reloadedCache.loadRefract()?.movies.map(\.id), ["refract-movie-9"])
        XCTAssertEqual(reloadedCache.loadRefract()?.etag, #"W/"e1""#)
    }

    func testMediaArtworkDownsamplingCapsPixelDimensions() {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 800, height: 1200), format: format)
        let jpeg = renderer.jpegData(withCompressionQuality: 0.7) { ctx in
            UIColor.systemBlue.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 800, height: 1200))
        }
        let downsampled = MediaArtworkLoader.decodeDownsampledImage(from: jpeg, maxPixelSize: 360)
        XCTAssertNotNil(downsampled?.cgImage)
        if let cg = downsampled?.cgImage {
            XCTAssertLessThanOrEqual(max(cg.width, cg.height), 360)
        }
    }

    func testProblemErrors401And403() async {
        RefractMockProtocol.handler = { req in
            let resp = HTTPURLResponse(url: req.url!, statusCode: 403, httpVersion: nil, headerFields: nil)!
            let body = #"{"type":"https://getrefract.app/developers/errors/missing-scope","title":"Missing scope","status":403,"code":"MISSING_SCOPE","detail":"ratings:write"}"#
            return (resp, Data(body.utf8))
        }
        let client = RefractClient(apiKey: "rfk_readonly", session: makeSession())
        do {
            try await client.rateMovie(refractID: "mov-1", value: 8)
            XCTFail("Expected missingScope error")
        } catch let error as RefractError {
            XCTAssertEqual(error, .missingScope("ratings:write"))
        } catch {
            XCTFail("Unexpected error: \(error)")
        }

        RefractMockProtocol.handler = { req in
            let resp = HTTPURLResponse(url: req.url!, statusCode: 401, httpVersion: nil, headerFields: nil)!
            return (resp, Data(#"{"title":"Unauthorized","status":401,"code":"INVALID_TOKEN"}"#.utf8))
        }
        do {
            _ = try await client.testConnection()
            XCTFail("Expected unauthorized error")
        } catch let error as RefractError {
            XCTAssertEqual(error, .unauthorized)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
}

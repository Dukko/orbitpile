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

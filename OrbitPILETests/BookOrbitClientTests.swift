import XCTest
@testable import OrbitPILE

private final class StubURLProtocol: URLProtocol, @unchecked Sendable {
    nonisolated(unsafe) static var handler: ((URLRequest) throws -> (HTTPURLResponse, Data))?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let handler = Self.handler else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }
        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

final class BookOrbitClientTests: XCTestCase {
    private func makeStubSession() -> URLSession {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubURLProtocol.self]
        return URLSession(configuration: config)
    }

    override func tearDown() {
        StubURLProtocol.handler = nil
        super.tearDown()
    }

    func testNormalizeBaseURL() throws {
        XCTAssertEqual(
            try BookOrbitClient.normalizeBaseURL("https://books.example.com/").absoluteString,
            "https://books.example.com"
        )
        XCTAssertEqual(
            try BookOrbitClient.normalizeBaseURL("http://192.168.1.20:3000/api/v1/").absoluteString,
            "http://192.168.1.20:3000"
        )
        XCTAssertEqual(
            try BookOrbitClient.normalizeBaseURL("books.home.local").absoluteString,
            "https://books.home.local"
        )
        XCTAssertThrowsError(try BookOrbitClient.normalizeBaseURL("   "))
    }

    func testFetchReadingHistoryUsesApiKeyHeaderAndDecodesCawpile() async throws {
        let url = URL(string: "https://books.example.com")!
        let client = BookOrbitClient(
            config: BookOrbitServerConfig(baseURL: url, authMethod: .apiKey("bo_test_key_123")),
            session: makeStubSession()
        )

        var capturedHeader: String?
        StubURLProtocol.handler = { req in
            capturedHeader = req.value(forHTTPHeaderField: "X-API-Key")
            let json = """
            {
              "items": [
                {
                  "id": 42,
                  "bookId": 100,
                  "title": "Dune",
                  "authors": ["Frank Herbert"],
                  "outcome": "completed",
                  "rating": 4,
                  "ratingExact": null,
                  "cawpile": {
                    "variant": "fiction",
                    "scores": { "c": 9, "a": 10, "w": 8, "p": 8, "i": 9, "l": 8, "e": 9 },
                    "score": 8.7
                  }
                }
              ],
              "offset": 0,
              "limit": 100,
              "total": 1
            }
            """
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(json.utf8))
        }

        let page = try await client.fetchReadingHistory()
        XCTAssertEqual(capturedHeader, "bo_test_key_123")
        XCTAssertEqual(page.items.count, 1)
        XCTAssertEqual(page.items[0].displayTitle, "Dune")
        XCTAssertEqual(page.items[0].cawpile?.score, 8.7)
        XCTAssertEqual(page.items[0].cawpile?.variant, .fiction)
    }

    func testSaveCawpileSendsExactPayloadAndBearerHeader() async throws {
        let url = URL(string: "https://books.example.com")!
        let client = BookOrbitClient(
            config: BookOrbitServerConfig(baseURL: url, authMethod: .bearer(accessToken: "jwt-abc", refreshToken: nil)),
            session: makeStubSession()
        )

        var capturedAuth: String?
        var capturedMethod: String?
        var capturedPath: String?
        var capturedBody: [String: Any]?

        StubURLProtocol.handler = { req in
            capturedAuth = req.value(forHTTPHeaderField: "Authorization")
            capturedMethod = req.httpMethod
            capturedPath = req.url?.path
            if let bodyStream = req.httpBodyStream {
                bodyStream.open()
                defer { bodyStream.close() }
                var data = Data()
                var buffer = [UInt8](repeating: 0, count: 1024)
                while bodyStream.hasBytesAvailable {
                    let count = bodyStream.read(&buffer, maxLength: buffer.count)
                    if count > 0 { data.append(buffer, count: count) } else { break }
                }
                capturedBody = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            } else if let data = req.httpBody {
                capturedBody = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            }

            let responseJSON = """
            {
              "rating": 4,
              "ratingExact": null,
              "bookRatingChanged": true,
              "cawpile": {
                "variant": "nonfiction",
                "scores": { "c": 8, "a": 8, "w": 8, "p": 8, "i": 8, "l": 8, "e": 8 },
                "score": 8.0
              }
            }
            """
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(responseJSON.utf8))
        }

        let payload = SaveCawpileRequest(
            variant: .nonfiction,
            scores: CawpileScores(c: 8, a: 8, w: 8, p: 8, i: 8, l: 8, e: 8)
        )
        let res = try await client.saveCawpile(attemptId: 55, bookId: 99, request: payload)
        XCTAssertEqual(capturedAuth, "Bearer jwt-abc")
        XCTAssertEqual(capturedMethod, "PUT")
        XCTAssertEqual(capturedPath, "/api/v1/reading-history/55/cawpile")
        XCTAssertEqual(capturedBody?["variant"] as? String, "nonfiction")
        XCTAssertEqual(res.cawpile?.score, 8.0)
    }

    func testReadOnlyApiKeyAndUnauthorizedErrors() async {
        let url = URL(string: "https://books.example.com")!
        let client = BookOrbitClient(
            config: BookOrbitServerConfig(baseURL: url, authMethod: .apiKey("ro_key")),
            session: makeStubSession()
        )

        StubURLProtocol.handler = { req in
            let body = #"{"message":"This API key is read-only","errorCode":"API_KEY_READ_ONLY"}"#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 403, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }

        do {
            _ = try await client.saveCawpile(
                attemptId: 1,
                bookId: 1,
                request: SaveCawpileRequest(variant: .fiction, scores: CawpileScores(c: 5, a: 5, w: 5, p: 5, i: 5, l: 5, e: 5))
            )
            XCTFail("Expected readOnlyApiKey error")
        } catch let error as BookOrbitError {
            XCTAssertEqual(error, .readOnlyApiKey)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }

        StubURLProtocol.handler = { req in
            let resp = HTTPURLResponse(url: req.url!, statusCode: 401, httpVersion: nil, headerFields: nil)!
            return (resp, Data(#"{"message":"Unauthorized"}"#.utf8))
        }

        do {
            _ = try await client.fetchReadingHistory()
            XCTFail("Expected unauthorized error")
        } catch let error as BookOrbitError {
            XCTAssertEqual(error, .unauthorized)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
}

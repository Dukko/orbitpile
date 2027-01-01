import Foundation

enum BookOrbitAuthMethod: Equatable, Sendable {
    case apiKey(String)
    case bearer(accessToken: String, refreshToken: String?)

    func apply(to request: inout URLRequest) {
        switch self {
        case .apiKey(let key):
            request.setValue(key, forHTTPHeaderField: "X-API-Key")
        case .bearer(let accessToken, _):
            request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        }
    }
}

struct BookOrbitServerConfig: Equatable, Sendable {
    let baseURL: URL
    let authMethod: BookOrbitAuthMethod
}

enum BookOrbitError: LocalizedError, Equatable, Sendable {
    case invalidURL
    case unauthorized
    case readOnlyApiKey
    case cawpileNotSupported
    case ratingLocked
    case networkError(String)
    case serverError(Int, String)
    case decodingError(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "That doesn't look like a valid BookOrbit URL. Try something like https://books.example.com."
        case .unauthorized:
            return "BookOrbit rejected those credentials. Double-check your API key or sign in again."
        case .readOnlyApiKey:
            return "This API key is read-only. Create a Read & Write key in BookOrbit settings so OrbitPILE can save CAWPILE ratings."
        case .cawpileNotSupported:
            return "Your BookOrbit server doesn't advertise the cawpile-ratings feature yet. Update BookOrbit to save CAWPILE scores."
        case .ratingLocked:
            return "This book's rating is locked in BookOrbit metadata. Unlock it in BookOrbit to update the book rating."
        case .networkError(let message):
            return "Could not reach BookOrbit: \(message)"
        case .serverError(let code, let message):
            return message.isEmpty ? "BookOrbit returned HTTP \(code)." : "BookOrbit returned HTTP \(code): \(message)"
        case .decodingError(let message):
            return "Couldn't read BookOrbit's response: \(message)"
        }
    }
}

private struct ApiErrorBody: Decodable {
    let message: String?
    let errorCode: String?
}

final class BookOrbitClient: @unchecked Sendable {
    let config: BookOrbitServerConfig
    private let session: URLSession
    private let decoder: JSONDecoder
    private let encoder: JSONEncoder

    init(config: BookOrbitServerConfig, session: URLSession = .shared) {
        self.config = config
        self.session = session
        self.decoder = JSONDecoder()
        self.encoder = JSONEncoder()
    }

    static func normalizeBaseURL(_ raw: String) throws -> URL {
        var trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw BookOrbitError.invalidURL }

        if !trimmed.contains("://") {
            trimmed = "https://\(trimmed)"
        }

        while trimmed.hasSuffix("/") {
            trimmed.removeLast()
        }

        if trimmed.lowercased().hasSuffix("/api/v1") {
            trimmed = String(trimmed.dropLast("/api/v1".count))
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
            throw BookOrbitError.invalidURL
        }
        return url
    }

    static func login(
        baseURL: URL,
        username: String,
        password: String,
        session: URLSession = .shared
    ) async throws -> AuthLoginResponse {
        let url = baseURL.appendingPathComponent("api/v1/auth/login")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(AuthLoginRequest(username: username, password: password))

        let (data, response) = try await perform(request, using: session)
        try validate(response: response, data: data)
        do {
            return try JSONDecoder().decode(AuthLoginResponse.self, from: data)
        } catch {
            throw BookOrbitError.decodingError(error.localizedDescription)
        }
    }

    func fetchAppInfo() async throws -> AppInfoResponse {
        let request = makeRequest(path: "api/v1/app-info", method: "GET")
        return try await send(request, as: AppInfoResponse.self)
    }

    func testConnection() async throws -> AppInfoResponse {
        let info = try await fetchAppInfo()
        _ = try await fetchReadingHistory(offset: 0, limit: 1)
        return info
    }

    func fetchReadingHistory(offset: Int = 0, limit: Int = 100, search: String? = nil) async throws -> ReadingHistoryPage {
        var components = URLComponents(
            url: config.baseURL.appendingPathComponent("api/v1/reading-history"),
            resolvingAgainstBaseURL: false
        )!
        var queryItems = [
            URLQueryItem(name: "outcomes", value: "completed"),
            URLQueryItem(name: "sort", value: "newest"),
            URLQueryItem(name: "offset", value: String(offset)),
            URLQueryItem(name: "limit", value: String(limit)),
        ]
        if let search, !search.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            queryItems.append(URLQueryItem(name: "search", value: search.trimmingCharacters(in: .whitespacesAndNewlines)))
        }
        components.queryItems = queryItems
        var request = URLRequest(url: components.url!)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        config.authMethod.apply(to: &request)
        return try await send(request, as: ReadingHistoryPage.self)
    }

    func saveCawpile(
        attemptId: Int,
        bookId: Int?,
        request payload: SaveCawpileRequest
    ) async throws -> ReadingHistoryRatingResponse {
        let body = try encoder.encode(payload)
        var req = makeRequest(path: "api/v1/reading-history/\(attemptId)/cawpile", method: "PUT")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = body

        do {
            return try await send(req, as: ReadingHistoryRatingResponse.self)
        } catch let error as BookOrbitError {
            if case .serverError(404, _) = error, let bookId {
                var bookReq = makeRequest(path: "api/v1/books/\(bookId)/cawpile", method: "PUT")
                bookReq.setValue("application/json", forHTTPHeaderField: "Content-Type")
                bookReq.httpBody = body
                let bookDetail = try await send(bookReq, as: BookDetailMinimal.self)
                return ReadingHistoryRatingResponse(
                    rating: bookDetail.rating,
                    ratingExact: bookDetail.ratingExact,
                    bookRatingChanged: true,
                    cawpile: bookDetail.cawpile
                )
            }
            throw error
        }
    }

    func deleteCawpile(attemptId: Int) async throws {
        let req = makeRequest(path: "api/v1/reading-history/\(attemptId)/cawpile", method: "DELETE")
        let (data, response) = try await Self.perform(req, using: session)
        try Self.validate(response: response, data: data)
    }

    func coverRequest(bookId: Int, coverVersion: String?) -> URLRequest? {
        var components = URLComponents(
            url: config.baseURL.appendingPathComponent("api/v1/books/\(bookId)/thumbnail"),
            resolvingAgainstBaseURL: false
        )
        if let coverVersion, !coverVersion.isEmpty {
            components?.queryItems = [URLQueryItem(name: "t", value: coverVersion)]
        }
        guard let url = components?.url else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.cachePolicy = .returnCacheDataElseLoad
        config.authMethod.apply(to: &request)
        return request
    }

    // MARK: - Helpers

    private struct BookDetailMinimal: Decodable {
        let rating: Double?
        let ratingExact: Double?
        let cawpile: CawpileRating?
    }

    private func makeRequest(path: String, method: String) -> URLRequest {
        var request = URLRequest(url: config.baseURL.appendingPathComponent(path))
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        config.authMethod.apply(to: &request)
        return request
    }

    private func send<T: Decodable>(_ request: URLRequest, as type: T.Type) async throws -> T {
        let (data, response) = try await Self.perform(request, using: session)
        try Self.validate(response: response, data: data)
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw BookOrbitError.decodingError(error.localizedDescription)
        }
    }

    private static func perform(_ request: URLRequest, using session: URLSession) async throws -> (Data, HTTPURLResponse) {
        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                throw BookOrbitError.networkError("Unexpected response type.")
            }
            return (data, http)
        } catch let error as BookOrbitError {
            throw error
        } catch is CancellationError {
            throw CancellationError()
        } catch let urlError as URLError where urlError.code == .cancelled {
            throw CancellationError()
        } catch {
            throw BookOrbitError.networkError(error.localizedDescription)
        }
    }

    private static func validate(response: HTTPURLResponse, data: Data) throws {
        guard !(200...299).contains(response.statusCode) else { return }

        let parsed = try? JSONDecoder().decode(ApiErrorBody.self, from: data)
        let message = parsed?.message ?? ""
        let errorCode = parsed?.errorCode

        switch response.statusCode {
        case 401:
            throw BookOrbitError.unauthorized
        case 403:
            if errorCode == "API_KEY_READ_ONLY" || message.lowercased().contains("read-only") {
                throw BookOrbitError.readOnlyApiKey
            }
            throw BookOrbitError.serverError(403, message)
        case 409:
            if message.lowercased().contains("lock") {
                throw BookOrbitError.ratingLocked
            }
            throw BookOrbitError.serverError(409, message)
        default:
            throw BookOrbitError.serverError(response.statusCode, message)
        }
    }
}

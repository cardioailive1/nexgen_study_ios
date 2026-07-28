import Foundation

/// Turns `Endpoint`s into decoded models, attaching the bearer token and
/// recovering from an expired access token by refreshing once.
protocol APIClientProtocol {
    func send<T: Decodable>(_ endpoint: Endpoint, as type: T.Type) async throws -> T
    func send(_ endpoint: Endpoint) async throws
    func sendForData(_ endpoint: Endpoint) async throws -> Data
}

struct RefreshResponse: Decodable {
    let accessToken: String
}

/// Serialises refresh attempts so N concurrent 401s trigger exactly one refresh.
private actor RefreshCoordinator {
    private var inFlight: Task<String, Error>?

    func refresh(using work: @escaping () async throws -> String) async throws -> String {
        if let inFlight { return try await inFlight.value }
        let task = Task { try await work() }
        inFlight = task
        defer { inFlight = nil }
        return try await task.value
    }
}

final class APIClient: APIClientProtocol {
    static let shared = APIClient()

    /// Reads the current access token. Set by `AuthenticationManager`.
    var accessTokenProvider: (() -> String?)?
    /// Receives a refreshed access token for persistence. Set by `AuthenticationManager`.
    var accessTokenSink: ((String) -> Void)?
    /// Called when refresh fails and the session is unrecoverable.
    var onSessionExpired: (() -> Void)?

    private let session: URLSession
    private let decoder: JSONDecoder
    private let refreshCoordinator = RefreshCoordinator()

    // ponytail: the refresh token lives in URLSession's cookie storage, not the
    // Keychain, because the server only ever issues it as an httpOnly cookie.
    // Upgrade path: return `refreshToken` in the login response body and store
    // it alongside the access token.
    init(session: URLSession = .shared) {
        self.session = session
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .nexgenISO8601
        self.decoder = decoder
    }

    func send<T: Decodable>(_ endpoint: Endpoint, as type: T.Type) async throws -> T {
        let data = try await perform(endpoint, allowRefresh: true)
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            Self.logJSON("← DECODE FAILED \(type)", data)
            throw NetworkError.decoding
        }
    }

    func send(_ endpoint: Endpoint) async throws {
        _ = try await perform(endpoint, allowRefresh: true)
    }

    func sendForData(_ endpoint: Endpoint) async throws -> Data {
        try await perform(endpoint, allowRefresh: true)
    }

    // MARK: - Private

    private func perform(_ endpoint: Endpoint, allowRefresh: Bool) async throws -> Data {
        var endpoint = endpoint
        if let token = accessTokenProvider?() {
            endpoint.headers["Authorization"] = "Bearer \(token)"
        }

        let request = try endpoint.urlRequest()
        if AppConfig.networkLoggingEnabled {
            print("→ \(request.httpMethod ?? "") \(request.url?.absoluteString ?? "")")
            Self.logJSON("  body:", request.httpBody)
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw NetworkError.transport(error.localizedDescription)
        }

        guard let http = response as? HTTPURLResponse else {
            throw NetworkError.invalidResponse
        }

        if !(200...299).contains(http.statusCode) {
            Self.logJSON("← \(http.statusCode) FAILED \(request.url?.path ?? "")", data)
        }

        switch http.statusCode {
        case 200...299:
            return data

        case 401 where allowRefresh:
            guard let token = try? await refreshAccessToken() else {
                onSessionExpired?()
                throw NetworkError.unauthorized
            }
            accessTokenSink?(token)
            var retried = endpoint
            retried.headers["Authorization"] = "Bearer \(token)"
            return try await perform(retried, allowRefresh: false)

        case 401:
            onSessionExpired?()
            throw NetworkError.unauthorized

        case 400:
            throw NetworkError.validation(Self.validationMessages(from: data))
        case 403:
            throw NetworkError.upgradeRequired(Self.message(from: data))
        case 423:
            throw NetworkError.locked(Self.message(from: data))
        case 429:
            throw NetworkError.rateLimited(Self.message(from: data))
        default:
            throw NetworkError.server(status: http.statusCode, message: Self.message(from: data))
        }
    }

    private func refreshAccessToken() async throws -> String {
        try await refreshCoordinator.refresh { [session, decoder] in
            let endpoint = Endpoint(path: APIEndpoints.Auth.refresh, method: .post)
            let (data, response) = try await session.data(for: endpoint.urlRequest())
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                throw NetworkError.unauthorized
            }
            return try decoder.decode(RefreshResponse.self, from: data).accessToken
        }
    }

    /// Logs a JSON body as a foundation object (`[String: Any]` / array) so it
    /// prints readably, falling back to a UTF-8 string. Gated by the caller on
    /// `AppConfig.networkLoggingEnabled` (a debug flag), except it re-checks so
    /// it stays a no-op in release. NOTE: request bodies include credentials on
    /// auth calls — keep `networkLoggingEnabled` off outside debug builds.
    private static func logJSON(_ label: String, _ data: Data?) {
        guard AppConfig.networkLoggingEnabled, let data, !data.isEmpty else { return }
        if let object = try? JSONSerialization.jsonObject(with: data) {
            print("\(label) \(object)")
        } else {
            print("\(label) \(String(data: data, encoding: .utf8) ?? "<\(data.count) bytes>")")
        }
    }

    /// Express error bodies are `{ "error": "..." }`.
    private static func message(from data: Data) -> String? {
        struct Body: Decodable { let error: String? }
        return try? JSONDecoder().decode(Body.self, from: data).error
    }

    /// express-validator bodies are `{ "errors": [{ "msg": "...", ... }] }`.
    /// Falls back to the plain `error` string, which some 400s use instead.
    private static func validationMessages(from data: Data) -> [String] {
        struct Item: Decodable { let msg: String }
        struct Body: Decodable { let errors: [Item]? }
        if let messages = try? JSONDecoder().decode(Body.self, from: data).errors?.map(\.msg),
           !messages.isEmpty {
            return messages
        }
        return [message(from: data)].compactMap { $0 }
    }
}

extension JSONDecoder.DateDecodingStrategy {
    /// ISO8601 that accepts dates with or without fractional seconds. The backend
    /// (Prisma / JS `toISOString()`) emits `2026-08-01T00:00:00.000Z`, which the
    /// stock `.iso8601` strategy rejects — decoding any date field then fails and,
    /// on `/users/me`, silently signs the user out. Try the fractional formatter
    /// first, then plain.
    static let nexgenISO8601: Self = .custom { decoder in
        let string = try decoder.singleValueContainer().decode(String.self)
        if let date = iso8601Fractional.date(from: string) { return date }
        if let date = iso8601Plain.date(from: string) { return date }
        throw DecodingError.dataCorrupted(
            .init(codingPath: decoder.codingPath,
                  debugDescription: "Expected an ISO8601 date, got \(string).")
        )
    }

    private static let iso8601Fractional: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    private static let iso8601Plain: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()
}

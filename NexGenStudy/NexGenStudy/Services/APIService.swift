import Foundation

class APIService {
    static let shared = APIService()

    // ── Change this to your Render URL ────────────────────────────
    let baseURL = "https://nexgen-study.onrender.com"

    private var accessToken: String? {
        get { KeychainManager.shared.getToken() }
        set {
            if let t = newValue { KeychainManager.shared.saveToken(t) }
            else { KeychainManager.shared.deleteToken() }
        }
    }

    // MARK: - Core Request
    func request<T: Codable>(
        method: String,
        path: String,
        body: Encodable? = nil,
        responseType: T.Type
    ) async throws -> T {
        guard let url = URL(string: baseURL + path) else {
            throw APIError.invalidURL
        }

        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("application/json", forHTTPHeaderField: "Accept")

        if let token = accessToken {
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        if let body = body {
            req.httpBody = try JSONEncoder().encode(body)
        }

        let (data, response) = try await URLSession.shared.data(for: req)

        if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 401 {
            // Try token refresh
            if let refreshed = try? await refreshToken() {
                accessToken = refreshed
                req.setValue("Bearer \(refreshed)", forHTTPHeaderField: "Authorization")
                let (retryData, _) = try await URLSession.shared.data(for: req)
                return try JSONDecoder().decode(T.self, from: retryData)
            } else {
                accessToken = nil
                throw APIError.unauthorized
            }
        }

        return try JSONDecoder().decode(T.self, from: data)
    }

    private func refreshToken() async throws -> String? {
        guard let url = URL(string: baseURL + "/api/auth/refresh") else { return nil }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        let (data, _) = try await URLSession.shared.data(for: req)
        let response = try JSONDecoder().decode(AuthResponse.self, from: data)
        return response.accessToken
    }

    // MARK: - Auth
    func register(fullName: String, email: String, password: String) async throws -> AuthResponse {
        struct Body: Encodable { let fullName, email, password, termsAccepted: String }
        return try await request(method: "POST", path: "/api/auth/register",
            body: Body(fullName: fullName, email: email, password: password, termsAccepted: "true"),
            responseType: AuthResponse.self)
    }

    func login(email: String, password: String, mfaCode: String? = nil) async throws -> AuthResponse {
        struct Body: Encodable { let email, password: String; let mfaCode: String? }
        let response = try await request(method: "POST", path: "/api/auth/login",
            body: Body(email: email, password: password, mfaCode: mfaCode),
            responseType: AuthResponse.self)
        if let token = response.accessToken { accessToken = token }
        return response
    }

    func logout() async throws {
        _ = try? await request(method: "POST", path: "/api/auth/logout",
            responseType: GenericResponse.self)
        accessToken = nil
    }

    func me() async throws -> User? {
        let response = try await request(method: "GET", path: "/api/users/me",
            responseType: MeResponse.self)
        return response.user
    }

    func forgotPassword(email: String) async throws -> GenericResponse {
        struct Body: Encodable { let email: String }
        return try await request(method: "POST", path: "/api/auth/forgot-password",
            body: Body(email: email), responseType: GenericResponse.self)
    }

    // MARK: - AI Generation
    func generate(tool: String, subTool: String, prompt: String, system: String) async throws -> AIResponse {
        return try await request(method: "POST", path: "/api/ai/generate",
            body: AIRequest(tool: tool, subTool: subTool, prompt: prompt, system: system),
            responseType: AIResponse.self)
    }

    // MARK: - MFA
    func mfaSetup() async throws -> MFASetupResponse {
        return try await request(method: "POST", path: "/api/auth/mfa/setup",
            responseType: MFASetupResponse.self)
    }

    func mfaVerify(code: String) async throws -> GenericResponse {
        struct Body: Encodable { let code: String }
        return try await request(method: "POST", path: "/api/auth/mfa/verify",
            body: Body(code: code), responseType: GenericResponse.self)
    }

    func mfaDisable(code: String) async throws -> GenericResponse {
        struct Body: Encodable { let code: String }
        return try await request(method: "POST", path: "/api/auth/mfa/disable",
            body: Body(code: code), responseType: GenericResponse.self)
    }

    // MARK: - Subscriptions
    func checkoutURL(plan: String) async throws -> String? {
        struct Body: Encodable { let plan: String }
        struct Resp: Codable { let url: String? }
        let r = try await request(method: "POST", path: "/api/subscriptions/checkout",
            body: Body(plan: plan), responseType: Resp.self)
        return r.url
    }
}

enum APIError: LocalizedError {
    case invalidURL
    case unauthorized
    case serverError(String)
    case noData

    var errorDescription: String? {
        switch self {
        case .invalidURL:        return "Invalid URL"
        case .unauthorized:      return "Session expired. Please sign in again."
        case .serverError(let m): return m
        case .noData:            return "No data received"
        }
    }
}

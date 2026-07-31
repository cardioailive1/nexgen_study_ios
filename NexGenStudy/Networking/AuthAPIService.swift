import Foundation

/// Every call against the `/api/auth` router.
protocol AuthAPIServicing {
    func register(email: String, password: String, fullName: String) async throws -> String
    func login(email: String, password: String, mfaCode: String?) async throws -> LoginOutcome
    func signInWithApple(identityToken: String, nonce: String, fullName: String?, email: String?) async throws -> LoginOutcome
    func logout() async throws
    func forgotPassword(email: String) async throws
    func resetPassword(token: String, password: String) async throws
    func mfaSetup() async throws -> MFASetupResponse
    func mfaVerify(code: String) async throws -> [String]
    func mfaDisable(code: String) async throws
}

final class AuthAPIService: AuthAPIServicing {
    private let client: APIClientProtocol

    init(client: APIClientProtocol = APIClient.shared) {
        self.client = client
    }

    func register(email: String, password: String, fullName: String) async throws -> String {
        let endpoint = try Endpoint.json(
            APIEndpoints.Auth.register, .post,
            body: RegisterRequest(email: email, password: password, fullName: fullName)
        )
        return try await client.send(endpoint, as: RegisterResponse.self).userId
    }

    func login(email: String, password: String, mfaCode: String?) async throws -> LoginOutcome {
        let endpoint = try Endpoint.json(
            APIEndpoints.Auth.login, .post,
            body: LoginRequest(email: email, password: password, mfaCode: mfaCode)
        )
        let response = try await client.send(endpoint, as: LoginResponse.self)
        if let user = response.user, let token = response.accessToken {
            return .session(user: user, accessToken: token)
        }
        return .mfaRequired
    }

    func signInWithApple(identityToken: String, nonce: String, fullName: String?, email: String?) async throws -> LoginOutcome {
        let endpoint = try Endpoint.json(
            APIEndpoints.Auth.apple, .post,
            body: AppleSignInRequest(identityToken: identityToken, nonce: nonce, fullName: fullName, email: email)
        )
        let response = try await client.send(endpoint, as: LoginResponse.self)
        guard let user = response.user, let token = response.accessToken else {
            throw NetworkError.unauthorized
        }
        return .session(user: user, accessToken: token)
    }

    func logout() async throws {
        try await client.send(Endpoint(path: APIEndpoints.Auth.logout, method: .post))
    }

    func forgotPassword(email: String) async throws {
        let endpoint = try Endpoint.json(
            APIEndpoints.Auth.forgotPassword, .post,
            body: ForgotPasswordRequest(email: email)
        )
        try await client.send(endpoint)
    }

    func resetPassword(token: String, password: String) async throws {
        let endpoint = try Endpoint.json(
            APIEndpoints.Auth.resetPassword, .post,
            body: ResetPasswordRequest(token: token, password: password)
        )
        try await client.send(endpoint)
    }

    func mfaSetup() async throws -> MFASetupResponse {
        let endpoint = Endpoint(path: APIEndpoints.Auth.mfaSetup, method: .post)
        return try await client.send(endpoint, as: MFASetupResponse.self)
    }

    func mfaVerify(code: String) async throws -> [String] {
        let endpoint = try Endpoint.json(
            APIEndpoints.Auth.mfaVerify, .post, body: MFACodeRequest(code: code)
        )
        return try await client.send(endpoint, as: MFAVerifyResponse.self).backupCodes
    }

    func mfaDisable(code: String) async throws {
        let endpoint = try Endpoint.json(
            APIEndpoints.Auth.mfaDisable, .post, body: MFACodeRequest(code: code)
        )
        try await client.send(endpoint)
    }
}

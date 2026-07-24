import Foundation

// MARK: - Requests

struct RegisterRequest: Encodable {
    let email: String
    let password: String
    let fullName: String
    /// The server validator is `.equals('true')` — a string, not a boolean.
    let termsAccepted = "true"
}

struct LoginRequest: Encodable {
    let email: String
    let password: String
    /// Omitted entirely when nil, so the first attempt can discover MFA.
    let mfaCode: String?
}

struct ForgotPasswordRequest: Encodable {
    let email: String
}

struct ResetPasswordRequest: Encodable {
    let token: String
    let password: String
}

struct MFACodeRequest: Encodable {
    let code: String
}

// MARK: - Responses

struct RegisterResponse: Decodable {
    let userId: String
}

/// `/api/auth/login` answers in one of two shapes; both fields are optional so
/// one type decodes either.
struct LoginResponse: Decodable {
    let user: UserEntity?
    let accessToken: String?
    let requiresMfa: Bool?
}

struct MFASetupResponse: Decodable {
    let secret: String
    let otpauthUrl: String

    private enum CodingKeys: String, CodingKey {
        case secret
        case otpauthUrl = "otpauth_url"
    }
}

struct MFAVerifyResponse: Decodable {
    let backupCodes: [String]
}

/// What a completed login attempt produced.
enum LoginOutcome: Equatable {
    case session(user: UserEntity, accessToken: String)
    case mfaRequired
}

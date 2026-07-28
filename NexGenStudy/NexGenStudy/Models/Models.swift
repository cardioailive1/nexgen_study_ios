import Foundation

// MARK: - User
struct User: Codable, Identifiable {
    let id: String
    let email: String
    let fullName: String
    let plan: String
    let mfaEnabled: Bool
    let trialEndsAt: String?
    let totalGenerations: Int

    var isPaid: Bool { plan == "SCHOLAR" || plan == "RESEARCHER" }
    var isResearcher: Bool { plan == "RESEARCHER" }
    var displayName: String { String(fullName.split(separator: " ").first ?? Substring(fullName)) }
}

// MARK: - Auth Responses
struct AuthResponse: Codable {
    let user: User?
    let accessToken: String?
    let requiresMfa: Bool?
    let message: String?
    let error: String?
    let errors: [FieldError]?
}

struct FieldError: Codable {
    let msg: String
    let field: String?
}

struct MeResponse: Codable {
    let user: User?
    let error: String?
}

// MARK: - AI
struct AIRequest: Codable {
    let tool: String
    let subTool: String
    let prompt: String
    let system: String
}

struct AIResponse: Codable {
    let text: String?
    let error: String?
    let usage: TokenUsage?
}

struct TokenUsage: Codable {
    let inputTokens: Int
    let outputTokens: Int
    let model: String
}

// MARK: - Saved Output
struct SavedOutput: Codable, Identifiable {
    let id: String
    let tool: String
    let subTool: String
    let title: String
    let content: String
    let createdAt: Date

    init(tool: String, subTool: String, title: String, content: String) {
        self.id = UUID().uuidString
        self.tool = tool
        self.subTool = subTool
        self.title = title
        self.content = content
        self.createdAt = Date()
    }
}

// MARK: - Flashcard
struct Flashcard: Codable, Identifiable {
    let id: String
    let question: String
    let answer: String
    var isRevealed: Bool = false

    enum CodingKeys: String, CodingKey {
        case id, question, answer
        case q, a
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id       = UUID().uuidString
        question = (try? c.decode(String.self, forKey: .question)) ?? (try c.decode(String.self, forKey: .q))
        answer   = (try? c.decode(String.self, forKey: .answer))   ?? (try c.decode(String.self, forKey: .a))
        isRevealed = false
    }
}

struct FlashcardResponse: Codable {
    let cards: [Flashcard]
}

// MARK: - MFA
struct MFASetupResponse: Codable {
    let secret: String?
    let otpauth_url: String?
    let error: String?
}

struct GenericResponse: Codable {
    let message: String?
    let error: String?
    let backupCodes: [String]?
}

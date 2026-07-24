import Foundation

struct GenerateRequest: Encodable {
    let tool: String
    let subTool: String
    let prompt: String
    let system: String
}

struct GenerateResponse: Decodable {
    struct Usage: Decodable, Equatable {
        let inputTokens: Int
        let outputTokens: Int
        let model: String
    }
    let text: String
    let usage: Usage?
}

struct UsageSnapshot: Decodable, Equatable {
    let today: Int
    let total: Int
    let limit: Int
    let remaining: Int
}

/// Calls against the `/api/ai` router.
protocol AIServicing {
    func generate(tool: String, subTool: String, prompt: String, system: String) async throws -> GenerationResult
    func usage() async throws -> UsageSnapshot
}

final class AIAPIService: AIServicing {
    private let client: APIClientProtocol

    init(client: APIClientProtocol = APIClient.shared) {
        self.client = client
    }

    func generate(tool: String, subTool: String, prompt: String, system: String) async throws -> GenerationResult {
        let endpoint = try Endpoint.json(
            APIEndpoints.AI.generate, .post,
            body: GenerateRequest(tool: tool, subTool: subTool, prompt: prompt, system: system)
        )
        let response = try await client.send(endpoint, as: GenerateResponse.self)
        return GenerationResult.from(rawText: response.text, tool: tool, subTool: subTool)
    }

    func usage() async throws -> UsageSnapshot {
        try await client.send(Endpoint(path: APIEndpoints.AI.usage), as: UsageSnapshot.self)
    }
}

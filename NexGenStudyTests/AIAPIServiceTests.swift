import XCTest
@testable import NexGenStudy

private final class MockAIClient: APIClientProtocol {
    var json: String = ""
    var error: Error?
    private(set) var lastEndpoint: Endpoint?

    func send<T: Decodable>(_ endpoint: Endpoint, as type: T.Type) async throws -> T {
        lastEndpoint = endpoint
        if let error { throw error }
        return try JSONDecoder().decode(T.self, from: Data(json.utf8))
    }
    func send(_ endpoint: Endpoint) async throws { lastEndpoint = endpoint; if let error { throw error } }
    func sendForData(_ endpoint: Endpoint) async throws -> Data { lastEndpoint = endpoint; if let error { throw error }; return Data() }
}

final class AIAPIServiceTests: XCTestCase {

    func testGenerateSplitsBodyAndXAI() async throws {
        let client = MockAIClient()
        client.json = #"{"text":"Body\n##XAI##\nReasoning","usage":{"inputTokens":10,"outputTokens":20,"model":"m"}}"#
        let service = AIAPIService(client: client)
        let result = try await service.generate(tool: "notes", subTool: "from-text",
                                                prompt: "P", system: "S")
        XCTAssertEqual(result.body, "Body")
        XCTAssertEqual(result.xai, "Reasoning")
        XCTAssertEqual(result.tool, "notes")
    }

    func testGeneratePostsTheExpectedBody() async throws {
        let client = MockAIClient()
        client.json = #"{"text":"x"}"#
        let service = AIAPIService(client: client)
        _ = try await service.generate(tool: "essay", subTool: "academic", prompt: "P", system: "S")

        let body = try XCTUnwrap(client.lastEndpoint?.body)
        let sent = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        XCTAssertEqual(sent["tool"] as? String, "essay")
        XCTAssertEqual(sent["subTool"] as? String, "academic")
        XCTAssertEqual(sent["prompt"] as? String, "P")
        XCTAssertEqual(sent["system"] as? String, "S")
        XCTAssertEqual(client.lastEndpoint?.path, APIEndpoints.AI.generate)
    }

    func testGeneratePropagatesUpgradeRequired() async {
        let client = MockAIClient()
        client.error = NetworkError.upgradeRequired("Upgrade to continue.")
        let service = AIAPIService(client: client)
        do {
            _ = try await service.generate(tool: "notebook", subTool: "research", prompt: "P", system: "S")
            XCTFail("expected upgradeRequired")
        } catch {
            XCTAssertEqual(error as? NetworkError, .upgradeRequired("Upgrade to continue."))
        }
    }

    func testUsageDecodes() async throws {
        let client = MockAIClient()
        client.json = #"{"today":2,"total":11,"limit":3,"remaining":1}"#
        let service = AIAPIService(client: client)
        let usage = try await service.usage()
        XCTAssertEqual(usage, UsageSnapshot(today: 2, total: 11, limit: 3, remaining: 1))
    }
}

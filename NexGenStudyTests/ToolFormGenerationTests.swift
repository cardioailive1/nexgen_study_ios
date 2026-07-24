import XCTest
@testable import NexGenStudy

private final class StubAIService: AIServicing {
    var result: GenerationResult?
    var error: Error?
    private(set) var calls: [(tool: String, subTool: String, prompt: String, system: String)] = []

    func generate(tool: String, subTool: String, prompt: String, system: String) async throws -> GenerationResult {
        calls.append((tool, subTool, prompt, system))
        if let error { throw error }
        return result ?? GenerationResult(tool: tool, subTool: subTool, body: "B", xai: "")
    }
    func usage() async throws -> UsageSnapshot { UsageSnapshot(today: 0, total: 0, limit: 3, remaining: 3) }
}

@MainActor
final class ToolFormGenerationTests: XCTestCase {

    private func subTool() -> SubTool {
        let json = #"""
        {"id":"from-text","label":"Notes","icon":"x","system":"SYS","promptTemplate":"Topic: {topic}",
         "fields":[{"id":"topic","label":"Topic","type":"text"}]}
        """#
        return try! JSONDecoder().decode(SubTool.self, from: Data(json.utf8))
    }

    func testGenerateSendsBuiltPromptAndSystemThenPublishesResult() async {
        let service = StubAIService()
        service.result = GenerationResult(tool: "notes", subTool: "from-text", body: "Body", xai: "X")
        let vm = ToolFormViewModel(subTool: subTool(), service: service)
        vm.values["topic"] = "WW2"

        await vm.generate(tool: "notes")

        XCTAssertEqual(service.calls.count, 1)
        XCTAssertEqual(service.calls[0].prompt, "Topic: WW2")
        XCTAssertEqual(service.calls[0].system, "SYS")
        XCTAssertEqual(vm.result?.body, "Body")
        XCTAssertFalse(vm.isGenerating)
        XCTAssertNil(vm.errorMessage)
    }

    func testGenerateSurfacesServerError() async {
        let service = StubAIService()
        service.error = NetworkError.rateLimited("Daily generation limit reached.")
        let vm = ToolFormViewModel(subTool: subTool(), service: service)
        vm.values["topic"] = "WW2"

        await vm.generate(tool: "notes")

        XCTAssertNil(vm.result)
        XCTAssertEqual(vm.errorMessage, "Daily generation limit reached.")
        XCTAssertFalse(vm.isGenerating)
    }
}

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

    private func isolatedStore() -> SavedOutputStore {
        let suite = "ToolFormGenerationTests.\(UUID().uuidString)"
        return SavedOutputStore(defaults: UserDefaults(suiteName: suite)!)
    }

    func testSuccessfulGenerationIsSavedToHistory() async {
        let store = isolatedStore()
        let service = StubAIService()
        service.result = GenerationResult(tool: "notes", subTool: "from-text", body: "# Title\nBody", xai: "")
        let vm = ToolFormViewModel(subTool: subTool(), service: service, history: store)
        vm.values["topic"] = "WW2"

        await vm.generate(tool: "notes")

        XCTAssertEqual(store.all().count, 1)
        XCTAssertEqual(store.all().first?.tool, "notes")
    }

    func testClinicalGenerationIsNotSavedToHistory() async {
        let store = isolatedStore()
        let service = StubAIService()
        service.result = GenerationResult(tool: "clinical", subTool: "from-text", body: "Body", xai: "")
        let vm = ToolFormViewModel(subTool: subTool(), service: service, history: store)
        vm.values["topic"] = "Care plan"

        await vm.generate(tool: "clinical")

        XCTAssertNotNil(vm.result)
        XCTAssertTrue(store.all().isEmpty)
    }

    func testPrefillFillsTheFirstTextField() {
        let vm = ToolFormViewModel(subTool: subTool(), prefill: "Photosynthesis", service: StubAIService(),
                                   history: isolatedStore())
        XCTAssertEqual(vm.values["topic"], "Photosynthesis")
    }

    func testGenerateSendsBuiltPromptAndSystemThenPublishesResult() async {
        let service = StubAIService()
        service.result = GenerationResult(tool: "notes", subTool: "from-text", body: "Body", xai: "X")
        let vm = ToolFormViewModel(subTool: subTool(), service: service, history: isolatedStore())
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
        // A non-gated server error surfaces inline; gated errors (403/429) raise
        // the upgrade wall instead (see ToolFormGateTests).
        let service = StubAIService()
        service.error = NetworkError.server(status: 500, message: "The server ran into a problem.")
        let vm = ToolFormViewModel(subTool: subTool(), service: service, history: isolatedStore())
        vm.values["topic"] = "WW2"

        await vm.generate(tool: "notes")

        XCTAssertNil(vm.result)
        XCTAssertEqual(vm.errorMessage, "The server ran into a problem.")
        XCTAssertFalse(vm.isGenerating)
        XCTAssertFalse(vm.showUpgradeWall)
    }
}

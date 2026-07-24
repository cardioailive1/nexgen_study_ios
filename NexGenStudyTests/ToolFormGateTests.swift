import XCTest
@testable import NexGenStudy

private final class GateAIService: AIServicing {
    var error: Error
    init(_ error: Error) { self.error = error }
    func generate(tool: String, subTool: String, prompt: String, system: String) async throws -> GenerationResult { throw error }
    func usage() async throws -> UsageSnapshot { UsageSnapshot(today: 0, total: 0, limit: 3, remaining: 0) }
}

@MainActor
final class ToolFormGateTests: XCTestCase {
    private func subTool() -> SubTool {
        let json = #"{"id":"s","label":"S","icon":"x","system":"SYS","promptTemplate":"{topic}","fields":[{"id":"topic","label":"T","type":"text"}]}"#
        return try! JSONDecoder().decode(SubTool.self, from: Data(json.utf8))
    }

    func testUpgradeRequiredRaisesTheWall() async {
        let vm = ToolFormViewModel(subTool: subTool(), service: GateAIService(NetworkError.upgradeRequired("x")))
        vm.values["topic"] = "a"
        await vm.generate(tool: "notebook")
        XCTAssertTrue(vm.showUpgradeWall)
        XCTAssertNil(vm.result)
    }

    func testRateLimitedRaisesTheWall() async {
        let vm = ToolFormViewModel(subTool: subTool(), service: GateAIService(NetworkError.rateLimited("x")))
        vm.values["topic"] = "a"
        await vm.generate(tool: "notes")
        XCTAssertTrue(vm.showUpgradeWall)
    }

    func testOtherErrorsDoNotRaiseTheWall() async {
        let vm = ToolFormViewModel(subTool: subTool(), service: GateAIService(NetworkError.server(status: 500, message: "boom")))
        vm.values["topic"] = "a"
        await vm.generate(tool: "notes")
        XCTAssertFalse(vm.showUpgradeWall)
        XCTAssertEqual(vm.errorMessage, "boom")
    }
}

import XCTest
@testable import NexGenStudy

private final class UsageStubService: AIServicing {
    var snapshot = UsageSnapshot(today: 1, total: 5, limit: 3, remaining: 2)
    var error: Error?
    func generate(tool: String, subTool: String, prompt: String, system: String) async throws -> GenerationResult {
        GenerationResult(tool: tool, subTool: subTool, body: "", xai: "")
    }
    func usage() async throws -> UsageSnapshot { if let error { throw error }; return snapshot }
}

@MainActor
final class UsageViewModelTests: XCTestCase {
    func testRefreshPublishesTheSnapshot() async {
        let service = UsageStubService()
        let vm = UsageViewModel(service: service)
        await vm.refresh()
        XCTAssertEqual(vm.snapshot?.remaining, 2)
    }

    func testRefreshLeavesSnapshotNilOnError() async {
        let service = UsageStubService()
        service.error = NetworkError.unauthorized
        let vm = UsageViewModel(service: service)
        await vm.refresh()
        XCTAssertNil(vm.snapshot)
    }
}

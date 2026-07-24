import XCTest
@testable import NexGenStudy

final class GenerationResultTests: XCTestCase {
    func testNoMarkerKeepsWholeBody() {
        let r = GenerationResult.from(rawText: "# Notes\nBody text", tool: "notes", subTool: "from-text")
        XCTAssertEqual(r.body, "# Notes\nBody text")
        XCTAssertEqual(r.xai, "")
        XCTAssertFalse(r.hasXAI)
    }

    func testPairedMarkersExtractTheMiddle() {
        let raw = "Body here\n##XAI##\nHow I approached this\n##XAI##"
        let r = GenerationResult.from(rawText: raw, tool: "notes", subTool: "from-text")
        XCTAssertEqual(r.body, "Body here")
        XCTAssertEqual(r.xai, "How I approached this")
        XCTAssertTrue(r.hasXAI)
    }

    func testSingleTrailingMarkerTakesWhatFollows() {
        let raw = "Body here\n##XAI##\nMy reasoning follows"
        let r = GenerationResult.from(rawText: raw, tool: "essay", subTool: "academic")
        XCTAssertEqual(r.body, "Body here")
        XCTAssertEqual(r.xai, "My reasoning follows")
        XCTAssertTrue(r.hasXAI)
    }

    func testMarkerWithEmptyXAIYieldsNoXAI() {
        let raw = "Body here\n##XAI##\n   \n##XAI##"
        let r = GenerationResult.from(rawText: raw, tool: "notes", subTool: "mindmap")
        XCTAssertEqual(r.body, "Body here")
        XCTAssertFalse(r.hasXAI)
    }
}

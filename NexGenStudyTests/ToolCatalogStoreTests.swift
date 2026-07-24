import XCTest
@testable import NexGenStudy

final class ToolCatalogStoreTests: XCTestCase {
    func testLoadsTheBundledCatalogWithTenTools() {
        let store = ToolCatalogStore()
        XCTAssertEqual(store.tools.count, 10)
        XCTAssertEqual(store.tools.first?.id, "notes")
    }

    func testLooksUpAToolById() {
        let store = ToolCatalogStore()
        XCTAssertEqual(store.tool(id: "clinical")?.title, "Nursing & Medicine")
        XCTAssertNil(store.tool(id: "nope"))
    }

    func testLooksUpASubtool() {
        let store = ToolCatalogStore()
        let pair = store.subTool(tool: "notes", sub: "from-text")
        XCTAssertEqual(pair?.0.id, "notes")
        XCTAssertEqual(pair?.1.id, "from-text")
        XCTAssertNil(store.subTool(tool: "notes", sub: "nope"))
    }
}

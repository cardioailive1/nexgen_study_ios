import XCTest
@testable import NexGenStudy

final class SavedOutputStoreTests: XCTestCase {

    private var defaults: UserDefaults!
    private let key = "test_saved_outputs"

    override func setUp() {
        super.setUp()
        defaults = UserDefaults(suiteName: "SavedOutputStoreTests")!
        defaults.removePersistentDomain(forName: "SavedOutputStoreTests")
    }

    private func store() -> SavedOutputStore {
        SavedOutputStore(defaults: defaults, key: key)
    }

    private func result(body: String, xai: String = "", tool: String = "notes") -> GenerationResult {
        GenerationResult(tool: tool, subTool: "from-text", body: body, xai: xai)
    }

    func testSaveThenReadRoundTrips() {
        let store = store()
        store.save(result(body: "# Heading\nBody"))
        let all = store.all()
        XCTAssertEqual(all.count, 1)
        XCTAssertEqual(all[0].tool, "notes")
    }

    func testTitleUsesFirstHeading() {
        let store = store()
        store.save(result(body: "# French Revolution\nText"))
        XCTAssertEqual(store.all().first?.title, "French Revolution")
    }

    func testTitleFallsBackWhenNoHeading() {
        let store = store()
        store.save(result(body: "just a paragraph, no heading"))
        XCTAssertTrue(store.all().first?.title.hasPrefix("from-text") == true)
    }

    func testReopenReconstructsBodyAndXAI() {
        let store = store()
        store.save(result(body: "Body text", xai: "My reasoning"))
        let reopened = try? XCTUnwrap(store.all().first).result
        XCTAssertEqual(reopened?.body, "Body text")
        XCTAssertEqual(reopened?.xai, "My reasoning")
        XCTAssertTrue(reopened?.hasXAI == true)
    }

    func testNewestFirst() {
        let store = store()
        store.save(result(body: "# First"))
        store.save(result(body: "# Second"))
        XCTAssertEqual(store.all().map(\.title), ["Second", "First"])
    }

    func testCapAt100DropsOldest() {
        let store = store()
        for i in 1...105 { store.save(result(body: "# Note \(i)")) }
        let all = store.all()
        XCTAssertEqual(all.count, 100)
        XCTAssertEqual(all.first?.title, "Note 105")
        XCTAssertFalse(all.contains { $0.title == "Note 5" })
    }

    func testDeleteById() {
        let store = store()
        store.save(result(body: "# Keep"))
        store.save(result(body: "# Remove"))
        let removeID = try! XCTUnwrap(store.all().first { $0.title == "Remove" }).id
        store.delete(id: removeID)
        XCTAssertEqual(store.all().map(\.title), ["Keep"])
    }

    func testDeleteAll() {
        let store = store()
        store.save(result(body: "# A"))
        store.deleteAll()
        XCTAssertTrue(store.all().isEmpty)
    }
}

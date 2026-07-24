import XCTest
@testable import NexGenStudy

final class KeychainHelperTests: XCTestCase {
    private let helper = KeychainHelper(service: "com.W9464NC4J7.nexgenstudy.tests.keychain")
    private let key = "unit-test-token"

    override func tearDown() {
        helper.delete(key)
        super.tearDown()
    }

    func testSaveThenReadRoundTrips() {
        helper.save("token-abc", for: key)
        XCTAssertEqual(helper.read(key), "token-abc")
    }

    func testSaveOverwritesExistingValue() {
        helper.save("first", for: key)
        helper.save("second", for: key)
        XCTAssertEqual(helper.read(key), "second")
    }

    func testDeleteRemovesValue() {
        helper.save("token-abc", for: key)
        helper.delete(key)
        XCTAssertNil(helper.read(key))
    }

    func testReadingMissingKeyReturnsNil() {
        XCTAssertNil(helper.read("no-such-key"))
    }
}

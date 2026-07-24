import XCTest
@testable import NexGenStudy

@MainActor
final class DIContainerTests: XCTestCase {
    func testSharedContainerVendsTheSameAuthManager() {
        let first = DIContainer.shared.authManager
        let second = DIContainer.shared.authManager
        XCTAssertTrue(first === second)
    }

    func testAuthManagerStartsUnauthenticated() {
        DIContainer.shared.authManager.signOutForTesting()
        XCTAssertEqual(DIContainer.shared.authManager.state, .unauthenticated)
    }
}

import XCTest
@testable import NexGenStudy

@MainActor
final class AppStateTests: XCTestCase {
    func testSplashIsShownBeforeBootstrap() {
        let state = AppState(authManager: DIContainer.shared.authManager)
        XCTAssertTrue(state.showSplash)
    }

    func testBootstrapWithoutAStoredTokenLeavesTheUserSignedOut() {
        KeychainHelper.standard.delete(AppConstants.Keychain.accessToken)
        let manager = DIContainer.shared.authManager
        manager.signOutForTesting()

        let state = AppState(authManager: manager)
        state.bootstrap()

        XCTAssertEqual(manager.state, .unauthenticated)
    }
}

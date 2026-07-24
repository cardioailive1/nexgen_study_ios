import XCTest
@testable import NexGenStudy

final class APIEndpointsTests: XCTestCase {
    func testAuthPathsMatchTheServerRoutes() {
        XCTAssertEqual(APIEndpoints.Auth.register, "api/auth/register")
        XCTAssertEqual(APIEndpoints.Auth.login, "api/auth/login")
        XCTAssertEqual(APIEndpoints.Auth.refresh, "api/auth/refresh")
        XCTAssertEqual(APIEndpoints.Auth.logout, "api/auth/logout")
        XCTAssertEqual(APIEndpoints.Auth.forgotPassword, "api/auth/forgot-password")
        XCTAssertEqual(APIEndpoints.Auth.resetPassword, "api/auth/reset-password")
    }

    func testServerInputCapsMatchExpressValidators() {
        XCTAssertEqual(AppConfig.maxPromptCharacters, 20_000)
        XCTAssertEqual(AppConfig.maxSystemCharacters, 8_000)
    }
}

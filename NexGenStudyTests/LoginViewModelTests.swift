import XCTest
@testable import NexGenStudy

@MainActor
final class LoginViewModelTests: XCTestCase {

    func testCannotSubmitWithoutBothFields() {
        let viewModel = LoginViewModel()
        XCTAssertFalse(viewModel.canSubmit)

        viewModel.email = "a@b.com"
        XCTAssertFalse(viewModel.canSubmit)

        viewModel.password = "Passw0rd"
        XCTAssertTrue(viewModel.canSubmit)
    }

    func testWhitespaceOnlyInputDoesNotCount() {
        let viewModel = LoginViewModel()
        viewModel.email = "   "
        viewModel.password = "   "
        XCTAssertFalse(viewModel.canSubmit)
    }

    func testRejectsAnObviouslyInvalidEmailBeforeSubmitting() async {
        let viewModel = LoginViewModel()
        viewModel.email = "not-an-email"
        viewModel.password = "Passw0rd"

        await viewModel.submit(using: AuthenticationManager(
            service: AlwaysFailingAuthService(), keychain: .standard, client: APIClient()))

        XCTAssertEqual(viewModel.errorMessage, "Enter a valid email address.")
        XCTAssertFalse(viewModel.isSubmitting)
    }

    func testSurfacesTheServerMessageOnFailure() async {
        let viewModel = LoginViewModel()
        viewModel.email = "a@b.com"
        viewModel.password = "Passw0rd"

        await viewModel.submit(using: AuthenticationManager(
            service: AlwaysFailingAuthService(), keychain: .standard, client: APIClient()))

        XCTAssertEqual(viewModel.errorMessage, "Invalid email or password.")
        XCTAssertFalse(viewModel.isSubmitting)
    }
}

/// Fails every login with the server's real message.
final class AlwaysFailingAuthService: AuthAPIServicing {
    func register(email: String, password: String, fullName: String) async throws -> String {
        throw NetworkError.server(status: 401, message: "Invalid email or password.")
    }
    func login(email: String, password: String, mfaCode: String?) async throws -> LoginOutcome {
        throw NetworkError.server(status: 401, message: "Invalid email or password.")
    }
    func logout() async throws {}
    func forgotPassword(email: String) async throws {}
    func resetPassword(token: String, password: String) async throws {}
    func mfaSetup() async throws -> MFASetupResponse {
        MFASetupResponse(secret: "S", otpauthUrl: "otpauth://x")
    }
    func mfaVerify(code: String) async throws -> [String] { [] }
    func mfaDisable(code: String) async throws {}
}

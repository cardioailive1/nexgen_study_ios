import XCTest
@testable import NexGenStudy

private final class RecordingAuthService: AuthAPIServicing {
    private(set) var forgotCalls: [String] = []
    private(set) var resetCalls: [(token: String, password: String)] = []
    var resetError: Error?

    func register(email: String, password: String, fullName: String) async throws -> String { "u1" }
    func login(email: String, password: String, mfaCode: String?) async throws -> LoginOutcome {
        .mfaRequired
    }
    func logout() async throws {}
    func forgotPassword(email: String) async throws { forgotCalls.append(email) }
    func resetPassword(token: String, password: String) async throws {
        resetCalls.append((token, password))
        if let resetError { throw resetError }
    }
    func mfaSetup() async throws -> MFASetupResponse {
        MFASetupResponse(secret: "S", otpauthUrl: "otpauth://x")
    }
    func mfaVerify(code: String) async throws -> [String] { [] }
    func mfaDisable(code: String) async throws {}
}

@MainActor
final class PasswordResetViewModelTests: XCTestCase {

    func testRequestLinkAlwaysShowsTheSameNeutralNotice() async {
        let service = RecordingAuthService()
        let viewModel = PasswordResetViewModel(service: service)
        viewModel.email = "a@b.com"

        await viewModel.requestLink()

        XCTAssertEqual(service.forgotCalls, ["a@b.com"])
        XCTAssertEqual(viewModel.stage, .enterToken)
        XCTAssertEqual(viewModel.noticeMessage,
                       "If an account exists with that email, a reset link has been sent.")
    }

    func testRequestLinkRejectsAnInvalidEmailWithoutCallingTheServer() async {
        let service = RecordingAuthService()
        let viewModel = PasswordResetViewModel(service: service)
        viewModel.email = "nope"

        await viewModel.requestLink()

        XCTAssertTrue(service.forgotCalls.isEmpty)
        XCTAssertEqual(viewModel.errorMessage, "Enter a valid email address.")
        XCTAssertEqual(viewModel.stage, .requestLink)
    }

    func testSubmitNewPasswordEnforcesTheServerPolicy() async {
        let service = RecordingAuthService()
        let viewModel = PasswordResetViewModel(service: service)
        viewModel.token = "jwt"
        viewModel.newPassword = "short"

        await viewModel.submitNewPassword()

        XCTAssertTrue(service.resetCalls.isEmpty)
        XCTAssertEqual(viewModel.errorMessage, "Password must be at least 8 characters.")
    }

    func testSubmitNewPasswordSucceedsAndReachesDone() async {
        let service = RecordingAuthService()
        let viewModel = PasswordResetViewModel(service: service)
        viewModel.token = "jwt"
        viewModel.newPassword = "Passw0rd"

        await viewModel.submitNewPassword()

        XCTAssertEqual(service.resetCalls.count, 1)
        XCTAssertEqual(service.resetCalls[0].token, "jwt")
        XCTAssertEqual(viewModel.stage, .done)
    }

    func testExpiredTokenSurfacesTheServerMessage() async {
        let service = RecordingAuthService()
        service.resetError = NetworkError.validation(["Invalid or expired reset link."])
        let viewModel = PasswordResetViewModel(service: service)
        viewModel.token = "stale"
        viewModel.newPassword = "Passw0rd"

        await viewModel.submitNewPassword()

        XCTAssertEqual(viewModel.errorMessage, "Invalid or expired reset link.")
        XCTAssertEqual(viewModel.stage, .enterToken)
    }
}

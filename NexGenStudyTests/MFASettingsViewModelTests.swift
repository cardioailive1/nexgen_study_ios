import XCTest
@testable import NexGenStudy

private final class MFAMockService: AuthAPIServicing {
    var setup = MFASetupResponse(secret: "SECRET", otpauthUrl: "otpauth://x")
    var verifyCodes = ["a", "b"]
    var verifyError: Error?
    var disableError: Error?
    private(set) var disabledWithCode: String?

    func register(email: String, password: String, fullName: String) async throws -> String { "u" }
    func login(email: String, password: String, mfaCode: String?) async throws -> LoginOutcome { .mfaRequired }
    func logout() async throws {}
    func forgotPassword(email: String) async throws {}
    func resetPassword(token: String, password: String) async throws {}
    func mfaSetup() async throws -> MFASetupResponse { setup }
    func mfaVerify(code: String) async throws -> [String] { if let verifyError { throw verifyError }; return verifyCodes }
    func mfaDisable(code: String) async throws { disabledWithCode = code; if let disableError { throw disableError } }
}

@MainActor
final class MFASettingsViewModelTests: XCTestCase {

    func testBeginEnrolmentLoadsSecretAndOtpauth() async {
        let vm = MFASettingsViewModel(service: MFAMockService())
        await vm.beginEnrolment()
        XCTAssertEqual(vm.secret, "SECRET")
        XCTAssertEqual(vm.otpauthURL, "otpauth://x")
        XCTAssertEqual(vm.stage, .enrolling)
    }

    func testConfirmEnrolmentShowsBackupCodes() async {
        let vm = MFASettingsViewModel(service: MFAMockService())
        await vm.beginEnrolment()
        vm.code = "123456"
        await vm.confirmEnrolment()
        XCTAssertEqual(vm.backupCodes, ["a", "b"])
        XCTAssertEqual(vm.stage, .showingBackupCodes)
    }

    func testConfirmEnrolmentSurfacesAnInvalidCode() async {
        let service = MFAMockService()
        service.verifyError = NetworkError.validation(["Invalid code."])
        let vm = MFASettingsViewModel(service: service)
        await vm.beginEnrolment()
        vm.code = "000000"
        await vm.confirmEnrolment()
        XCTAssertEqual(vm.errorMessage, "Invalid code.")
        XCTAssertEqual(vm.stage, .enrolling)
    }

    func testDisableSendsTheCode() async {
        let service = MFAMockService()
        let vm = MFASettingsViewModel(service: service)
        vm.code = "654321"
        let ok = await vm.disable()
        XCTAssertTrue(ok)
        XCTAssertEqual(service.disabledWithCode, "654321")
    }
}

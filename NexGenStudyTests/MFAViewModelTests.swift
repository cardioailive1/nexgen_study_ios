import XCTest
@testable import NexGenStudy

@MainActor
final class MFAViewModelTests: XCTestCase {

    func testRequiresExactlySixDigits() {
        let viewModel = MFAViewModel()
        viewModel.code = "12345"
        XCTAssertFalse(viewModel.canSubmit)

        viewModel.code = "123456"
        XCTAssertTrue(viewModel.canSubmit)

        viewModel.code = "1234567"
        XCTAssertFalse(viewModel.canSubmit)
    }

    func testRejectsNonDigits() {
        let viewModel = MFAViewModel()
        viewModel.code = "12a456"
        XCTAssertFalse(viewModel.canSubmit)
    }

    func testSurfacesTheServerMessageWhenTheCodeIsWrong() async {
        let viewModel = MFAViewModel()
        viewModel.code = "000000"

        let manager = AuthenticationManager(
            service: AlwaysFailingAuthService(), keychain: .standard, client: APIClient())
        await viewModel.submit(using: manager)

        XCTAssertEqual(viewModel.errorMessage, "Your session has expired. Please sign in again.")
        XCTAssertFalse(viewModel.isSubmitting)
    }
}

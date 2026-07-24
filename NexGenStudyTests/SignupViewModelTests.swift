import XCTest
@testable import NexGenStudy

@MainActor
final class SignupViewModelTests: XCTestCase {

    private func filledViewModel() -> SignupViewModel {
        let viewModel = SignupViewModel()
        viewModel.fullName = "Alex Morgan"
        viewModel.email = "a@b.com"
        viewModel.password = "Passw0rd"
        viewModel.hasAcceptedTerms = true
        return viewModel
    }

    func testRequiresEveryFieldAndTheConsentBox() {
        let viewModel = filledViewModel()
        XCTAssertTrue(viewModel.canSubmit)

        viewModel.hasAcceptedTerms = false
        XCTAssertFalse(viewModel.canSubmit)
    }

    func testRequiresAFullNameOfAtLeastTwoCharacters() {
        let viewModel = filledViewModel()
        viewModel.fullName = "A"
        XCTAssertFalse(viewModel.canSubmit)
    }

    func testRejectsAPasswordThatFailsTheServerPolicy() async {
        let viewModel = filledViewModel()
        viewModel.password = "password"

        await viewModel.submit(using: AuthenticationManager(
            service: AlwaysFailingAuthService(), keychain: .standard, client: APIClient()))

        XCTAssertEqual(viewModel.errorMessage, "Password must include an uppercase letter.")
    }

    func testRejectsAnInvalidEmailBeforeSubmitting() async {
        let viewModel = filledViewModel()
        viewModel.email = "nope"

        await viewModel.submit(using: AuthenticationManager(
            service: AlwaysFailingAuthService(), keychain: .standard, client: APIClient()))

        XCTAssertEqual(viewModel.errorMessage, "Enter a valid email address.")
    }

    func testSurfacesTheServerMessageOnFailure() async {
        let viewModel = filledViewModel()

        await viewModel.submit(using: AuthenticationManager(
            service: AlwaysFailingAuthService(), keychain: .standard, client: APIClient()))

        XCTAssertEqual(viewModel.errorMessage, "Invalid email or password.")
    }
}

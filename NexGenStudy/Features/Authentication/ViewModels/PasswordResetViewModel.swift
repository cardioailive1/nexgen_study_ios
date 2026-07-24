import Foundation

@MainActor
final class PasswordResetViewModel: ObservableObject {

    enum Stage: Equatable {
        case requestLink
        case enterToken
        case done
    }

    @Published var email = ""
    @Published var token = ""
    @Published var newPassword = ""
    @Published private(set) var stage: Stage = .requestLink
    @Published private(set) var errorMessage: String?
    @Published private(set) var noticeMessage: String?
    @Published private(set) var isSubmitting = false

    private let service: AuthAPIServicing

    init(service: AuthAPIServicing = AuthAPIService()) {
        self.service = service
    }

    func requestLink() async {
        let trimmed = email.trimmingCharacters(in: .whitespaces)
        guard EmailValidator.isValid(trimmed) else {
            errorMessage = "Enter a valid email address."
            return
        }

        errorMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }

        do {
            try await service.forgotPassword(email: trimmed)
            // The server answers 200 whether or not the account exists, to stop
            // email enumeration. The UI must not reveal more than that.
            noticeMessage = "If an account exists with that email, a reset link has been sent."
            stage = .enterToken
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
                ?? "Something went wrong. Please try again."
        }
    }

    func submitNewPassword() async {
        if let policyError = PasswordPolicy.validate(newPassword) {
            errorMessage = policyError
            return
        }

        errorMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }

        do {
            try await service.resetPassword(token: token.trimmingCharacters(in: .whitespaces),
                                            password: newPassword)
            noticeMessage = "Password updated. You can sign in now."
            stage = .done
        } catch {
            // Keep the user on the token-entry screen so they can retry.
            stage = .enterToken
            errorMessage = (error as? LocalizedError)?.errorDescription
                ?? "Something went wrong. Please try again."
        }
    }
}

import Foundation

@MainActor
final class SignupViewModel: ObservableObject {
    @Published var fullName = ""
    @Published var email = ""
    @Published var password = ""
    @Published var hasAcceptedTerms = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var isSubmitting = false

    var canSubmit: Bool {
        fullName.trimmingCharacters(in: .whitespaces).count >= 2
            && !email.trimmingCharacters(in: .whitespaces).isEmpty
            && !password.isEmpty
            && hasAcceptedTerms
            && !isSubmitting
    }

    func submit(using manager: AuthenticationManager) async {
        let trimmedEmail = email.trimmingCharacters(in: .whitespaces)
        let trimmedName  = fullName.trimmingCharacters(in: .whitespaces)

        guard EmailValidator.isValid(trimmedEmail) else {
            errorMessage = "Enter a valid email address."
            return
        }
        if let policyError = PasswordPolicy.validate(password) {
            errorMessage = policyError
            return
        }

        errorMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }

        do {
            try await manager.signUp(email: trimmedEmail, password: password, fullName: trimmedName)
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
                ?? "Something went wrong. Please try again."
        }
    }
}

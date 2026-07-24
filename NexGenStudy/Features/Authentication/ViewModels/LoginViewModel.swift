import Foundation

@MainActor
final class LoginViewModel: ObservableObject {
    @Published var email = ""
    @Published var password = ""
    @Published private(set) var errorMessage: String?
    @Published private(set) var isSubmitting = false

    var canSubmit: Bool {
        !email.trimmingCharacters(in: .whitespaces).isEmpty
            && !password.trimmingCharacters(in: .whitespaces).isEmpty
            && !isSubmitting
    }

    func submit(using manager: AuthenticationManager) async {
        let trimmedEmail = email.trimmingCharacters(in: .whitespaces)
        guard EmailValidator.isValid(trimmedEmail) else {
            errorMessage = "Enter a valid email address."
            return
        }

        errorMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }

        do {
            try await manager.signIn(email: trimmedEmail, password: password)
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
                ?? "Something went wrong. Please try again."
        }
    }
}

/// Minimal structural check. The server is the authority; this only stops an
/// obviously malformed address from costing a round trip.
enum EmailValidator {
    static func isValid(_ email: String) -> Bool {
        guard let at = email.firstIndex(of: "@"), at != email.startIndex else { return false }
        let domain = email[email.index(after: at)...]
        return domain.contains(".")
            && !domain.hasPrefix(".")
            && !domain.hasSuffix(".")
            && !domain.contains("@")
    }
}

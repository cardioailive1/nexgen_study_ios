import Foundation

/// Mirrors the server validator: min 8 characters with a lowercase letter, an
/// uppercase letter and a digit. Checked client-side so the user sees the rule
/// before a round trip, not as a 400.
enum PasswordPolicy {
    /// Returns nil when the password is acceptable, otherwise the reason.
    static func validate(_ password: String) -> String? {
        guard password.count >= AppConfig.minPasswordLength else {
            return "Password must be at least \(AppConfig.minPasswordLength) characters."
        }
        guard password.rangeOfCharacter(from: .lowercaseLetters) != nil else {
            return "Password must include a lowercase letter."
        }
        guard password.rangeOfCharacter(from: .uppercaseLetters) != nil else {
            return "Password must include an uppercase letter."
        }
        guard password.rangeOfCharacter(from: .decimalDigits) != nil else {
            return "Password must include a number."
        }
        return nil
    }
}

import SwiftUI
import Combine

@MainActor
class AuthManager: ObservableObject {
    static let shared = AuthManager()

    @Published var user: User? = nil
    @Published var isLoading: Bool = true
    @Published var requiresMFA: Bool = false
    @Published var pendingEmail: String = ""
    @Published var pendingPassword: String = ""

    var isSignedIn: Bool { user != nil }

    func checkSession() async {
        isLoading = true
        defer { isLoading = false }
        do {
            user = try await APIService.shared.me()
        } catch {
            user = nil
        }
    }

    func signIn(email: String, password: String, mfaCode: String? = nil) async throws {
        let response = try await APIService.shared.login(email: email, password: password, mfaCode: mfaCode)
        if response.requiresMfa == true {
            pendingEmail = email
            pendingPassword = password
            requiresMFA = true
            return
        }
        if let error = response.error { throw APIError.serverError(error) }
        user = response.user
        requiresMFA = false
    }

    func signUp(fullName: String, email: String, password: String) async throws -> String {
        let response = try await APIService.shared.register(fullName: fullName, email: email, password: password)
        if let error = response.error { throw APIError.serverError(error) }
        if let errors = response.errors, let first = errors.first { throw APIError.serverError(first.msg) }
        return response.message ?? "Account created! Please verify your email, then sign in."
    }

    func signOut() async {
        try? await APIService.shared.logout()
        user = nil
    }

    func verifyMFA(code: String) async throws {
        try await signIn(email: pendingEmail, password: pendingPassword, mfaCode: code)
    }
}

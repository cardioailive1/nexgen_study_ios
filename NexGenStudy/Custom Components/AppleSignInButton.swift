import SwiftUI
import AuthenticationServices
import CryptoKit

/// "Sign in with Apple" using Apple's native button. Self-contained: runs the
/// authorization, hands the identity token to `AuthenticationManager`, and
/// shows its own error inline. Drop it into any auth screen.
///
/// Requires the "Sign in with Apple" capability on the app target (adds the
/// `com.apple.developer.applesignin` entitlement).
struct AppleSignInButton: View {
    @EnvironmentObject private var authManager: AuthenticationManager

    /// Raw nonce sent to our backend; its SHA256 goes to Apple. The backend
    /// compares the token's `nonce` claim against this to block replay.
    @State private var rawNonce = Self.makeNonce()
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: Spacing.md) {
            InlineErrorBanner(message: errorMessage)

            Text("Or sign in with:")
                .font(AppFont.caption())
                .foregroundStyle(AppColor.dim)

            SignInWithAppleButton(.signIn) { request in
                request.requestedScopes = [.fullName, .email]
                request.nonce = Self.sha256(rawNonce)
            } onCompletion: { result in
                handle(result)
            }
            .signInWithAppleButtonStyle(.black)
            .frame(height: 50)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .frame(maxWidth: .infinity)
    }

    private func handle(_ result: Result<ASAuthorization, Error>) {
        errorMessage = nil
        switch result {
        case let .success(auth):
            guard
                let credential = auth.credential as? ASAuthorizationAppleIDCredential,
                let tokenData = credential.identityToken,
                let identityToken = String(data: tokenData, encoding: .utf8)
            else {
                errorMessage = "Apple didn't return a valid token. Please try again."
                return
            }
            // `fullName` and `email` arrive only on the very first authorization.
            let fullName = credential.fullName.map(PersonNameComponentsFormatter().string(from:))
            Task {
                do {
                    try await authManager.signInWithApple(
                        identityToken: identityToken,
                        rawNonce: rawNonce,
                        fullName: fullName?.isEmpty == false ? fullName : nil,
                        email: credential.email
                    )
                } catch {
                    errorMessage = (error as? LocalizedError)?.errorDescription
                        ?? "Couldn't sign in with Apple. Please try again."
                    rawNonce = Self.makeNonce() // fresh nonce for the next attempt
                }
            }
        case let .failure(error):
            // User-cancelled is not an error worth showing.
            if (error as? ASAuthorizationError)?.code == .canceled { return }
            errorMessage = "Couldn't sign in with Apple. Please try again."
        }
    }

    private static func makeNonce() -> String {
        var bytes = [UInt8](repeating: 0, count: 32)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        return Data(bytes).base64EncodedString()
    }

    private static func sha256(_ input: String) -> String {
        SHA256.hash(data: Data(input.utf8))
            .map { String(format: "%02x", $0) }
            .joined()
    }
}

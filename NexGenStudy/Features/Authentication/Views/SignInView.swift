import SwiftUI

/// Email + password sign-in. MFA, when required, is handled by the router
/// switching to `MFAView` — this screen does not know about it.
struct SignInView: View {
    @EnvironmentObject private var authManager: AuthenticationManager
    @StateObject private var viewModel = LoginViewModel()

    let onForgotPassword: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            InlineErrorBanner(message: viewModel.errorMessage)

            CustomTextField(
                title: "Email",
                placeholder: "you@email.com",
                text: $viewModel.email,
                keyboard: .emailAddress,
                contentType: .username
            )

            CustomSecureField(
                title: "Password",
                placeholder: "Your password",
                text: $viewModel.password
            )

            PrimaryButton(
                title: "Sign in",
                isLoading: viewModel.isSubmitting,
                isEnabled: viewModel.canSubmit
            ) {
                Task { await viewModel.submit(using: authManager) }
            }

            Button("Forgot your password?", action: onForgotPassword)
                .font(AppFont.caption())
                .foregroundStyle(AppColor.accent)
                .frame(maxWidth: .infinity, alignment: .center)

            AppleSignInButton()
        }
        .textInputAutocapitalization(.never)
        .autocorrectionDisabled()
    }
}

#Preview {
    SignInView(onForgotPassword: {})
        .padding()
        .background(AppColor.background)
        .environmentObject(DIContainer.shared.authManager)
}

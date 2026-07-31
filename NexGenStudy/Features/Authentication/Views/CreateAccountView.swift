import SwiftUI

/// Free sign-up. The server creates the account without a session, so
/// `AuthenticationManager.signUp` signs in immediately afterwards.
struct CreateAccountView: View {
    @EnvironmentObject private var authManager: AuthenticationManager
    @StateObject private var viewModel = SignupViewModel()

    let onShowPrivacyPolicy: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            InlineErrorBanner(message: viewModel.errorMessage)

            CustomTextField(
                title: "Full Name",
                placeholder: "Alex Morgan",
                text: $viewModel.fullName,
                contentType: .name
            )

            CustomTextField(
                title: "Email",
                placeholder: "you@email.com",
                text: $viewModel.email,
                keyboard: .emailAddress,
                contentType: .username
            )

            CustomSecureField(
                title: "Password",
                placeholder: "Create a password",
                text: $viewModel.password,
                hint: AppConfig.passwordHint
            )

            Toggle(isOn: $viewModel.hasAcceptedTerms) {
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text("I agree to the Terms and Privacy Policy, and consent to my study inputs being processed by AI.")
                        .font(AppFont.caption())
                        .foregroundStyle(AppColor.dim)
                    Button("Read the privacy policy", action: onShowPrivacyPolicy)
                        .font(AppFont.caption())
                        .foregroundStyle(AppColor.accent)
                }
            }
            .tint(AppColor.accent)

            PrimaryButton(
                title: "Create Free Account",
                isLoading: viewModel.isSubmitting,
                isEnabled: viewModel.canSubmit
            ) {
                Task { await viewModel.submit(using: authManager) }
            }

            AppleSignInButton()
        }
        .textInputAutocapitalization(.never)
        .autocorrectionDisabled()
    }
}

#Preview {
    CreateAccountView(onShowPrivacyPolicy: {})
        .padding()
        .background(AppColor.background)
        .environmentObject(DIContainer.shared.authManager)
}

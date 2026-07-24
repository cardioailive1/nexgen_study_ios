import SwiftUI

/// Two-stage reset: request the emailed link, then paste the token it carries.
/// A universal link would remove the paste step; deliberately deferred.
struct ForgotPasswordView: View {
    @StateObject private var viewModel = PasswordResetViewModel()

    let onDone: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            Text("Reset your password")
                .font(AppFont.title())
                .foregroundStyle(AppColor.text)

            InlineErrorBanner(message: viewModel.errorMessage)

            if let notice = viewModel.noticeMessage {
                Text(notice)
                    .font(AppFont.caption())
                    .foregroundStyle(AppColor.dim)
            }

            switch viewModel.stage {
            case .requestLink:
                CustomTextField(
                    title: "Email",
                    placeholder: "you@email.com",
                    text: $viewModel.email,
                    keyboard: .emailAddress,
                    contentType: .username
                )
                PrimaryButton(title: "Send reset link",
                              isLoading: viewModel.isSubmitting) {
                    Task { await viewModel.requestLink() }
                }

            case .enterToken:
                CustomTextField(
                    title: "Reset token",
                    placeholder: "Paste the token from the email",
                    text: $viewModel.token,
                    hint: "The link is valid for one hour."
                )
                CustomSecureField(
                    title: "New password",
                    placeholder: "Create a new password",
                    text: $viewModel.newPassword,
                    hint: AppConfig.passwordHint
                )
                PrimaryButton(title: "Update password",
                              isLoading: viewModel.isSubmitting) {
                    Task { await viewModel.submitNewPassword() }
                }

            case .done:
                PrimaryButton(title: "Back to sign in", action: onDone)
            }

            Button("Cancel", action: onDone)
                .font(AppFont.caption())
                .foregroundStyle(AppColor.muted)
                .frame(maxWidth: .infinity, alignment: .center)
        }
        .padding(Spacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(AppColor.backgroundGradient.ignoresSafeArea())
        .textInputAutocapitalization(.never)
        .autocorrectionDisabled()
    }
}

#Preview {
    ForgotPasswordView(onDone: {})
}

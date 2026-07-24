import SwiftUI

/// Second factor. The server treats this as a re-submission of the original
/// login, so `AuthenticationManager` replays the held credentials with the code.
struct MFAView: View {
    @EnvironmentObject private var authManager: AuthenticationManager
    @StateObject private var viewModel = MFAViewModel()
    @FocusState private var isCodeFocused: Bool

    var body: some View {
        VStack(spacing: Spacing.xl) {
            NexGenLogoMark()

            VStack(spacing: Spacing.sm) {
                Text("Two-factor authentication")
                    .font(AppFont.title())
                    .foregroundStyle(AppColor.text)
                Text("Enter the 6-digit code from your authenticator app.")
                    .font(AppFont.caption())
                    .foregroundStyle(AppColor.dim)
                    .multilineTextAlignment(.center)
            }

            InlineErrorBanner(message: viewModel.errorMessage)

            TextField("000000", text: $viewModel.code)
                .font(.system(size: 28, weight: .regular, design: .monospaced))
                .kerning(8)
                .multilineTextAlignment(.center)
                .keyboardType(.numberPad)
                .textContentType(.oneTimeCode)
                .focused($isCodeFocused)
                .padding(Spacing.lg)
                .background(AppColor.surface)
                .clipShape(RoundedRectangle(cornerRadius: Radius.md))
                .overlay(
                    RoundedRectangle(cornerRadius: Radius.md)
                        .stroke(AppColor.borderMid, lineWidth: 1)
                )
                .onChange(of: viewModel.code) { _, newValue in
                    viewModel.code = String(newValue.filter(\.isNumber).prefix(6))
                }

            PrimaryButton(
                title: "Verify",
                isLoading: viewModel.isSubmitting,
                isEnabled: viewModel.canSubmit
            ) {
                Task { await viewModel.submit(using: authManager) }
            }

            Button("Cancel") { authManager.cancelMFAChallenge() }
                .font(AppFont.caption())
                .foregroundStyle(AppColor.muted)
        }
        .padding(Spacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColor.backgroundGradient.ignoresSafeArea())
        .onAppear { isCodeFocused = true }
    }
}

#Preview {
    MFAView().environmentObject(DIContainer.shared.authManager)
}

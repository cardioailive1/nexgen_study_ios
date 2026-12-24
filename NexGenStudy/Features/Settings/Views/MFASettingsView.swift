import SwiftUI

/// Enrol in or disable two-factor authentication.
struct MFASettingsView: View {
    let isEnabled: Bool

    @EnvironmentObject private var authManager: AuthenticationManager
    @StateObject private var viewModel = MFASettingsViewModel()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.lg) {
                    if let error = viewModel.errorMessage { InlineErrorBanner(message: error) }

                    switch viewModel.stage {
                    case .idle:
                        isEnabled ? AnyView(disableSection) : AnyView(enableStart)
                    case .enrolling:
                        enrolSection
                    case .showingBackupCodes:
                        backupSection
                    }
                }
                .padding(Spacing.lg)
            }
            .background(AppColor.backgroundGradient.ignoresSafeArea())
            .navigationTitle("Two-Factor Auth")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() }.foregroundStyle(AppColor.cyan) } }
            .brandNavigationBar(showsThemeToggle: false)
        }
    }

    private var enableStart: some View {
        VStack(spacing: Spacing.lg) {
            Text("Add a second layer of security with an authenticator app (Google Authenticator, Authy, 1Password).")
                .font(AppFont.callout())
                .foregroundStyle(AppColor.dim)
                .multilineTextAlignment(.center)
            PrimaryButton(title: "Enable MFA", isLoading: viewModel.isBusy) {
                Task { await viewModel.beginEnrolment() }
            }
        }
    }

    private var enrolSection: some View {
        VStack(spacing: Spacing.lg) {
            Text("Scan this with your authenticator app.")
                .font(AppFont.callout())
                .foregroundStyle(AppColor.dim)
            if let qr = QRCodeGenerator.image(from: viewModel.otpauthURL) {
                Image(uiImage: qr)
                    .interpolation(.none)
                    .resizable()
                    .frame(width: 200, height: 200)
                    .background(.white)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.md))
            }
            VStack(spacing: Spacing.xs) {
                Text("Or enter this key manually:")
                    .font(AppFont.caption())
                    .foregroundStyle(AppColor.muted)
                Text(viewModel.secret)
                    .font(AppFont.mono())
                    .foregroundStyle(AppColor.accent)
                    .textSelection(.enabled)
            }
            CustomTextField(title: "6-digit code", placeholder: "000000", text: $viewModel.code, keyboard: .numberPad)
            PrimaryButton(title: "Confirm & Enable", isLoading: viewModel.isBusy,
                          isEnabled: viewModel.code.count == 6) {
                Task { await viewModel.confirmEnrolment() }
            }
        }
    }

    private var backupSection: some View {
        VStack(spacing: Spacing.lg) {
            Text("MFA is on. Save these backup codes somewhere safe — each works once if you lose your authenticator.")
                .font(AppFont.callout())
                .foregroundStyle(AppColor.dim)
                .multilineTextAlignment(.center)
            VStack(alignment: .leading, spacing: Spacing.xs) {
                ForEach(viewModel.backupCodes, id: \.self) { code in
                    Text(code).font(AppFont.mono()).foregroundStyle(AppColor.text)
                }
            }
            .padding(Spacing.lg)
            .frame(maxWidth: .infinity)
            .background(AppColor.surface)
            .clipShape(RoundedRectangle(cornerRadius: Radius.md))
            PrimaryButton(title: "Done") {
                Task { await authManager.refreshCurrentUser(); dismiss() }
            }
        }
    }

    private var disableSection: some View {
        VStack(spacing: Spacing.lg) {
            Text("Enter a current authenticator code to turn MFA off.")
                .font(AppFont.callout())
                .foregroundStyle(AppColor.dim)
                .multilineTextAlignment(.center)
            CustomTextField(title: "6-digit code", placeholder: "000000", text: $viewModel.code, keyboard: .numberPad)
            PrimaryButton(title: "Disable MFA", isLoading: viewModel.isBusy,
                          isEnabled: viewModel.code.count == 6) {
                Task { if await viewModel.disable() { await authManager.refreshCurrentUser(); dismiss() } }
            }
        }
    }
}

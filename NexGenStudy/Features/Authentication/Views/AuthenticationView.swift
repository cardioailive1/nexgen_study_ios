import SwiftUI

/// Sign in / sign up tabs, plus the password reset sheet.
struct AuthenticationView: View {
    private enum Tab: String, CaseIterable {
        case signIn = "Sign In"
        case signUp = "Free Sign Up"
    }

    @State private var tab: Tab = .signUp
    @State private var isShowingPasswordReset = false

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.xl) {
                VStack(spacing: Spacing.sm) {
                    NexGenLogoMark(size: 56)
                    Text("NexGen Study")
                        .font(AppFont.title())
                        .foregroundStyle(AppColor.text)
                    Text("AI study notes, essays, flashcards and research support.")
                        .font(AppFont.caption())
                        .foregroundStyle(AppColor.dim)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, Spacing.xxl)

                Picker("", selection: $tab) {
                    ForEach(Tab.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)

                switch tab {
                case .signIn:
                    SignInView { isShowingPasswordReset = true }
                case .signUp:
                    // P6: open PrivacyPolicyView from the consent link.
                    CreateAccountView(onShowPrivacyPolicy: {})
                }
            }
            .padding(Spacing.xl)
        }
        .background(AppColor.backgroundGradient.ignoresSafeArea())
        .sheet(isPresented: $isShowingPasswordReset) {
            ForgotPasswordView { isShowingPasswordReset = false }
        }
    }
}

#Preview {
    AuthenticationView().environmentObject(DIContainer.shared.authManager)
}

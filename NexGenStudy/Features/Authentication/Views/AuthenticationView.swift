import SwiftUI

/// Signed-out entry: a navy welcome screen, then the sign-in or create-account
/// form. The password reset sheet opens from sign-in.
struct AuthenticationView: View {
    private enum Step: Hashable {
        case welcome, signIn, signUp
    }

    @State private var step: Step = .welcome
    @State private var isShowingPasswordReset = false
    @State private var isShowingPrivacy = false

    var body: some View {
        Group {
            switch step {
            case .welcome: welcome
            case .signIn, .signUp: form
            }
        }
        .animation(.easeInOut(duration: 0.25), value: step)
        .sheet(isPresented: $isShowingPasswordReset) {
            ForgotPasswordView { isShowingPasswordReset = false }
        }
        .sheet(isPresented: $isShowingPrivacy) { PrivacyPolicyView() }
    }

    // MARK: - Welcome

    private var welcome: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Spacer()
                ThemeToggleButton()
            }

            Spacer()

            NexGenLogoMark(size: 72, glow: true)
                .padding(.bottom, Spacing.xl)
            Eyebrow(text: "Corverxis Technologies")
                .padding(.bottom, Spacing.sm)
            Text("Study smarter\nwith ")
                .foregroundColor(.white)
            + Text("NexGen Pro.")
                .foregroundColor(AppColor.cyan)

            Text("Notes, essays, flashcards, slides and research help, built for students.")
                .font(.system(size: 16))
                .foregroundStyle(Color(hex: 0xB9DCEB))
                .padding(.top, Spacing.md)

            Spacer()

            VStack(spacing: Spacing.md) {
                PrimaryButton(title: "Create account") { step = .signUp }
                Button { step = .signIn } label: {
                    Text("I already have an account")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(AppColor.cyan.opacity(0.45), lineWidth: 1)
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .font(.system(size: 34, weight: .heavy))
        .padding(.horizontal, Spacing.xl)
        .padding(.vertical, Spacing.lg)
        .background(welcomeBackground.ignoresSafeArea())
        .environment(\.colorScheme, .dark)
    }

    private var welcomeBackground: some View {
        ZStack {
            AppColor.navy
            RadialGradient(colors: [AppColor.cyan.opacity(0.22), .clear],
                           center: .topTrailing, startRadius: 0, endRadius: 420)
        }
    }

    // MARK: - Forms

    private var form: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xl) {
                HStack {
                    Button { step = .welcome } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(AppColor.text)
                            .frame(width: 40, height: 40)
                            .background(AppColor.surface)
                            .clipShape(Circle())
                            .overlay(Circle().strokeBorder(AppColor.borderMid, lineWidth: 1))
                    }
                    .accessibilityLabel("Back")
                    Spacer()
                    NexGenLogoMark(size: 32)
                    Spacer()
                    ThemeToggleButton()
                }

                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(step == .signIn ? "Welcome back" : "Create your account")
                        .font(.system(size: 28, weight: .heavy))
                        .foregroundStyle(AppColor.text)
                    Text(step == .signIn ? "Sign in to pick up where you left off." : "It takes less than a minute.")
                        .font(AppFont.callout())
                        .foregroundStyle(AppColor.dim)
                }

                if step == .signIn {
                    SignInView { isShowingPasswordReset = true }
                } else {
                    CreateAccountView(onShowPrivacyPolicy: { isShowingPrivacy = true })
                }

                Button {
                    step = (step == .signIn) ? .signUp : .signIn
                } label: {
                    (Text(step == .signIn ? "New to NexGen Study? " : "Already have an account? ")
                        .foregroundColor(AppColor.dim)
                     + Text(step == .signIn ? "Create an account" : "Sign in")
                        .foregroundColor(AppColor.accent)
                        .bold())
                    .font(AppFont.callout())
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
            }
            .padding(Spacing.xl)
        }
        .background(AppColor.background.ignoresSafeArea())
    }
}

#Preview {
    AuthenticationView().environmentObject(DIContainer.shared.authManager)
}

import SwiftUI

struct AuthView: View {
    @State private var isSignUp = true

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 28) {
                    // Logo + branding
                    VStack(spacing: 10) {
                        HexagonLogo()
                            .frame(width: 72, height: 72)

                        VStack(spacing: 4) {
                            Text("NexGen Study")
                                .font(.largeTitle.bold())
                            Text("Corverxis Technologies")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .tracking(1)
                        }

                        Text("Your AI academic companion for undergraduates, Master's and PhD students.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                    .padding(.top, 40)

                    // Tab switcher
                    Picker("Auth Mode", selection: $isSignUp) {
                        Text("Create Account").tag(true)
                        Text("Sign In").tag(false)
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)

                    if isSignUp {
                        SignUpForm(onSwitch: { isSignUp = false })
                    } else {
                        SignInForm(onSwitch: { isSignUp = true })
                    }

                    // Features preview
                    if isSignUp {
                        VStack(alignment: .leading, spacing: 10) {
                            FeatureRow(icon: "note.text",     text: "Study notes, essays, literature reviews")
                            FeatureRow(icon: "bolt.fill",     text: "Flashcards & real PowerPoint slides")
                            FeatureRow(icon: "flask.fill",    text: "STEM problem solving & proofs")
                            FeatureRow(icon: "testtube.2",    text: "NexGen Notebook — grounded document AI")
                        }
                        .padding(.horizontal)
                        .padding(.bottom, 30)
                    }
                }
            }
            .background(Color.background)
        }
    }
}

// MARK: - Sign Up
struct SignUpForm: View {
    let onSwitch: () -> Void

    @EnvironmentObject var authManager: AuthManager
    @State private var fullName = ""
    @State private var email = ""
    @State private var password = ""
    @State private var isLoading = false
    @State private var errorMessage = ""
    @State private var successMessage = ""
    @State private var agreedToTerms = false

    var body: some View {
        VStack(spacing: 14) {
            if !errorMessage.isEmpty {
                ErrorBanner(message: errorMessage)
            }
            if !successMessage.isEmpty {
                SuccessBanner(message: successMessage)
            }

            AuthField(label: "Full Name", placeholder: "Alex Morgan", text: $fullName)
            AuthField(label: "Email Address", placeholder: "you@email.com", text: $email, keyboard: .emailAddress)
            AuthField(label: "Password", placeholder: "Min. 8 chars, uppercase & number", text: $password, isSecure: true)

            // Terms
            HStack(alignment: .top, spacing: 10) {
                Toggle("", isOn: $agreedToTerms)
                    .labelsHidden()
                    .tint(.accent)
                Text("I agree to the **Terms of Service** and **Privacy Policy**")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Button {
                Task { await signUp() }
            } label: {
                HStack {
                    if isLoading { ProgressView().tint(Color.background) }
                    Text(isLoading ? "Creating account..." : "Create Free Account")
                        .fontWeight(.bold)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.accent)
                .foregroundStyle(Color.background)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .disabled(isLoading)

            HStack {
                Text("Already have an account?")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Button("Sign in") { onSwitch() }
                    .font(.caption.bold())
                    .foregroundStyle(.accent)
            }

            Text("7-day free trial · No credit card required")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal)
    }

    func signUp() async {
        errorMessage = ""
        successMessage = ""
        guard !fullName.isEmpty else { errorMessage = "Please enter your full name."; return }
        guard email.contains("@") else { errorMessage = "Please enter a valid email address."; return }
        guard password.count >= 8 else { errorMessage = "Password must be at least 8 characters."; return }
        guard agreedToTerms else { errorMessage = "Please agree to the Terms of Service."; return }

        isLoading = true
        defer { isLoading = false }

        do {
            let message = try await authManager.signUp(fullName: fullName, email: email, password: password)
            successMessage = message
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

// MARK: - Sign In
struct SignInForm: View {
    let onSwitch: () -> Void

    @EnvironmentObject var authManager: AuthManager
    @State private var email = ""
    @State private var password = ""
    @State private var isLoading = false
    @State private var errorMessage = ""
    @State private var showForgotPassword = false

    var body: some View {
        VStack(spacing: 14) {
            if !errorMessage.isEmpty {
                ErrorBanner(message: errorMessage)
            }

            AuthField(label: "Email Address", placeholder: "you@email.com", text: $email, keyboard: .emailAddress)
            AuthField(label: "Password", placeholder: "Your password", text: $password, isSecure: true)

            Button {
                Task { await signIn() }
            } label: {
                HStack {
                    if isLoading { ProgressView().tint(Color.background) }
                    Text(isLoading ? "Signing in..." : "Sign In")
                        .fontWeight(.bold)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.accent)
                .foregroundStyle(Color.background)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .disabled(isLoading)

            HStack {
                Button("Forgot password?") { showForgotPassword = true }
                    .font(.caption)
                    .foregroundStyle(.accent)
                Spacer()
                Button("Create account") { onSwitch() }
                    .font(.caption.bold())
                    .foregroundStyle(.accent)
            }
        }
        .padding(.horizontal)
        .sheet(isPresented: $showForgotPassword) {
            ForgotPasswordView()
        }
    }

    func signIn() async {
        errorMessage = ""
        guard email.contains("@") else { errorMessage = "Please enter a valid email."; return }
        guard !password.isEmpty else { errorMessage = "Please enter your password."; return }

        isLoading = true
        defer { isLoading = false }

        do {
            try await authManager.signIn(email: email, password: password)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

// MARK: - Forgot Password
struct ForgotPasswordView: View {
    @Environment(\.dismiss) var dismiss
    @State private var email = ""
    @State private var isLoading = false
    @State private var message = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text("Enter your email address and we'll send you a reset link.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                AuthField(label: "Email Address", placeholder: "you@email.com", text: $email, keyboard: .emailAddress)

                if !message.isEmpty {
                    SuccessBanner(message: message)
                }

                Button {
                    Task {
                        isLoading = true
                        let r = try? await APIService.shared.forgotPassword(email: email)
                        message = r?.message ?? "If an account exists, a reset link has been sent."
                        isLoading = false
                    }
                } label: {
                    Text(isLoading ? "Sending..." : "Send Reset Link")
                        .fontWeight(.bold)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.accent)
                        .foregroundStyle(Color.background)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .disabled(isLoading)

                Spacer()
            }
            .padding()
            .background(Color.background)
            .navigationTitle("Reset Password")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}

// MARK: - MFA Verify
struct MFAVerifyView: View {
    @EnvironmentObject var authManager: AuthManager
    @State private var code = ""
    @State private var isLoading = false
    @State private var errorMessage = ""

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "lock.shield.fill")
                .font(.system(size: 60))
                .foregroundStyle(.accent)

            VStack(spacing: 8) {
                Text("Two-Factor Verification")
                    .font(.title2.bold())
                Text("Enter the 6-digit code from your authenticator app")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            TextField("000000", text: $code)
                .keyboardType(.numberPad)
                .font(.system(size: 32, weight: .bold, design: .monospaced))
                .multilineTextAlignment(.center)
                .padding()
                .background(Color.surface)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .onChange(of: code) { _, new in
                    code = String(new.filter { $0.isNumber }.prefix(6))
                }

            if !errorMessage.isEmpty {
                ErrorBanner(message: errorMessage)
            }

            Button {
                Task { await verify() }
            } label: {
                Text(isLoading ? "Verifying..." : "Verify")
                    .fontWeight(.bold)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(code.count == 6 ? Color.accent : Color.surface)
                    .foregroundStyle(code.count == 6 ? Color.background : Color.secondary)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .disabled(code.count != 6 || isLoading)

            Button("Cancel — Sign out") {
                Task { await authManager.signOut() }
            }
            .font(.caption)
            .foregroundStyle(.secondary)

            Spacer()
        }
        .padding(.horizontal, 32)
        .background(Color.background)
    }

    func verify() async {
        isLoading = true
        defer { isLoading = false }
        do {
            try await authManager.verifyMFA(code: code)
        } catch {
            errorMessage = error.localizedDescription
            code = ""
        }
    }
}

// MARK: - Components
struct AuthField: View {
    let label: String
    let placeholder: String
    @Binding var text: String
    var keyboard: UIKeyboardType = .default
    var isSecure: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label.uppercased())
                .font(.caption2.bold())
                .foregroundStyle(.secondary)
                .tracking(1)
            Group {
                if isSecure {
                    SecureField(placeholder, text: $text)
                } else {
                    TextField(placeholder, text: $text)
                        .keyboardType(keyboard)
                        .autocapitalization(keyboard == .emailAddress ? .none : .words)
                        .autocorrectionDisabled(keyboard == .emailAddress)
                }
            }
            .padding(12)
            .background(Color.surface)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.border, lineWidth: 1))
        }
    }
}

struct FeatureRow: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(.accent)
                .frame(width: 20)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}

struct SuccessBanner: View {
    let message: String
    var body: some View {
        HStack {
            Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
            Text(message).font(.subheadline).foregroundStyle(.green)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.green.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

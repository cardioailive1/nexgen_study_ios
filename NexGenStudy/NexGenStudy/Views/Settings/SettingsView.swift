import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var authManager: AuthManager
    @State private var showMFA = false
    @State private var showUpgrade = false
    @State private var showDeleteConfirm = false

    var body: some View {
        NavigationStack {
            List {
                // Profile section
                Section {
                    HStack(spacing: 14) {
                        Circle()
                            .fill(Color.accent.opacity(0.2))
                            .frame(width: 52, height: 52)
                            .overlay(
                                Text(String(authManager.user?.displayName.prefix(1) ?? "U"))
                                    .font(.title2.bold())
                                    .foregroundStyle(.accent)
                            )
                        VStack(alignment: .leading, spacing: 2) {
                            Text(authManager.user?.fullName ?? "")
                                .font(.headline)
                            Text(authManager.user?.email ?? "")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }

                // Plan section
                Section("Subscription") {
                    HStack {
                        Label("Current Plan", systemImage: "star.fill")
                        Spacer()
                        Text(planLabel)
                            .font(.subheadline)
                            .foregroundStyle(planColor)
                            .bold()
                    }

                    if !(authManager.user?.isPaid ?? false) {
                        Button {
                            showUpgrade = true
                        } label: {
                            Label("Upgrade to Scholar or Researcher", systemImage: "arrow.up.circle.fill")
                                .foregroundStyle(.accent)
                        }
                    }
                }

                // Security section
                Section("Security") {
                    Button {
                        showMFA = true
                    } label: {
                        HStack {
                            Label("Two-Factor Authentication", systemImage: "lock.shield")
                            Spacer()
                            Text(authManager.user?.mfaEnabled ?? false ? "On" : "Off")
                                .font(.caption)
                                .foregroundStyle(authManager.user?.mfaEnabled ?? false ? .green : .secondary)
                        }
                    }
                    .foregroundStyle(.primary)
                }

                // Stats section
                Section("Usage") {
                    HStack {
                        Label("Total Generations", systemImage: "sparkles")
                        Spacer()
                        Text("\(authManager.user?.totalGenerations ?? 0)")
                            .foregroundStyle(.secondary)
                    }
                }

                // About section
                Section("About") {
                    HStack {
                        Label("Version", systemImage: "info.circle")
                        Spacer()
                        Text("1.0.0")
                            .foregroundStyle(.secondary)
                    }
                    Link(destination: URL(string: "https://corverxis.com")!) {
                        Label("corverxis.com", systemImage: "globe")
                    }
                    Link(destination: URL(string: "mailto:support@corverxis.com")!) {
                        Label("support@corverxis.com", systemImage: "envelope")
                    }
                }

                // Sign out
                Section {
                    Button(role: .destructive) {
                        Task { await authManager.signOut() }
                    } label: {
                        Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Color.background)
            .navigationTitle("Account")
            .sheet(isPresented: $showMFA) {
                MFASettingsView()
            }
            .sheet(isPresented: $showUpgrade) {
                UpgradeView()
            }
        }
    }

    var planLabel: String {
        switch authManager.user?.plan {
        case "SCHOLAR":    return "Scholar"
        case "RESEARCHER": return "Researcher"
        default:           return "Trial"
        }
    }

    var planColor: Color {
        switch authManager.user?.plan {
        case "SCHOLAR":    return .accent
        case "RESEARCHER": return Color(hex: "9B79FF")
        default:           return .orange
        }
    }
}

// MARK: - MFA Settings
struct MFASettingsView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authManager: AuthManager
    @State private var isEnabled: Bool = false
    @State private var showEnroll = false
    @State private var showDisable = false
    @State private var qrURL: String = ""
    @State private var secret: String = ""
    @State private var code = ""
    @State private var isLoading = false
    @State private var errorMessage = ""
    @State private var successMessage = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 50))
                    .foregroundStyle(.accent)
                    .padding(.top, 20)

                VStack(spacing: 8) {
                    Text("Two-Factor Authentication")
                        .font(.title3.bold())
                    Text(isEnabled
                         ? "Your account is protected with MFA."
                         : "Add a second layer of security with Google Authenticator or Authy.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }

                if isEnabled {
                    StatusPill(text: "Enabled", color: .green)

                    Button(role: .destructive) { showDisable = true } label: {
                        Text("Disable MFA")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.red.opacity(0.1))
                            .foregroundStyle(.red)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .padding(.horizontal)
                } else {
                    Button {
                        Task { await startEnroll() }
                    } label: {
                        Text(isLoading ? "Setting up..." : "Enable MFA")
                            .fontWeight(.bold)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.accent)
                            .foregroundStyle(Color.background)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .disabled(isLoading)
                    .padding(.horizontal)
                }

                if !errorMessage.isEmpty { ErrorBanner(message: errorMessage).padding(.horizontal) }
                if !successMessage.isEmpty { SuccessBanner(message: successMessage).padding(.horizontal) }

                Spacer()
            }
            .background(Color.background)
            .navigationTitle("Security")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(isPresented: $showEnroll) {
                MFAEnrollView(qrURL: qrURL, secret: secret, onConfirm: { c in
                    Task { await confirmEnroll(code: c) }
                })
            }
            .alert("Disable MFA", isPresented: $showDisable) {
                TextField("6-digit code", text: $code).keyboardType(.numberPad)
                Button("Disable", role: .destructive) { Task { await disable() } }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Enter your authenticator code to disable MFA.")
            }
        }
        .task { isEnabled = authManager.user?.mfaEnabled ?? false }
    }

    func startEnroll() async {
        isLoading = true
        do {
            let r = try await APIService.shared.mfaSetup()
            qrURL = r.otpauth_url ?? ""
            secret = r.secret ?? ""
            showEnroll = true
        } catch { errorMessage = error.localizedDescription }
        isLoading = false
    }

    func confirmEnroll(code: String) async {
        do {
            let r = try await APIService.shared.mfaVerify(code: code)
            if let e = r.error { errorMessage = e; return }
            isEnabled = true
            successMessage = "MFA enabled successfully!"
            showEnroll = false
        } catch { errorMessage = error.localizedDescription }
    }

    func disable() async {
        do {
            let r = try await APIService.shared.mfaDisable(code: code)
            if let e = r.error { errorMessage = e; return }
            isEnabled = false
            successMessage = "MFA disabled."
        } catch { errorMessage = error.localizedDescription }
        code = ""
    }
}

struct MFAEnrollView: View {
    let qrURL: String
    let secret: String
    let onConfirm: (String) async -> Void

    @Environment(\.dismiss) var dismiss
    @State private var code = ""
    @State private var isLoading = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text("Scan with Google Authenticator or Authy")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                if let url = URL(string: "https://api.qrserver.com/v1/create-qr-code/?size=200x200&data=\(qrURL.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")") {
                    AsyncImage(url: url) { image in
                        image.resizable().scaledToFit()
                            .frame(width: 200, height: 200)
                            .background(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    } placeholder: {
                        ProgressView().frame(width: 200, height: 200)
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Manual entry code:").font(.caption).foregroundStyle(.secondary)
                    Text(secret)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.accent)
                        .padding(8)
                        .background(Color.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }

                TextField("Enter 6-digit code", text: $code)
                    .keyboardType(.numberPad)
                    .font(.system(size: 28, weight: .bold, design: .monospaced))
                    .multilineTextAlignment(.center)
                    .padding()
                    .background(Color.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .onChange(of: code) { _, new in code = String(new.filter { $0.isNumber }.prefix(6)) }

                Button {
                    isLoading = true
                    Task { await onConfirm(code); isLoading = false }
                } label: {
                    Text(isLoading ? "Confirming..." : "Confirm & Enable")
                        .fontWeight(.bold)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(code.count == 6 ? Color.accent : Color.surface)
                        .foregroundStyle(code.count == 6 ? Color.background : Color.secondary)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .disabled(code.count != 6 || isLoading)

                Spacer()
            }
            .padding()
            .background(Color.background)
            .navigationTitle("Scan QR Code")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

struct StatusPill: View {
    let text: String
    let color: Color

    var body: some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(text).font(.subheadline.bold()).foregroundStyle(color)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(color.opacity(0.12))
        .clipShape(Capsule())
    }
}

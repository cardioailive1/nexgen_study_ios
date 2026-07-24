import SwiftUI

/// The Account tab: profile, subscription, security, privacy, and sign out.
struct SettingsView: View {
    @EnvironmentObject private var authManager: AuthenticationManager

    @State private var showMFA = false
    @State private var showUpgrade = false
    @State private var showPrivacy = false
    @State private var showDelete = false
    @State private var shareItem: ShareItem?
    @State private var marketingConsent = false
    @State private var exportError: String?

    private let compliance = ComplianceAPIService()

    var body: some View {
        NavigationStack {
            List {
                profileSection
                subscriptionSection
                securitySection
                privacySection
                aboutSection
                signOutSection
            }
            .scrollContentBackground(.hidden)
            .background(AppColor.backgroundGradient.ignoresSafeArea())
            .navigationTitle("Account")
            .sheet(isPresented: $showMFA) {
                MFASettingsView(isEnabled: authManager.currentUser?.mfaEnabled ?? false)
            }
            .sheet(isPresented: $showUpgrade) { UpgradeWallView(message: nil) }
            .sheet(isPresented: $showPrivacy) { PrivacyPolicyView() }
            .sheet(isPresented: $showDelete) { DeleteAccountView() }
            .sheet(item: $shareItem) { ShareSheet(items: [$0.url]) }
        }
    }

    private var profileSection: some View {
        Section {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(authManager.currentUser?.fullName ?? "—")
                    .font(AppFont.headline()).foregroundStyle(AppColor.text)
                Text(authManager.currentUser?.email ?? "")
                    .font(AppFont.caption()).foregroundStyle(AppColor.muted)
            }
        }
        .listRowBackground(AppColor.surface)
    }

    private var subscriptionSection: some View {
        Section("Subscription") {
            HStack {
                Text("Plan")
                Spacer()
                Text(authManager.currentUser?.plan.displayName ?? "—").foregroundStyle(AppColor.accent)
            }
            if authManager.currentUser?.plan == .trial {
                Button { showUpgrade = true } label: {
                    Label("Upgrade", systemImage: "arrow.up.circle.fill").foregroundStyle(AppColor.accent)
                }
            }
        }
        .listRowBackground(AppColor.surface)
    }

    private var securitySection: some View {
        Section("Security") {
            Button { showMFA = true } label: {
                HStack {
                    Label("Two-Factor Authentication", systemImage: "lock.shield")
                    Spacer()
                    Text(authManager.currentUser?.mfaEnabled == true ? "On" : "Off")
                        .font(AppFont.caption())
                        .foregroundStyle(authManager.currentUser?.mfaEnabled == true ? AppColor.success : AppColor.muted)
                }
                .foregroundStyle(AppColor.text)
            }
        }
        .listRowBackground(AppColor.surface)
    }

    private var privacySection: some View {
        Section("Data & Privacy") {
            Toggle("Marketing emails", isOn: $marketingConsent)
                .tint(AppColor.accent)
                .onChange(of: marketingConsent) { _, newValue in
                    Task { try? await compliance.setMarketingConsent(newValue) }
                }
            Button { showPrivacy = true } label: {
                Label("Privacy Policy", systemImage: "hand.raised").foregroundStyle(AppColor.text)
            }
            Button { Task { await exportData() } } label: {
                Label("Export My Data", systemImage: "square.and.arrow.up").foregroundStyle(AppColor.text)
            }
            if let exportError {
                Text(exportError).font(AppFont.caption()).foregroundStyle(AppColor.danger)
            }
            Button(role: .destructive) { showDelete = true } label: {
                Label("Delete Account", systemImage: "trash")
            }
        }
        .listRowBackground(AppColor.surface)
    }

    private var aboutSection: some View {
        Section("About") {
            HStack { Text("Version"); Spacer(); Text("1.0.0").foregroundStyle(AppColor.muted) }
            Link(destination: URL(string: "https://corverxis.com")!) {
                Label("corverxis.com", systemImage: "globe").foregroundStyle(AppColor.text)
            }
        }
        .listRowBackground(AppColor.surface)
    }

    private var signOutSection: some View {
        Section {
            Button(role: .destructive) { Task { await authManager.signOut() } } label: {
                Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
            }
        }
        .listRowBackground(AppColor.surface)
    }

    private func exportData() async {
        exportError = nil
        do {
            let data = try await compliance.exportData()
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("nexgen-study-data-export.json")
            try data.write(to: url, options: .atomic)
            shareItem = ShareItem(url: url)
        } catch {
            exportError = (error as? LocalizedError)?.errorDescription ?? "Couldn't export your data."
        }
    }
}

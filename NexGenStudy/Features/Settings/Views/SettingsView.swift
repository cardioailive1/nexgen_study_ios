import SwiftUI

/// The Account tab: profile, plan & billing, privacy, about, and account actions.
struct SettingsView: View {
    @EnvironmentObject private var authManager: AuthenticationManager
    @EnvironmentObject private var subscriptions: SubscriptionManager

    @State private var showUpgrade = false
    @State private var showManage = false
    @State private var showPrivacy = false
    @State private var showDelete = false
    @State private var showMFA = false
    @State private var shareItem: ShareItem?
    @State private var exportError: String?

    private let compliance = ComplianceAPIService()

    var body: some View {
        NavigationStack {
            List {
                profileSection
                billingSection
                usageSection
                securitySection
                privacySection
                aboutSection
                accountSection
            }
            .scrollContentBackground(.hidden)
            .background(AppColor.backgroundGradient.ignoresSafeArea())
            .navigationTitle("Settings")
            .sheet(isPresented: $showUpgrade) { UpgradeWallView(message: nil) }
            .sheet(isPresented: $showPrivacy) { PrivacyPolicyView() }
            .sheet(isPresented: $showDelete) { DeleteAccountView() }
            .sheet(isPresented: $showMFA) {
                MFASettingsView(isEnabled: authManager.currentUser?.mfaEnabled ?? false)
            }
            .sheet(item: $shareItem) { ShareSheet(items: [$0.url]) }
            .manageSubscriptionsSheet(isPresented: $showManage)
            .task { await subscriptions.loadProducts() }
        }
    }

    // MARK: - Profile

    private var profileSection: some View {
        Section {
            VStack(spacing: Spacing.sm) {
                Text(initials)
                    .font(AppFont.title())
                    .foregroundStyle(AppColor.background)
                    .frame(width: 76, height: 76)
                    .background(AppColor.accentGradient)
                    .clipShape(Circle())
                Text(authManager.currentUser?.fullName ?? "—")
                    .font(AppFont.headline()).foregroundStyle(AppColor.text)
                Text(authManager.currentUser?.email ?? "")
                    .font(AppFont.caption()).foregroundStyle(AppColor.muted)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Spacing.sm)
        }
        .listRowBackground(Color.clear)
    }

    // MARK: - Plans & Billing

    private var billingSection: some View {
        Section("Plans & Billing") {
            HStack {
                Text("Current plan")
                Spacer()
                Text("\((subscriptions.currentPlan ?? authManager.currentUser?.plan)?.displayName ?? "—") plan")
                    .foregroundStyle(AppColor.accent)
            }
            renewalRow
            Button { showUpgrade = true } label: {
                Label("Change plan", systemImage: "arrow.up.right.square")
            }
            Button { showManage = true } label: {
                Label("Manage Subscription", systemImage: "creditcard")
            }
            Button { Task { await subscriptions.restore() } } label: {
                Label("Restore Purchases", systemImage: "arrow.clockwise")
            }
        }
        .tint(AppColor.accent)
        .foregroundStyle(AppColor.text)
        .listRowBackground(AppColor.surface)
    }

    /// Renewal / expiry line, driven by StoreKit's renewal snapshot. Hidden when
    /// there is no local auto-renewable subscription to describe.
    @ViewBuilder
    private var renewalRow: some View {
        if let r = subscriptions.renewalState {
            HStack {
                Text(renewalLabel(r))
                Spacer()
                Text(renewalValue(r)).foregroundStyle(r.hasBillingIssue ? AppColor.danger : AppColor.dim)
            }
        }
    }

    private func renewalLabel(_ r: SubscriptionManager.RenewalState) -> String {
        if r.hasBillingIssue { return "Billing" }
        if r.pendingPlan != nil { return "Switches to" }
        return r.willAutoRenew ? "Renews" : "Expires"
    }

    private func renewalValue(_ r: SubscriptionManager.RenewalState) -> String {
        if r.hasBillingIssue { return "Payment issue" }
        let date = r.expirationDate.map { $0.formatted(.dateTime.month(.abbreviated).day().year()) } ?? "—"
        if let pending = r.pendingPlan { return "\(pending.displayName), \(date)" }
        return date
    }

    // MARK: - Usage

    private var usageSection: some View {
        Section("Usage") {
            HStack {
                Label("Total Generations", systemImage: "sparkles")
                Spacer()
                Text("\(authManager.currentUser?.totalGenerations ?? 0)")
                    .foregroundStyle(AppColor.muted)
            }
        }
        .tint(AppColor.accent)
        .foregroundStyle(AppColor.text)
        .listRowBackground(AppColor.surface)
    }

    // MARK: - Security

    private var securitySection: some View {
        Section("Security") {
            Button { showMFA = true } label: {
                HStack {
                    Label("Two-Factor Authentication", systemImage: "lock.shield")
                    Spacer()
                    let on = authManager.currentUser?.mfaEnabled ?? false
                    Text(on ? "On" : "Off")
                        .font(AppFont.caption())
                        .foregroundStyle(on ? AppColor.accent : AppColor.muted)
                }
            }
        }
        .tint(AppColor.accent)
        .foregroundStyle(AppColor.text)
        .listRowBackground(AppColor.surface)
    }

    // MARK: - Data & Privacy

    private var privacySection: some View {
        Section("Data & Privacy") {
            Button { showPrivacy = true } label: {
                Label("Privacy Policy", systemImage: "hand.raised")
            }
            Link(destination: AppConfig.termsOfUseURL) {
                Label("Terms of Use (EULA)", systemImage: "doc.text")
            }
            Button { Task { await exportData() } } label: {
                Label("Export My Data", systemImage: "square.and.arrow.up")
            }
            if let exportError {
                Text(exportError).font(AppFont.caption()).foregroundStyle(AppColor.danger)
            }
        }
        .tint(AppColor.accent)
        .foregroundStyle(AppColor.text)
        .listRowBackground(AppColor.surface)
    }

    // MARK: - About

    private var aboutSection: some View {
        Section("About") {
            HStack { Text("Version"); Spacer(); Text("1.0.0").foregroundStyle(AppColor.muted) }
            Link(destination: URL(string: "https://corverxis.com")!) {
                Label("corverxis.com", systemImage: "globe")
            }
            Link(destination: URL(string: "mailto:support@corverxis.com")!) {
                Label("support@corverxis.com", systemImage: "envelope")
            }
        }
        .tint(AppColor.accent)
        .foregroundStyle(AppColor.text)
        .listRowBackground(AppColor.surface)
    }

    // MARK: - Account

    private var accountSection: some View {
        Section("Account") {
            Button { Task { await authManager.signOut() } } label: {
                Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                    .foregroundStyle(AppColor.text)
            }
            Button(role: .destructive) { showDelete = true } label: {
                Label("Delete Account", systemImage: "trash")
            }
        }
        .listRowBackground(AppColor.surface)
    }

    // MARK: - Helpers

    private var initials: String {
        let parts = (authManager.currentUser?.fullName ?? "").split(separator: " ")
        let letters = parts.prefix(2).compactMap(\.first)
        return letters.isEmpty ? "?" : String(letters).uppercased()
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

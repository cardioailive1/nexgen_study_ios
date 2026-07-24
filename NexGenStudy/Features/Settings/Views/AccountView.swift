import SwiftUI

/// Account tab. Full settings (MFA, privacy, delete account) arrive in P6.
struct AccountView: View {
    @EnvironmentObject private var authManager: AuthenticationManager
    @State private var showUpgrade = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: Spacing.xs) {
                        Text(authManager.currentUser?.fullName ?? "—")
                            .font(AppFont.headline())
                            .foregroundStyle(AppColor.text)
                        Text(authManager.currentUser?.email ?? "")
                            .font(AppFont.caption())
                            .foregroundStyle(AppColor.muted)
                    }
                }
                Section("Subscription") {
                    HStack {
                        Text("Plan")
                        Spacer()
                        Text(authManager.currentUser?.plan.displayName ?? "—")
                            .foregroundStyle(AppColor.accent)
                    }
                    if authManager.currentUser?.plan == .trial {
                        Button {
                            showUpgrade = true
                        } label: {
                            Label("Upgrade", systemImage: "arrow.up.circle.fill")
                                .foregroundStyle(AppColor.accent)
                        }
                    }
                }
                Section {
                    Button(role: .destructive) {
                        Task { await authManager.signOut() }
                    } label: {
                        Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppColor.backgroundGradient.ignoresSafeArea())
            .navigationTitle("Account")
            .sheet(isPresented: $showUpgrade) {
                UpgradeWallView(message: nil)
            }
        }
    }
}

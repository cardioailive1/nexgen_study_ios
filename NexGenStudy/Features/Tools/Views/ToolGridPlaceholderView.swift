import SwiftUI

/// Stands in for the real tool grid until the P2 plan replaces it.
struct ToolGridPlaceholderView: View {
    @EnvironmentObject private var authManager: AuthenticationManager

    var body: some View {
        VStack(spacing: Spacing.lg) {
            Text("Signed in as")
                .font(AppFont.caption())
                .foregroundStyle(AppColor.muted)
            Text(authManager.currentUser?.email ?? "—")
                .font(AppFont.headline())
                .foregroundStyle(AppColor.text)
            Text("Plan: \(authManager.currentUser?.plan.displayName ?? "—")")
                .font(AppFont.caption())
                .foregroundStyle(AppColor.accent)

            Button("Sign out") { Task { await authManager.signOut() } }
                .font(AppFont.callout())
                .foregroundStyle(AppColor.danger)
                .padding(.top, Spacing.xl)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColor.backgroundGradient.ignoresSafeArea())
    }
}

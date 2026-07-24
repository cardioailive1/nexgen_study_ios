import SwiftUI
import StoreKit

/// Subscription paywall, shown when a generation is gated or from Account.
struct UpgradeWallView: View {
    var message: String?

    @EnvironmentObject private var authManager: AuthenticationManager
    @EnvironmentObject private var subscriptions: SubscriptionManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.lg) {
                    if let message {
                        Text(message)
                            .font(AppFont.callout())
                            .foregroundStyle(AppColor.dim)
                            .multilineTextAlignment(.center)
                    }

                    ForEach(subscriptions.products, id: \.id) { product in
                        PlanCardView(product: product, isCurrent: isCurrent(product)) {
                            Task { await buy(product) }
                        }
                    }

                    if let error = subscriptions.purchaseError {
                        InlineErrorBanner(message: error)
                    }

                    Button("Restore Purchases") { Task { await subscriptions.restore() } }
                        .font(AppFont.caption())
                        .foregroundStyle(AppColor.accent)

                    legal
                }
                .padding(Spacing.lg)
            }
            .background(AppColor.backgroundGradient.ignoresSafeArea())
            .navigationTitle("Upgrade")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("Close") { dismiss() } }
            }
            .task { await subscriptions.loadProducts() }
        }
    }

    private var legal: some View {
        VStack(spacing: Spacing.sm) {
            Text(AppConfig.subscriptionTerms)
                .font(AppFont.caption())
                .foregroundStyle(AppColor.muted)
                .multilineTextAlignment(.center)
            HStack(spacing: Spacing.lg) {
                Link("Terms of Use", destination: AppConfig.termsOfUseURL)
                Link("Privacy Policy", destination: AppConfig.privacyPolicyURL)
            }
            .font(AppFont.caption())
            .foregroundStyle(AppColor.accent)
        }
    }

    private func isCurrent(_ product: Product) -> Bool {
        guard let plan = authManager.currentUser?.plan,
              let productPlan = SubscriptionEntitlement.plan(forProductID: product.id) else { return false }
        return plan == productPlan
    }

    private func buy(_ product: Product) async {
        if await subscriptions.purchase(product) { dismiss() }
    }
}

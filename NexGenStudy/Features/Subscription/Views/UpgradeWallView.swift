import SwiftUI
import StoreKit

/// Subscription paywall. Two modes:
/// - `isBlocking == false` (default): a dismissible "change plan" sheet opened
///   from Settings, with a Close button.
/// - `isBlocking == true`: a non-dismissible gate shown at the app root when the
///   signed-in user has no active paid plan. No Close; buying a plan flips the
///   backend plan, which re-routes the root to the tabs.
struct UpgradeWallView: View {
    var message: String?
    var isBlocking = false

    @EnvironmentObject private var authManager: AuthenticationManager
    @EnvironmentObject private var subscriptions: SubscriptionManager
    @Environment(\.dismiss) private var dismiss

    /// The plan the user currently holds — StoreKit's live entitlement first, then
    /// the backend plan as a fallback. Drives which card is marked as current.
    private var currentPlan: Plan? {
        subscriptions.currentPlan ?? authManager.currentUser?.plan
    }

    /// The user already subscribes, so this wall is a plan switch, not a first buy.
    private var isSwitching: Bool {
        subscriptions.isSubscribedViaApple || authManager.currentUser?.plan.isActive == true
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.lg) {
                    header

                    if let message {
                        Text(message)
                            .font(AppFont.callout())
                            .foregroundStyle(AppColor.dim)
                            .multilineTextAlignment(.center)
                    }

                    if subscriptions.isLoadingProducts && subscriptions.products.isEmpty {
                        ProgressView()
                            .tint(AppColor.accent)
                            .padding(.vertical, Spacing.lg)
                    }

                    ForEach(subscriptions.products, id: \.id) { product in
                        PlanCardView(product: product, isCurrent: isCurrent(product)) {
                            Task { await buy(product) }
                        }
                    }

                    if isSwitching { switchNote }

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
            .navigationTitle(isBlocking ? "Choose a Plan" : "Change Plan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if !isBlocking {
                    ToolbarItem(placement: .topBarTrailing) { Button("Close") { dismiss() } }
                }
            }
            .interactiveDismissDisabled(isBlocking)
            .task { await subscriptions.loadProducts() }
        }
    }

    @ViewBuilder
    private var header: some View {
        if isBlocking {
            VStack(spacing: Spacing.sm) {
                Text("SUBSCRIPTION REQUIRED")
                    .font(AppFont.caption())
                    .tracking(2)
                    .foregroundStyle(AppColor.accent)
                Text("Subscribe to start studying")
                    .font(AppFont.title())
                    .foregroundStyle(AppColor.text)
                    .multilineTextAlignment(.center)
                Text("NexGen Study needs an active plan. Pick one below to continue.")
                    .font(AppFont.callout())
                    .foregroundStyle(AppColor.dim)
                    .multilineTextAlignment(.center)
            }
            .padding(.bottom, Spacing.sm)
        }
    }

    /// Shown only when the user already subscribes: explains when a plan switch
    /// takes effect. The App Store shows the exact adjusted amount at confirmation
    /// (iOS gives no proration API to compute it ourselves).
    private var switchNote: some View {
        Text("Upgrades apply right away with a prorated credit; downgrades start at your next renewal. The App Store shows the exact adjusted amount before you confirm.")
            .font(AppFont.caption())
            .foregroundStyle(AppColor.muted)
            .multilineTextAlignment(.center)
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
        guard let plan = currentPlan,
              let productPlan = SubscriptionEntitlement.plan(forProductID: product.id) else { return false }
        return plan == productPlan
    }

    private func buy(_ product: Product) async {
        let ok = await subscriptions.purchase(product)
        // Only self-dismiss when presented as a sheet. In blocking mode the root
        // router swaps this view out once the refreshed plan becomes active.
        if ok && !isBlocking { dismiss() }
    }
}

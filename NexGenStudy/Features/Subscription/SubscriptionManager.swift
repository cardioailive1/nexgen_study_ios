import Foundation
import StoreKit

/// Owns StoreKit purchases: loads products, buys, restores, and verifies each
/// transaction with the backend which is the source of truth for the plan.
@MainActor
final class SubscriptionManager: ObservableObject {
    @Published private(set) var products: [Product] = []
    @Published private(set) var purchaseError: String?
    @Published private(set) var isPurchasing = false
    /// True while the first product fetch is in flight, so the paywall can show a
    /// spinner instead of a blank list.
    @Published private(set) var isLoadingProducts = false
    /// Renewal snapshot for the active subscription, read from StoreKit. `nil`
    /// when there is no active auto-renewable subscription on this Apple Account.
    @Published private(set) var renewalState: RenewalState?

    /// True when StoreKit reports an active (or grace/retry) subscription on this
    /// device — Apple's own answer, independent of the backend `/users/me` plan.
    /// The subscription gate trusts this so a verified purchase unlocks the app
    /// even if the backend round-trip lagged or failed.
    var isSubscribedViaApple: Bool { renewalState != nil }

    /// The plan the user actually holds according to StoreKit, or `nil` when there
    /// is no active local subscription. Prefer this over the backend `/users/me`
    /// plan (which lags a fresh purchase) wherever the current plan is shown.
    var currentPlan: Plan? { renewalState?.plan }

    /// Renewal details surfaced in Settings (renewal/expiry date, auto-renew,
    /// queued plan switch, billing issue). Sourced from `SubscriptionInfo.Status`.
    struct RenewalState {
        let plan: Plan
        /// Next renewal date (auto-renew on) or expiry date (auto-renew off).
        let expirationDate: Date?
        let willAutoRenew: Bool
        /// A plan the subscription switches to at next renewal (a queued
        /// downgrade), if different from the current plan.
        let pendingPlan: Plan?
        /// The subscription is in billing retry — the last charge failed.
        let hasBillingIssue: Bool
    }

    private let service: SubscriptionServicing
    private let onEntitlementChange: () async -> Void
    private var updatesTask: Task<Void, Never>?

    init(service: SubscriptionServicing = SubscriptionAPIService(),
         onEntitlementChange: @escaping () async -> Void) {
        self.service = service
        self.onEntitlementChange = onEntitlementChange
        updatesTask = Task { [weak self] in
            for await update in Transaction.updates {
                await self?.handle(update)
            }
        }
    }

    deinit { updatesTask?.cancel() }

    func loadProducts() async {
        isLoadingProducts = true
        defer { isLoadingProducts = false }
        do {
            products = try await Product.products(for: StudyProduct.allCases.map(\.rawValue))
                .sorted { $0.price < $1.price }
            // An empty result is not an error from StoreKit's view, but it means
            // the App Store returned no matching products (IDs not approved / not
            // "Ready to Submit", or agreements not active). Surface it instead of
            // showing a blank paywall.
            purchaseError = products.isEmpty
                ? "No subscription options are available right now. Please try again later."
                : nil
            await refreshRenewalStatus()
        } catch {
            purchaseError = "Couldn't load subscription options."
        }
    }

    /// Refresh `renewalState` from StoreKit's subscription-group status. Safe to
    /// call repeatedly (e.g. on Settings appear, after a purchase/restore).
    func refreshRenewalStatus() async {
        // `status` covers the whole subscription group, so any product carrying a
        // `subscription` payload works as the query entry point.
        guard let sub = products.compactMap(\.subscription).first,
              let statuses = try? await sub.status else {
            renewalState = nil
            return
        }
        for status in statuses {
            guard [.subscribed, .inGracePeriod, .inBillingRetryPeriod].contains(status.state),
                  case .verified(let txn) = status.transaction,
                  case .verified(let renewal) = status.renewalInfo,
                  let plan = SubscriptionEntitlement.plan(forProductID: txn.productID) else { continue }
            let pending = renewal.autoRenewPreference.flatMap(SubscriptionEntitlement.plan(forProductID:))
            renewalState = RenewalState(
                plan: plan,
                expirationDate: txn.expirationDate,
                willAutoRenew: renewal.willAutoRenew,
                pendingPlan: (pending != nil && pending != plan) ? pending : nil,
                hasBillingIssue: status.state == .inBillingRetryPeriod
            )
            return
        }
        renewalState = nil
    }

    @discardableResult
    func purchase(_ product: Product) async -> Bool {
        purchaseError = nil
        isPurchasing = true
        defer { isPurchasing = false }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                await handle(verification)
                return true
            case .userCancelled, .pending:
                return false
            @unknown default:
                return false
            }
        } catch {
            purchaseError = "Purchase failed. Please try again."
            return false
        }
    }

    func restore() async {
        try? await AppStore.sync()
        await syncActiveEntitlement()
    }

    /// Reconciles the backend when StoreKit holds an entitlement `/users/me`
    /// hasn't caught up to (e.g. the plan still reads `trial` right after a fresh
    /// purchase, or the post-purchase verify round-trip failed). Pushes the
    /// *active* Apple entitlement up via `verify`; it never downgrades — a lapsed
    /// or refunded subscription is the backend's job to expire from Apple's server
    /// notifications, not the client's (a local `nil` can just be a flaky read).
    /// No-ops when already in sync or when there is no local entitlement, so it's
    /// cheap to call on every launch. Loads products first if needed, since
    /// `currentPlan` is read from the StoreKit subscription-group status.
    func reconcileBackendIfStale(backendPlan: Plan) async {
        if products.isEmpty { await loadProducts() }
        guard isSubscribedViaApple, currentPlan != backendPlan else { return }
        await syncActiveEntitlement()
    }

    /// Finishes the delivered transaction, then reconciles the backend with the
    /// plan that is *active right now*. Apple applies upgrades immediately and
    /// defers downgrades to the next renewal, so at renewal `Transaction.updates`
    /// delivers the switched-to transaction and this runs again.
    private func handle(_ verification: VerificationResult<Transaction>) async {
        guard case .verified(let transaction) = verification else { return }
        await transaction.finish()
        await syncActiveEntitlement()
    }

    /// Records the currently-active subscription with the backend — never the
    /// just-tapped product. On a downgrade the active entitlement is still the
    /// higher plan until the period ends, so the backend correctly keeps the user
    /// on their paid tier until Apple actually switches them at renewal. Always
    /// refreshes `renewalState` (Apple's truth) even if the backend call fails.
    private func syncActiveEntitlement() async {
        var activeJWS: String?
        var activeProductID: String?
        for await entitlement in Transaction.currentEntitlements {
            guard case .verified(let txn) = entitlement,
                  txn.productType == .autoRenewable,
                  SubscriptionEntitlement.plan(forProductID: txn.productID) != nil else { continue }
            activeJWS = entitlement.jwsRepresentation
            activeProductID = txn.productID
        }
        if let activeJWS, let activeProductID {
            do {
                try await service.verify(signedTransaction: activeJWS, productID: activeProductID)
                await onEntitlementChange()
            } catch {
                purchaseError = (error as? LocalizedError)?.errorDescription
            }
        }
        await refreshRenewalStatus()
    }
}

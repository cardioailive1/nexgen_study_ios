import Foundation
import StoreKit

/// Owns StoreKit purchases: loads products, buys, restores, and verifies each
/// transaction with the backend which is the source of truth for the plan.
@MainActor
final class SubscriptionManager: ObservableObject {
    @Published private(set) var products: [Product] = []
    @Published private(set) var purchaseError: String?
    @Published private(set) var isPurchasing = false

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
        do {
            products = try await Product.products(for: StudyProduct.allCases.map(\.rawValue))
                .sorted { $0.price < $1.price }
        } catch {
            purchaseError = "Couldn't load subscription options."
        }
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
        for await entitlement in Transaction.currentEntitlements {
            await handle(entitlement)
        }
    }

    /// Verifies a StoreKit transaction, hands the signed payload to the backend,
    /// then refreshes the user so the new plan is reflected.
    private func handle(_ verification: VerificationResult<Transaction>) async {
        guard case .verified(let transaction) = verification else { return }
        do {
            try await service.verify(signedTransaction: verification.jwsRepresentation)
            await onEntitlementChange()
        } catch {
            purchaseError = (error as? LocalizedError)?.errorDescription
        }
        await transaction.finish()
    }
}

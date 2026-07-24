import Foundation

/// The app's StoreKit products and the plan each unlocks.
enum StudyProduct: String, CaseIterable {
    case scholar    = "nexgen.study.scholar.monthly"
    case researcher = "nexgen.study.researcher.monthly"

    var plan: Plan {
        switch self {
        case .scholar:    return .scholar
        case .researcher: return .researcher
        }
    }

    var displayName: String { plan.displayName }
}

/// Maps StoreKit product ids to entitlement plans.
enum SubscriptionEntitlement {
    static func plan(forProductID id: String) -> Plan? {
        StudyProduct(rawValue: id)?.plan
    }

    /// The strongest plan among a set of owned product ids.
    static func highestPlan(fromProductIDs ids: [String]) -> Plan? {
        ids.compactMap { plan(forProductID: $0) }.max { $0.rank < $1.rank }
    }
}

import Foundation

/// Subscription tier, matching the Prisma `Plan` enum.
enum Plan: String, Codable, CaseIterable {
    case trial      = "TRIAL"
    case scholar    = "SCHOLAR"
    case researcher = "RESEARCHER"
    case admin      = "ADMIN"

    var displayName: String {
        switch self {
        case .trial:      return "Trial"
        case .scholar:    return "Scholar"
        case .researcher: return "Researcher"
        case .admin:      return "Admin"
        }
    }

    /// Ordering used for "does this plan meet the requirement" checks.
    var rank: Int {
        switch self {
        case .trial:      return 0
        case .scholar:    return 1
        case .researcher: return 2
        case .admin:      return 3
        }
    }

    /// True when the plan grants access to the app (an actively paid tier, or an
    /// internal admin account). `trial` — the backend's unpaid default — is not
    /// active, so those users hit the subscription wall. There is no trial offer.
    var isActive: Bool {
        switch self {
        case .scholar, .researcher, .admin: return true
        case .trial:                        return false
        }
    }
}

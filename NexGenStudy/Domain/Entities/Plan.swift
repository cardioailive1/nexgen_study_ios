import Foundation

/// Subscription tier, matching the Prisma `Plan` enum.
enum Plan: String, Codable, CaseIterable {
    case trial      = "TRIAL"
    case scholar    = "SCHOLAR"
    case researcher = "RESEARCHER"

    var displayName: String {
        switch self {
        case .trial:      return "Trial"
        case .scholar:    return "Scholar"
        case .researcher: return "Researcher"
        }
    }

    /// Ordering used for "does this plan meet the requirement" checks.
    var rank: Int {
        switch self {
        case .trial:      return 0
        case .scholar:    return 1
        case .researcher: return 2
        }
    }
}

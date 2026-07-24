import Foundation

/// The signed-in user. Optional fields are present on `/api/users/me` but not
/// on the smaller `/api/auth/login` payload.
struct UserEntity: Codable, Equatable, Identifiable {
    let id: String
    let email: String
    let fullName: String
    let plan: Plan
    let mfaEnabled: Bool
    let emailVerified: Bool?
    let trialEndsAt: Date?
    let dailyUsageCount: Int?
    let totalGenerations: Int?

    /// Whole days left on the trial, rounded up. `nil` when no trial end is known.
    var trialDaysRemaining: Int? {
        guard let trialEndsAt else { return nil }
        let seconds = trialEndsAt.timeIntervalSinceNow
        guard seconds > 0 else { return 0 }
        return Int(ceil(seconds / 86_400))
    }
}

/// Both `/api/auth/login` and `/api/users/me` wrap the user in a `user` key.
struct UserResponse: Decodable {
    let user: UserEntity
}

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
    let subscriptionStatus: String
    
    /*
    (lldb) po try JSONSerialization.jsonObject(with: data, options: []) as? [String: Any]
    ▿ Optional<Dictionary<String, Any>>
      ▿ some : 1 element
        ▿ 0 : 2 elements
          - key : "user"
          ▿ value : 14 elements
            ▿ 0 : 2 elements
              - key : id
              - value : 65b260fb-0914-4f79-8424-556b588f2b08
            ▿ 1 : 2 elements
              - key : createdAt
              - value : 2026-07-23T13:29:17.433Z
            ▿ 2 : 2 elements
              - key : oauthProvider
              - value : <null>
            ▿ 3 : 2 elements
              - key : totalGenerations
              - value : 0
            ▿ 4 : 2 elements
              - key : avatarUrl
              - value : <null>
            ▿ 5 : 2 elements
              - key : dailyUsageCount
              - value : 0
            ▿ 6 : 2 elements
              - key : emailVerified
              - value : 0
            ▿ 7 : 2 elements
              - key : fullName
              - value : Rishi Nandan
            ▿ 8 : 2 elements
              - key : trialEndsAt
              - value : 2026-07-30T13:29:17.432Z
            ▿ 9 : 2 elements
              - key : plan
              - value : TRIAL
            ▿ 10 : 2 elements
              - key : trialStartedAt
              - value : 2026-07-23T13:29:17.432Z
            ▿ 11 : 2 elements
              - key : email
              - value : rishinandan2024@gmail.com
            ▿ 12 : 2 elements
              - key : subscriptionStatus
              - value : INACTIVE
            ▿ 13 : 2 elements
              - key : mfaEnabled
              - value : 0
    */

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

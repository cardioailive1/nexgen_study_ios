import Foundation

/// Environment-level configuration. `baseURL` is the only value expected to
/// differ between build configurations.
enum AppConfig {
    /// Nexgen_study Express API. Replace with the deployed Render URL.
    static let baseURL = URL(string: "https://nexgen-study.onrender.com")!

    /// Request timeout in seconds.
    static let requestTimeout: TimeInterval = 60

    /// Console logging of network traffic. Debug builds only.
    #if DEBUG
    static let networkLoggingEnabled = true
    #else
    static let networkLoggingEnabled = false
    #endif

    // MARK: - Server-side input caps
    // Mirrors the express-validator rules in src/api/routes/ai.js. Validated
    // client-side so an over-long input fails inline instead of as a 400.

    static let maxPromptCharacters = 20_000
    static let maxSystemCharacters = 8_000
    static let maxSubToolCharacters = 50

    // MARK: - Password policy
    // Mirrors the register/reset validators in src/api/routes/auth.js.

    static let minPasswordLength = 8
    static let passwordHint = "At least 8 characters, with an uppercase letter, a lowercase letter and a number."
}

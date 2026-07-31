import Foundation

/// Every server path the app talks to, grouped by the Express router that owns it.
enum APIEndpoints {
    enum Auth {
        static let register       = "api/auth/register"
        static let login          = "api/auth/login"
        static let apple          = "api/auth/apple"
        static let refresh        = "api/auth/refresh"
        static let logout         = "api/auth/logout"
        static let forgotPassword = "api/auth/forgot-password"
        static let resetPassword  = "api/auth/reset-password"
        static let mfaSetup       = "api/auth/mfa/setup"
        static let mfaVerify      = "api/auth/mfa/verify"
        static let mfaDisable     = "api/auth/mfa/disable"
    }

    enum Users {
        static let me         = "api/users/me"
        static let mePassword = "api/users/me/password"
    }

    enum AI {
        static let generate = "api/ai/generate"
        static let usage    = "api/ai/usage"
    }

    enum Subscriptions {
        static let status      = "api/subscriptions/status"
        static let appleVerify = "api/subscriptions/apple-verify"
    }

    enum Compliance {
        static let privacyNotice = "api/compliance/privacy-notice"
        static let dataExport    = "api/compliance/data-export"
        static let deleteAccount = "api/compliance/delete-account"
        static let consent       = "api/compliance/consent"
        static let auditLog      = "api/compliance/audit-log"
    }
}

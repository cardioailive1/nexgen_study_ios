import Foundation

/// Errors surfaced by the networking layer, mapped to user-facing messages.
enum NetworkError: LocalizedError, Equatable {
    case invalidURL
    case invalidResponse
    case unauthorized
    case locked(String?)             // 423 — account lockout after 5 failed logins
    case upgradeRequired(String?)    // 403 — plan gate or expired trial
    case rateLimited(String?)        // 429 — daily generation limit
    case validation([String])        // 400 — express-validator field errors
    case server(status: Int, message: String?)
    case decoding
    case transport(String)
    case unknown

    var errorDescription: String? {
        switch self {
        case .invalidURL:            return "The request address was invalid."
        case .invalidResponse:       return "The server returned an unexpected response."
        case .unauthorized:          return "Your session has expired. Please sign in again."
        case .locked(let m):         return m ?? "Account temporarily locked. Please try again later."
        case .upgradeRequired(let m): return m ?? "Please upgrade your plan to use this feature."
        case .rateLimited(let m):    return m ?? "Daily generation limit reached."
        case .validation(let m):     return m.first ?? "Please check the details you entered."
        case .server(_, let m):      return m ?? "The server ran into a problem."
        case .decoding:              return "We couldn't read the server response."
        case .transport(let m):      return m
        case .unknown:               return "Something went wrong. Please try again."
        }
    }
}

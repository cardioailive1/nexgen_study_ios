import Foundation
import Combine

/// Owns the signed-in session: persists the access token, exposes the current
/// user, and drives the app's logged-in / logged-out routing.
@MainActor
final class AuthenticationManager: ObservableObject {

    enum SessionState: Equatable {
        case unauthenticated
        case authenticating
        case mfaChallenge
        case authenticated(UserEntity)
    }

    @Published private(set) var state: SessionState = .unauthenticated

    private let service: AuthAPIServicing
    private let keychain: KeychainHelper
    private let client: APIClient

    /// Credentials held only for the duration of an MFA challenge. Never
    /// persisted — the server requires the full login payload plus the code.
    private var pendingCredentials: (email: String, password: String)?

    init(service: AuthAPIServicing = AuthAPIService(),
         keychain: KeychainHelper = .standard,
         client: APIClient = .shared) {
        self.service = service
        self.keychain = keychain
        self.client = client

        client.accessTokenProvider = { [weak keychain] in
            keychain?.read(AppConstants.Keychain.accessToken)
        }
        client.accessTokenSink = { [weak keychain] token in
            keychain?.save(token, for: AppConstants.Keychain.accessToken)
        }
        client.onSessionExpired = { [weak self] in
            Task { @MainActor in self?.clearSession() }
        }
    }

    var isAuthenticated: Bool {
        if case .authenticated = state { return true }
        return false
    }

    var currentUser: UserEntity? {
        if case let .authenticated(user) = state { return user }
        return nil
    }

    // MARK: - Session lifecycle

    /// Confirms a stored token against the server before showing signed-in UI.
    func restoreSession() {
        guard keychain.read(AppConstants.Keychain.accessToken) != nil else { return }
        Task { await refreshCurrentUser() }
    }

    func refreshCurrentUser() async {
        do {
            let response = try await client.send(
                Endpoint(path: APIEndpoints.Users.me), as: UserResponse.self
            )
            state = .authenticated(response.user)
        } catch NetworkError.unauthorized {
            clearSession()
        } catch {
            // Server or transport failure — the token may still be good, so keep
            // the session. Only a 401 means it is genuinely dead.
            if !isAuthenticated { state = .unauthenticated }
        }
    }

    // MARK: - Actions

    func signIn(email: String, password: String) async throws {
        state = .authenticating
        do {
            let outcome = try await service.login(email: email, password: password, mfaCode: nil)
            switch outcome {
            case let .session(user, token):
                store(token: token, user: user)
            case .mfaRequired:
                pendingCredentials = (email, password)
                state = .mfaChallenge
            }
        } catch {
            state = .unauthenticated
            throw error
        }
    }

    func signInWithApple(identityToken: String, rawNonce: String, fullName: String?, email: String?) async throws {
        state = .authenticating
        do {
            let outcome = try await service.signInWithApple(
                identityToken: identityToken, nonce: rawNonce, fullName: fullName, email: email
            )
            guard case let .session(user, token) = outcome else {
                throw NetworkError.unauthorized
            }
            store(token: token, user: user)
        } catch {
            state = .unauthenticated
            throw error
        }
    }

    func submitMFACode(_ code: String) async throws {
        guard let credentials = pendingCredentials else {
            throw NetworkError.unauthorized
        }
        do {
            let outcome = try await service.login(email: credentials.email,
                                                  password: credentials.password,
                                                  mfaCode: code)
            guard case let .session(user, token) = outcome else {
                throw NetworkError.unauthorized
            }
            pendingCredentials = nil
            store(token: token, user: user)
        } catch {
            // Stay in the challenge so the user can retype the code.
            throw error
        }
    }

    func cancelMFAChallenge() {
        pendingCredentials = nil
        state = .unauthenticated
    }

    /// Registration returns no session, so sign in straight after it succeeds.
    func signUp(email: String, password: String, fullName: String) async throws {
        state = .authenticating
        do {
            _ = try await service.register(email: email, password: password, fullName: fullName)
        } catch {
            state = .unauthenticated
            throw error
        }
        try await signIn(email: email, password: password)
    }

    func signOut() async {
        try? await service.logout()
        clearSession()
    }

    // MARK: - Private

    private func store(token: String, user: UserEntity) {
        keychain.save(token, for: AppConstants.Keychain.accessToken)
        state = .authenticated(user)
    }

    private func clearSession() {
        keychain.delete(AppConstants.Keychain.accessToken)
        pendingCredentials = nil
        state = .unauthenticated
    }

    #if DEBUG
    /// Test hook — clears state without a network round trip.
    func signOutForTesting() {
        clearSession()
    }
    #endif
}

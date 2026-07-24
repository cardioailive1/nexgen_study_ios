import SwiftUI

/// Top-level observable state shared through the environment.
@MainActor
final class AppState: ObservableObject {
    @Published var authManager: AuthenticationManager
    @Published var showSplash = true

    init(authManager: AuthenticationManager = DIContainer.shared.authManager) {
        self.authManager = authManager
    }

    func bootstrap() {
        authManager.restoreSession()
    }
}

import Foundation

/// Single composition root. Long-lived services are built once here and handed
/// to views through the SwiftUI environment.
@MainActor
final class DIContainer {
    static let shared = DIContainer()

    let authManager: AuthenticationManager
    let catalog: ToolCatalogStore
    let savedStore: SavedOutputStore

    private init() {
        authManager = AuthenticationManager()
        catalog = ToolCatalogStore()
        savedStore = SavedOutputStore()
    }
}

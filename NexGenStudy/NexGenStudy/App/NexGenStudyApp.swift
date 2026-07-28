import SwiftUI

@main
struct NexGenStudyApp: App {
    @StateObject private var authManager = AuthManager.shared
    @StateObject private var appState   = AppState.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(authManager)
                .environmentObject(appState)
                .preferredColorScheme(.dark)
        }
    }
}

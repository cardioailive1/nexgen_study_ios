import SwiftUI

/// Application entry point.
@main
struct NexGenStudyApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .environmentObject(appState.authManager)
                .environmentObject(DIContainer.shared.subscriptions)
                .preferredColorScheme(.dark)
                .tint(AppColor.accent)
        }
    }
}

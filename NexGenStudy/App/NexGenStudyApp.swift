import SwiftUI

/// Application entry point.
@main
struct NexGenStudyApp: App {
    @StateObject private var appState = AppState()
    /// Navy by default; flipped by `ThemeToggleButton` and the Appearance setting.
    @AppStorage(AppTheme.storageKey) private var themeRaw = AppTheme.navy.rawValue

    private var theme: AppTheme { AppTheme(rawValue: themeRaw) ?? .navy }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .environmentObject(appState.authManager)
                .environmentObject(DIContainer.shared.subscriptions)
                .preferredColorScheme(theme.colorScheme)
                .tint(AppColor.accent)
        }
    }
}

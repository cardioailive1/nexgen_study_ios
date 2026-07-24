import SwiftUI

/// Root router: splash, then either the auth flow, the MFA challenge, or the
/// signed-in experience.
struct ContentView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var authManager: AuthenticationManager

    var body: some View {
        ZStack {
            AppColor.background.ignoresSafeArea()

            if appState.showSplash {
                SplashScreenView()
                    .transition(.opacity)
            } else {
                switch authManager.state {
                case .authenticated:
                    ToolGridPlaceholderView()
                        .transition(.opacity)
                case .mfaChallenge:
                    MFAView()
                        .transition(.opacity)
                default:
                    AuthenticationView()
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
        .animation(.easeInOut(duration: 0.35), value: appState.showSplash)
        .animation(.easeInOut(duration: 0.35), value: authManager.state)
        .onAppear {
            appState.bootstrap()
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
                withAnimation { appState.showSplash = false }
            }
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(AppState())
        .environmentObject(DIContainer.shared.authManager)
}

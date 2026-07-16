import SwiftUI

struct ContentView: View {
    @EnvironmentObject var authManager: AuthManager
    @EnvironmentObject var appState: AppState

    var body: some View {
        Group {
            if authManager.isLoading {
                SplashView()
            } else if !authManager.isSignedIn {
                AuthView()
            } else if authManager.requiresMFA {
                MFAVerifyView()
            } else {
                MainTabView()
            }
        }
        .task {
            await authManager.checkSession()
        }
        .overlay(alignment: .bottom) {
            if let message = appState.toastMessage {
                ToastView(message: message)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .animation(.spring(), value: appState.toastMessage)
                    .padding(.bottom, 40)
            }
        }
    }
}

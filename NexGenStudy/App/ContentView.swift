import SwiftUI

/// Root router: splash, then either the auth flow, the MFA challenge, or the
/// signed-in experience.
struct ContentView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var authManager: AuthenticationManager
    @EnvironmentObject private var subscriptions: SubscriptionManager

    var body: some View {
        ZStack {
            AppColor.background.ignoresSafeArea()

            if appState.showSplash {
                SplashScreenView()
                    .transition(.opacity)
            } else {
                switch authManager.state {
                case let .authenticated(user):
                    // Gate on an actively paid plan OR a live Apple subscription.
                    // The backend plan is the source of truth, but StoreKit's own
                    // entitlement unlocks the app the instant a purchase verifies,
                    // even if the `/users/me` refresh lagged or failed.
                    if user.plan.isActive || subscriptions.isSubscribedViaApple {
                        MainTabView()
                            .transition(.opacity)
                            // If StoreKit holds a live entitlement the backend
                            // hasn't caught up to, push it up. Keyed on the plan
                            // so it reruns once the backend switches, then the
                            // guard matches and it stops — no loop, no downgrade.
                            .task(id: user.plan) {
                                await subscriptions.reconcileBackendIfStale(backendPlan: user.plan)
                            }
                    } else {
                        UpgradeWallView(isBlocking: true)
                            .transition(.opacity)
                    }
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
        .environmentObject(DIContainer.shared.subscriptions)
}

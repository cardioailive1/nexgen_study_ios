import SwiftUI

/// The four tabs of the signed-in app.
enum AppTab: Hashable {
    case home, tools, history, account
}

/// Signed-in shell: Home, Tools, History and Account, on a navy tab bar.
struct MainTabView: View {
    @State private var selection: AppTab = .home

    var body: some View {
        TabView(selection: $selection) {
            HomeView(selection: $selection)
                .brandTab()
                .tabItem { Label("Home", systemImage: "house") }
                .tag(AppTab.home)
            ToolGridView()
                .brandTab()
                .tabItem { Label("Tools", systemImage: "square.grid.2x2") }
                .tag(AppTab.tools)
            SavedListView()
                .brandTab()
                .tabItem { Label("History", systemImage: "clock.arrow.circlepath") }
                .tag(AppTab.history)
            SettingsView()
                .brandTab()
                .tabItem { Label("Account", systemImage: "person.crop.circle") }
                .tag(AppTab.account)
        }
        // Selected tab in logo cyan on the navy bar.
        .tint(AppColor.cyan)
    }
}

private extension View {
    /// Navy tab bar in both themes; content keeps the theme's readable accent.
    func brandTab() -> some View {
        self
            .tint(AppColor.accent)
            .toolbarBackground(AppColor.navy, for: .tabBar)
            .toolbarBackground(.visible, for: .tabBar)
            .toolbarColorScheme(.dark, for: .tabBar)
    }
}

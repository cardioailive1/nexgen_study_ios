import SwiftUI

/// Signed-in shell: Tools, Saved and Account tabs.
struct MainTabView: View {
    var body: some View {
        TabView {
            ToolGridView()
                .tabItem { Label("Tools", systemImage: "square.grid.2x2.fill") }
            SavedListView()
                .tabItem { Label("Saved", systemImage: "bookmark.fill") }
            SettingsView()
                .tabItem { Label("Account", systemImage: "person.circle.fill") }
        }
        .tint(AppColor.accent)
    }
}

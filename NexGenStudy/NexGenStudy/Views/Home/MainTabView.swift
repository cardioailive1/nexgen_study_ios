import SwiftUI

struct MainTabView: View {
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView()
                .tabItem {
                    Label("Tools", systemImage: "square.grid.2x2.fill")
                }
                .tag(0)

            SavedView()
                .tabItem {
                    Label("Saved", systemImage: "bookmark.fill")
                }
                .tag(1)

            SettingsView()
                .tabItem {
                    Label("Account", systemImage: "person.circle.fill")
                }
                .tag(2)
        }
        .accentColor(.accent)
        .background(Color.background)
    }
}

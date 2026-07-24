import SwiftUI

/// Saved outputs tab. The local store and real list arrive in P4.5.
struct SavedListView: View {
    var body: some View {
        NavigationStack {
            VStack(spacing: Spacing.md) {
                Image(systemName: "bookmark")
                    .font(.largeTitle)
                    .foregroundStyle(AppColor.muted)
                Text("Saved outputs will appear here.")
                    .font(AppFont.callout())
                    .foregroundStyle(AppColor.dim)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(AppColor.backgroundGradient.ignoresSafeArea())
            .navigationTitle("Saved")
        }
    }
}

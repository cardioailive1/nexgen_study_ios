import SwiftUI

/// Compact daily-usage indicator for the Tools toolbar.
struct UsagePill: View {
    let snapshot: UsageSnapshot?

    var body: some View {
        if let snapshot {
            Text(label(for: snapshot))
                .font(AppFont.caption())
                .lineLimit(1)
                .fixedSize()
                .foregroundStyle(AppColor.accent)
                .padding(.horizontal, Spacing.md)
                .padding(.vertical, Spacing.xs)
                .background(AppColor.accentSoft)
                .clipShape(Capsule())
        }
    }

    private func label(for snapshot: UsageSnapshot) -> String {
        snapshot.limit >= 100_000
            ? "Unlimited"
            : "\(snapshot.remaining)/\(snapshot.limit) today"
    }
}

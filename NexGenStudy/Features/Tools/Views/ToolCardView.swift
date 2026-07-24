import SwiftUI

/// A single tool tile in the grid.
struct ToolCardView: View {
    let tool: Tool
    let locked: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            HStack {
                Image(systemName: tool.icon)
                    .font(.title2)
                    .foregroundStyle(AppColor.accent)
                Spacer()
                if locked {
                    Image(systemName: "lock.fill")
                        .font(.caption)
                        .foregroundStyle(AppColor.muted)
                }
            }
            Text(tool.title)
                .font(AppFont.headline())
                .foregroundStyle(AppColor.text)
                .multilineTextAlignment(.leading)
            Text(tool.subtitle)
                .font(AppFont.caption())
                .foregroundStyle(AppColor.dim)
                .lineLimit(3)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, minHeight: 132, alignment: .topLeading)
        .padding(Spacing.lg)
        .background(AppColor.surface)
        .clipShape(RoundedRectangle(cornerRadius: Radius.lg, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.lg, style: .continuous)
                .stroke(AppColor.border, lineWidth: 1)
        )
        .opacity(locked ? 0.6 : 1)
    }
}

import SwiftUI

/// Lists the subtools of one tool. Tapping a row opens its form.
struct SubToolListView: View {
    let tool: Tool

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.md) {
                ForEach(tool.subs) { sub in
                    NavigationLink(value: SubToolRoute(tool: tool, sub: sub)) {
                        HStack(spacing: Spacing.md) {
                            Image(systemName: sub.icon)
                                .foregroundStyle(AppColor.accent)
                                .frame(width: 26)
                            Text(sub.label)
                                .font(AppFont.callout())
                                .foregroundStyle(AppColor.text)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundStyle(AppColor.muted)
                        }
                        .padding(Spacing.lg)
                        .background(AppColor.surface)
                        .clipShape(RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
                                .stroke(AppColor.border, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(Spacing.lg)
        }
        .background(AppColor.backgroundGradient.ignoresSafeArea())
        .navigationTitle(tool.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

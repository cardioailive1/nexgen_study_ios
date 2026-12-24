import SwiftUI

/// One tool: a navy header with its options as chips, then the form for the
/// chosen option. Switching option rebuilds the form for that option.
struct ToolWorkspaceView: View {
    let route: ToolRoute
    @State private var selectedSubID: String

    init(route: ToolRoute) {
        self.route = route
        _selectedSubID = State(initialValue: route.subID ?? route.tool.subs.first?.id ?? "")
    }

    private var tool: Tool { route.tool }

    private var subTool: SubTool? {
        tool.subs.first { $0.id == selectedSubID } ?? tool.subs.first
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            if let subTool {
                ToolFormView(tool: tool, subTool: subTool,
                             prefill: subTool.id == (route.subID ?? tool.subs.first?.id) ? route.prefill : nil)
                    .id(subTool.id)
            }
        }
        .background(AppColor.background.ignoresSafeArea())
        .navigationTitle(tool.title)
        .navigationBarTitleDisplayMode(.inline)
        .brandNavigationBar()
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text(tool.subtitle)
                .font(.system(size: 14))
                .foregroundStyle(Color(hex: 0xA9C2D6))
                .lineLimit(2)
            if tool.subs.count > 1 {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: Spacing.sm) {
                        ForEach(tool.subs) { sub in
                            ChipButton(title: sub.label, isSelected: sub.id == subTool?.id) {
                                withAnimation(.easeInOut(duration: 0.2)) { selectedSubID = sub.id }
                            }
                        }
                    }
                }
            }
        }
        .padding(.horizontal, Spacing.lg)
        .padding(.top, Spacing.md)
        .padding(.bottom, Spacing.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
        // Navy band in light mode; blends into the navy screen in navy mode.
        .background(Color.dynamic(dark: 0x00223D, light: 0x001A30))
        .overlay(alignment: .bottom) { Rectangle().fill(AppColor.cyan.opacity(0.14)).frame(height: 1) }
    }
}

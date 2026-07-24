import SwiftUI

/// Root of the Tools tab: a grid of every catalog tool.
struct ToolGridView: View {
    @EnvironmentObject private var authManager: AuthenticationManager
    @StateObject private var usage = UsageViewModel()
    private let tools = DIContainer.shared.catalog.tools

    private let columns = [GridItem(.flexible(), spacing: Spacing.lg),
                           GridItem(.flexible(), spacing: Spacing.lg)]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: Spacing.lg) {
                    ForEach(tools) { tool in
                        NavigationLink(value: tool) {
                            ToolCardView(tool: tool, locked: isLocked(tool))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(Spacing.lg)
            }
            .background(AppColor.backgroundGradient.ignoresSafeArea())
            .navigationTitle("Study Tools")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    UsagePill(snapshot: usage.snapshot)
                }
            }
            .task { await usage.refresh() }
            .navigationDestination(for: Tool.self) { tool in
                SubToolListView(tool: tool)
            }
            .navigationDestination(for: SubToolRoute.self) { route in
                ToolFormView(tool: route.tool, subTool: route.sub)
            }
        }
    }

    private func isLocked(_ tool: Tool) -> Bool {
        guard let required = tool.requiredPlan else { return false }
        guard let plan = authManager.currentUser?.plan else { return true }
        return plan.rank < required.rank
    }
}

struct SubToolRoute: Hashable {
    let tool: Tool
    let sub: SubTool
}

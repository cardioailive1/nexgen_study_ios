import SwiftUI

/// Tools tab: a searchable list of every catalog tool.
struct ToolGridView: View {
    @EnvironmentObject private var authManager: AuthenticationManager
    @StateObject private var usage = UsageViewModel()
    @State private var query = ""
    private let tools = DIContainer.shared.catalog.tools

    private var filtered: [Tool] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return tools }
        return tools.filter { $0.title.lowercased().contains(q) || $0.subtitle.lowercased().contains(q) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.md) {
                    searchField
                    VStack(spacing: 0) {
                        ForEach(Array(filtered.enumerated()), id: \.element.id) { index, tool in
                            NavigationLink(value: ToolRoute(tool: tool)) {
                                row(tool)
                            }
                            .buttonStyle(.plain)
                            if index < filtered.count - 1 {
                                Divider().overlay(AppColor.border)
                            }
                        }
                    }
                    .brandCard()
                    if filtered.isEmpty {
                        Text("No tools match \u{201C}\(query)\u{201D}.")
                            .font(AppFont.callout())
                            .foregroundStyle(AppColor.muted)
                            .padding(.top, Spacing.lg)
                    }
                }
                .padding(Spacing.lg)
            }
            .background(AppColor.background.ignoresSafeArea())
            .navigationTitle("Tools")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { UsagePill(snapshot: usage.snapshot) }
            }
            .brandNavigationBar()
            .task { await usage.refresh() }
            .navigationDestination(for: ToolRoute.self) { route in
                ToolWorkspaceView(route: route)
            }
            .navigationDestination(for: SubToolRoute.self) { route in
                ToolWorkspaceView(route: ToolRoute(tool: route.tool, subID: route.sub.id))
            }
        }
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(AppColor.muted)
            TextField("", text: $query, prompt: Text("Search tools").foregroundColor(AppColor.muted))
                .foregroundStyle(AppColor.text)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        }
        .padding(.horizontal, 14)
        .frame(height: 48)
        .brandCard(radius: Radius.md)
    }

    private func row(_ tool: Tool) -> some View {
        HStack(spacing: Spacing.md) {
            IconTile(systemName: tool.icon)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(tool.title)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(AppColor.text)
                    if let required = tool.requiredPlan, required.rank > Plan.scholar.rank {
                        Text(required.displayName)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(AppColor.accent)
                            .padding(.horizontal, 6)
                            .overlay(Capsule().strokeBorder(AppColor.borderStrong, lineWidth: 1))
                    }
                }
                Text(tool.subtitle)
                    .font(.system(size: 13))
                    .foregroundStyle(AppColor.muted)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            if isLocked(tool) {
                Image(systemName: "lock.fill")
                    .font(.caption)
                    .foregroundStyle(AppColor.muted)
            }
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(AppColor.muted)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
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

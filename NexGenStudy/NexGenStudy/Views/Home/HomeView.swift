import SwiftUI

struct HomeView: View {
    @EnvironmentObject var authManager: AuthManager
    @State private var selectedTool: Tool? = nil

    let columns = [GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {

                    // Welcome header
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Welcome back,")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text(authManager.user?.displayName ?? "Student")
                            .font(.title2.bold())
                            .foregroundStyle(.primary)
                    }
                    .padding(.horizontal)
                    .padding(.top, 8)

                    // Plan badge
                    PlanBadgeView()
                        .padding(.horizontal)

                    // Tools grid
                    Text("Tools")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal)

                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(Tool.allCases) { tool in
                            ToolCardView(tool: tool)
                                .onTapGesture {
                                    if tool.requiresResearcher && !(authManager.user?.isResearcher ?? false) {
                                        // Show upgrade prompt
                                        selectedTool = nil
                                    } else {
                                        selectedTool = tool
                                    }
                                }
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.bottom, 20)
            }
            .background(Color.background)
            .navigationTitle("NexGen Study")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Image("AppIcon")
                        .resizable()
                        .frame(width: 28, height: 28)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
            }
            .navigationDestination(item: $selectedTool) { tool in
                ToolView(tool: tool)
            }
        }
    }
}

struct ToolCardView: View {
    let tool: Tool
    @EnvironmentObject var authManager: AuthManager

    var isLocked: Bool {
        tool.requiresResearcher && !(authManager.user?.isResearcher ?? false)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: tool.icon)
                    .font(.title2)
                    .foregroundStyle(tool.color)
                Spacer()
                if isLocked {
                    Image(systemName: "lock.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Text(tool.rawValue)
                .font(.subheadline.bold())
                .foregroundStyle(.primary)
                .lineLimit(2)

            Text("\(tool.subTools.count) tools")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .background(Color.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(tool.color.opacity(0.2), lineWidth: 1)
        )
        .opacity(isLocked ? 0.6 : 1.0)
    }
}

struct PlanBadgeView: View {
    @EnvironmentObject var authManager: AuthManager

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(planColor)
                .frame(width: 8, height: 8)
            Text(planLabel)
                .font(.caption.bold())
                .foregroundStyle(planColor)
            Spacer()
            if !(authManager.user?.isPaid ?? false) {
                NavigationLink(destination: UpgradeView()) {
                    Text("Upgrade")
                        .font(.caption.bold())
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.accent)
                        .foregroundStyle(Color.background)
                        .clipShape(Capsule())
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.surface)
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    var planLabel: String {
        switch authManager.user?.plan {
        case "SCHOLAR":    return "Scholar Plan"
        case "RESEARCHER": return "Researcher Plan"
        default:           return "Trial Plan"
        }
    }

    var planColor: Color {
        switch authManager.user?.plan {
        case "SCHOLAR":    return .accent
        case "RESEARCHER": return Color(hex: "9B79FF")
        default:           return .orange
        }
    }
}

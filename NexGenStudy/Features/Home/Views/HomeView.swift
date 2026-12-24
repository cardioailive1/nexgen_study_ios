import SwiftUI

/// Home tab: greeting, "What are you working on?", recent work and quick tools.
struct HomeView: View {
    @Binding var selection: AppTab

    @EnvironmentObject private var authManager: AuthenticationManager
    @State private var ask = ""
    @State private var path = NavigationPath()
    @State private var recent: [SavedOutput] = []

    private let catalog = DIContainer.shared.catalog
    private let quickToolIDs = ["notes", "essay", "research", "slides", "flash", "clinical"]
    private let chips: [AskChip] = [
        AskChip(title: "Summarise a lecture", prefix: "Summarise my lecture on "),
        AskChip(title: "Draft an essay", prefix: "Draft an essay on "),
        AskChip(title: "Explain a concept", prefix: "Explain the concept of "),
        AskChip(title: "Format a citation", prefix: "Format a citation for ")
    ]

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.xl) {
                    greeting
                    askCard
                    if !recent.isEmpty { recentSection }
                    toolsSection
                }
                .padding(Spacing.lg)
            }
            .background(AppColor.background.ignoresSafeArea())
            .navigationTitle("Home")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { NexGenWordmark(markSize: 28, titleSize: 16) }
                ToolbarItem(placement: .principal) { Color.clear.frame(width: 1, height: 1) }
                ToolbarItem(placement: .topBarTrailing) { avatar }
            }
            .brandNavigationBar()
            .navigationDestination(for: ToolRoute.self) { route in
                ToolWorkspaceView(route: route)
            }
            .navigationDestination(for: SavedOutput.self) { saved in
                OutputRouterView(result: saved.result, readOnly: true)
            }
            .onAppear { recent = Array(DIContainer.shared.savedStore.all().prefix(4)) }
        }
    }

    // MARK: - Sections

    private var greeting: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Eyebrow(text: "Dashboard")
            Text(firstName.map { "Welcome back, \($0)" } ?? "Welcome back")
                .font(.system(size: 27, weight: .heavy))
                .foregroundStyle(AppColor.text)
            Text("What are you working on today?")
                .font(.system(size: 15))
                .foregroundStyle(AppColor.dim)
        }
    }

    private var askCard: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            TextField("", text: $ask,
                      prompt: Text("e.g. Flashcards on the cardiac cycle").foregroundColor(AppColor.muted),
                      axis: .vertical)
                .lineLimit(2...4)
                .font(.system(size: 16))
                .foregroundStyle(AppColor.text)
                .submitLabel(.go)
                .onSubmit(start)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Spacing.sm) {
                    ForEach(chips) { chip in
                        Button { ask = chip.prefix } label: {
                            Text(chip.title)
                                .font(.system(size: 13))
                                .foregroundStyle(AppColor.body)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(AppColor.accentSoft)
                                .clipShape(Capsule())
                                .overlay(Capsule().strokeBorder(AppColor.borderMid, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Button(action: start) {
                Text("Start")
                    .font(.system(size: 16, weight: .bold))
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .foregroundStyle(AppColor.onCyan)
                    .background(AppColor.cyan)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(Spacing.lg)
        .brandCard(strong: true)
        .shadow(color: AppColor.cyan.opacity(0.08), radius: 20)
    }

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            sectionHeader("Pick up where you left off", action: "See all") { selection = .history }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Spacing.md) {
                    ForEach(recent) { item in
                        NavigationLink(value: item) {
                            VStack(alignment: .leading, spacing: 6) {
                                Eyebrow(text: toolTitle(item.tool), color: AppColor.accent)
                                Text(item.title)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(AppColor.text)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.leading)
                                Spacer(minLength: 0)
                                Text(item.createdAt.formatted(.relative(presentation: .named)))
                                    .font(.system(size: 12))
                                    .foregroundStyle(AppColor.muted)
                            }
                            .padding(14)
                            .frame(width: 220, height: 112, alignment: .topLeading)
                            .brandCard()
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var toolsSection: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            sectionHeader("Tools", action: "All \(catalog.tools.count)") { selection = .tools }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                ForEach(quickToolIDs.compactMap { catalog.tool(id: $0) }) { tool in
                    NavigationLink(value: ToolRoute(tool: tool)) {
                        VStack(alignment: .leading, spacing: 10) {
                            IconTile(systemName: tool.icon, size: 34)
                            Text(shortName(tool))
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(AppColor.text)
                                .lineLimit(1)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .brandCard()
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var avatar: some View {
        Button { selection = .account } label: {
            Text(initials)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 34, height: 34)
                .background(AppColor.navyRaised)
                .clipShape(Circle())
                .overlay(Circle().strokeBorder(AppColor.cyan, lineWidth: 1.5))
        }
        .accessibilityLabel("Account")
    }

    private func sectionHeader(_ title: String, action: String, perform: @escaping () -> Void) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(AppColor.text)
            Spacer()
            Button(action, action: perform)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(AppColor.accent)
        }
    }

    // MARK: - Actions & helpers

    private func start() {
        let text = ask.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, let tool = catalog.tool(id: AskRouter.toolID(for: text)) else { return }
        path.append(ToolRoute(tool: tool, prefill: text))
        ask = ""
    }

    private var firstName: String? {
        authManager.currentUser?.fullName.split(separator: " ").first.map(String.init)
    }

    private var initials: String {
        let parts = (authManager.currentUser?.fullName ?? "").split(separator: " ")
        let letters = parts.prefix(2).compactMap(\.first)
        return letters.isEmpty ? "?" : String(letters).uppercased()
    }

    private func toolTitle(_ id: String) -> String {
        catalog.tool(id: id)?.title ?? id.capitalized
    }

    private func shortName(_ tool: Tool) -> String {
        switch tool.id {
        case "notes": return "Notes"
        case "essay": return "Essay"
        case "slides": return "Slides"
        case "flash": return "Flashcards"
        case "clinical": return "Nursing"
        default: return tool.title
        }
    }
}

/// A suggestion under the Home ask box that starts the sentence for you.
private struct AskChip: Identifiable {
    let title: String
    let prefix: String
    var id: String { title }
}

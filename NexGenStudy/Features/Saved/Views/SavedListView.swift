import SwiftUI

/// History tab: every generation saved on this device, newest first, grouped by
/// day. Nursing & Medicine answers are never saved.
struct SavedListView: View {
    @State private var items: [SavedOutput] = []
    @State private var filter: HistoryFilter = .all
    @State private var confirmClear = false

    private let catalog = DIContainer.shared.catalog

    var body: some View {
        NavigationStack {
            Group {
                if items.isEmpty {
                    emptyState
                } else {
                    list
                }
            }
            .background(AppColor.background.ignoresSafeArea())
            .navigationTitle("History")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if !items.isEmpty {
                    ToolbarItem(placement: .topBarLeading) {
                        Menu {
                            Button("Delete all history", role: .destructive) { confirmClear = true }
                        } label: {
                            Image(systemName: "ellipsis.circle").foregroundStyle(.white)
                        }
                        .accessibilityLabel("History options")
                    }
                }
            }
            .brandNavigationBar()
            .navigationDestination(for: SavedOutput.self) { saved in
                OutputRouterView(result: saved.result, readOnly: true)
            }
            .confirmationDialog("Delete all of your history? This can't be undone.",
                                isPresented: $confirmClear, titleVisibility: .visible) {
                Button("Delete all", role: .destructive) {
                    DIContainer.shared.savedStore.deleteAll()
                    reload()
                }
            }
        }
        .onAppear(perform: reload)
    }

    // MARK: - List

    private var list: some View {
        List {
            Section {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: Spacing.sm) {
                        ForEach(HistoryFilter.allCases) { f in
                            FilterChip(title: f.title, isSelected: filter == f) { filter = f }
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 4, leading: Spacing.lg, bottom: 4, trailing: Spacing.lg))

            ForEach(groups, id: \.title) { group in
                Section {
                    ForEach(group.items) { item in
                        NavigationLink(value: item) { row(item) }
                            .listRowBackground(AppColor.surface)
                            .swipeActions {
                                Button(role: .destructive) { delete(item) } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                    }
                } header: {
                    Eyebrow(text: group.title, color: AppColor.muted)
                }
            }

            Section {
                Text("Nursing & Medicine prompts are never saved, to protect patient details.")
                    .font(.system(size: 12))
                    .foregroundStyle(AppColor.muted)
                    .frame(maxWidth: .infinity)
                    .multilineTextAlignment(.center)
            }
            .listRowBackground(Color.clear)
        }
        .scrollContentBackground(.hidden)
        .listStyle(.insetGrouped)
    }

    private func row(_ item: SavedOutput) -> some View {
        HStack(spacing: Spacing.md) {
            IconTile(systemName: catalog.tool(id: item.tool)?.icon ?? "doc.text")
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(AppColor.text)
                    .lineLimit(1)
                Text("\(catalog.tool(id: item.tool)?.title ?? item.tool.capitalized) · \(timeLabel(item.createdAt))")
                    .font(.system(size: 12))
                    .foregroundStyle(AppColor.muted)
            }
        }
        .padding(.vertical, 4)
    }

    private var emptyState: some View {
        VStack(spacing: Spacing.md) {
            NexGenLogoMark(size: 64)
            Text("Nothing here yet")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(AppColor.text)
            Text("Everything you generate is saved here, so you can come back to it.")
                .font(AppFont.callout())
                .foregroundStyle(AppColor.dim)
                .multilineTextAlignment(.center)
        }
        .padding(Spacing.xxl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Grouping

    private var groups: [(title: String, items: [SavedOutput])] {
        let visible = items.filter { filter.includes($0.tool) }
        let calendar = Calendar.current
        let now = Date()
        var today: [SavedOutput] = [], week: [SavedOutput] = [], older: [SavedOutput] = []
        for item in visible {
            if calendar.isDateInToday(item.createdAt) {
                today.append(item)
            } else if let days = calendar.dateComponents([.day], from: item.createdAt, to: now).day, days < 7 {
                week.append(item)
            } else {
                older.append(item)
            }
        }
        return [("Today", today), ("Earlier this week", week), ("Older", older)].filter { !$0.1.isEmpty }
    }

    private func timeLabel(_ date: Date) -> String {
        Calendar.current.isDateInToday(date)
            ? date.formatted(date: .omitted, time: .shortened)
            : date.formatted(.dateTime.month(.abbreviated).day())
    }

    private func reload() {
        items = DIContainer.shared.savedStore.all()
    }

    private func delete(_ item: SavedOutput) {
        DIContainer.shared.savedStore.delete(id: item.id)
        reload()
    }
}

/// Category filter for History.
enum HistoryFilter: String, CaseIterable, Identifiable {
    case all, writing, study, research

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return "All"
        case .writing: return "Writing"
        case .study: return "Study"
        case .research: return "Research"
        }
    }

    func includes(_ tool: String) -> Bool {
        switch self {
        case .all: return true
        case .writing: return ["essay", "cite"].contains(tool)
        case .study: return ["notes", "lecture", "flash", "slides"].contains(tool)
        case .research: return ["research", "notebook", "stem"].contains(tool)
        }
    }
}

/// Filter capsule that reads well on the page background in both themes.
private struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(isSelected ? AppColor.text : AppColor.muted)
                .padding(.horizontal, 14)
                .frame(height: 34)
                .background(isSelected ? AppColor.accentSoft : Color.clear)
                .clipShape(Capsule())
                .overlay(Capsule().strokeBorder(isSelected ? AppColor.borderStrong : AppColor.borderMid, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

import SwiftUI

/// The Saved tab: locally stored outputs, newest first.
struct SavedListView: View {
    @State private var items: [SavedOutput] = []

    var body: some View {
        NavigationStack {
            Group {
                if items.isEmpty {
                    emptyState
                } else {
                    list
                }
            }
            .background(AppColor.backgroundGradient.ignoresSafeArea())
            .navigationTitle("Saved")
            .navigationDestination(for: SavedOutput.self) { saved in
                OutputRouterView(result: saved.result, readOnly: true)
            }
        }
        .onAppear(perform: reload)
    }

    private var list: some View {
        List {
            ForEach(items) { item in
                NavigationLink(value: item) {
                    VStack(alignment: .leading, spacing: Spacing.xs) {
                        Text(item.title)
                            .font(AppFont.callout())
                            .foregroundStyle(AppColor.text)
                            .lineLimit(1)
                        Text("\(item.tool.capitalized) · \(item.createdAt.formatted(date: .abbreviated, time: .shortened))")
                            .font(AppFont.caption())
                            .foregroundStyle(AppColor.muted)
                    }
                }
                .listRowBackground(AppColor.surface)
            }
            .onDelete(perform: delete)
        }
        .scrollContentBackground(.hidden)
    }

    private var emptyState: some View {
        VStack(spacing: Spacing.md) {
            Image(systemName: "bookmark")
                .font(.largeTitle)
                .foregroundStyle(AppColor.muted)
            Text("Saved outputs will appear here.")
                .font(AppFont.callout())
                .foregroundStyle(AppColor.dim)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func reload() {
        items = DIContainer.shared.savedStore.all()
    }

    private func delete(at offsets: IndexSet) {
        for index in offsets {
            DIContainer.shared.savedStore.delete(id: items[index].id)
        }
        reload()
    }
}

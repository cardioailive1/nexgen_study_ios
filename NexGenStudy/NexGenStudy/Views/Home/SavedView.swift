import SwiftUI

struct SavedView: View {
    @State private var outputs: [SavedOutput] = []
    @State private var selected: SavedOutput? = nil
    @State private var showDeleteAll = false

    var body: some View {
        NavigationStack {
            Group {
                if outputs.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "bookmark.slash")
                            .font(.system(size: 48))
                            .foregroundStyle(.tertiary)
                        Text("No saved outputs")
                            .font(.title3.bold())
                        Text("Generate content in any tool and tap Save to store it here for offline access.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 40)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        ForEach(outputs) { output in
                            SavedOutputRow(output: output)
                                .onTapGesture { selected = output }
                                .swipeActions(edge: .trailing) {
                                    Button(role: .destructive) {
                                        StorageService.shared.delete(id: output.id)
                                        loadOutputs()
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                }
                        }
                    }
                    .listStyle(.insetGrouped)
                    .scrollContentBackground(.hidden)
                }
            }
            .background(Color.background)
            .navigationTitle("Saved")
            .toolbar {
                if !outputs.isEmpty {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("Clear All") { showDeleteAll = true }
                            .foregroundStyle(.red)
                            .font(.caption)
                    }
                }
            }
            .alert("Delete All Saved Outputs?", isPresented: $showDeleteAll) {
                Button("Delete All", role: .destructive) {
                    StorageService.shared.deleteAll()
                    loadOutputs()
                }
                Button("Cancel", role: .cancel) {}
            }
            .sheet(item: $selected) { output in
                SavedDetailView(output: output)
            }
            .onAppear { loadOutputs() }
        }
    }

    func loadOutputs() {
        outputs = StorageService.shared.loadAll()
    }
}

struct SavedOutputRow: View {
    let output: SavedOutput

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(output.tool)
                    .font(.caption.bold())
                    .foregroundStyle(.accent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.accent.opacity(0.12))
                    .clipShape(Capsule())
                Spacer()
                Text(output.createdAt.formatted(date: .abbreviated, time: .omitted))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            Text(output.title)
                .font(.subheadline.bold())
                .lineLimit(1)
            Text(output.content)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
        .padding(.vertical, 4)
    }
}

struct SavedDetailView: View {
    let output: SavedOutput
    @Environment(\.dismiss) var dismiss
    @State private var copied = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Text(output.tool)
                            .font(.caption.bold())
                            .foregroundStyle(.accent)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color.accent.opacity(0.12))
                            .clipShape(Capsule())
                        Text("·")
                            .foregroundStyle(.tertiary)
                        Text(output.subTool)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(output.createdAt.formatted())
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }

                    MarkdownTextView(text: output.content)
                }
                .padding()
            }
            .background(Color.background)
            .navigationTitle(output.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Close") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        UIPasteboard.general.string = output.content
                        withAnimation { copied = true }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                            withAnimation { copied = false }
                        }
                    } label: {
                        Label(copied ? "Copied!" : "Copy", systemImage: copied ? "checkmark" : "doc.on.doc")
                    }
                }
            }
        }
    }
}

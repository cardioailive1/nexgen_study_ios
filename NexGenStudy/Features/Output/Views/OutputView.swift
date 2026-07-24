import SwiftUI

/// Displays a finished generation: markdown body plus a collapsible XAI panel.
struct OutputView: View {
    let result: GenerationResult
    var readOnly: Bool = false

    @State private var showXAI = false
    @State private var copied = false
    @State private var saved = false
    @State private var shareItem: ShareItem?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.lg) {
                header
                MarkdownView(text: result.body)
                if result.hasXAI { xaiPanel }
            }
            .padding(Spacing.lg)
        }
        .background(AppColor.backgroundGradient.ignoresSafeArea())
        .navigationTitle("Output")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button { export(.pdf) } label: { Label("Export PDF", systemImage: "doc.richtext") }
                    Button { export(.word) } label: { Label("Export Word", systemImage: "doc.text") }
                    if result.tool == "slides" {
                        Button { export(.pptx) } label: { Label("Export PowerPoint", systemImage: "rectangle.on.rectangle") }
                    }
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }
                .tint(AppColor.accent)
            }
        }
        .sheet(item: $shareItem) { item in
            ShareSheet(items: [item.url])
        }
    }

    private enum ExportFormat { case pdf, word, pptx }

    private func export(_ format: ExportFormat) {
        let title = result.subTool
        let url: URL?
        switch format {
        case .pdf:  url = StudyExporter.pdf(title: title, markdown: fullText)
        case .word: url = StudyExporter.word(title: title, markdown: fullText)
        case .pptx: url = StudyPptxExporter.pptx(from: result.body)
        }
        if let url { shareItem = ShareItem(url: url) }
    }

    private var header: some View {
        HStack {
            Label("Generated", systemImage: "sparkles")
                .font(AppFont.caption())
                .foregroundStyle(AppColor.accent)
            Spacer()
            Button {
                UIPasteboard.general.string = fullText
                withAnimation { copied = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                    withAnimation { copied = false }
                }
            } label: {
                Label(copied ? "Copied" : "Copy", systemImage: copied ? "checkmark" : "doc.on.doc")
                    .font(AppFont.caption())
                    .foregroundStyle(copied ? AppColor.success : AppColor.text)
            }
            if !readOnly {
                Button {
                    DIContainer.shared.savedStore.save(result)
                    withAnimation { saved = true }
                } label: {
                    Label(saved ? "Saved" : "Save", systemImage: saved ? "checkmark" : "bookmark")
                        .font(AppFont.caption())
                        .foregroundStyle(saved ? AppColor.success : AppColor.text)
                }
                .disabled(saved)
            }
        }
    }

    private var xaiPanel: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Button {
                withAnimation(.easeInOut) { showXAI.toggle() }
            } label: {
                HStack {
                    Image(systemName: "brain.head.profile")
                    Text("How I approached this")
                        .font(AppFont.callout())
                    Spacer()
                    Image(systemName: showXAI ? "chevron.up" : "chevron.down")
                        .font(.caption)
                }
                .foregroundStyle(AppColor.violet)
            }
            if showXAI {
                MarkdownView(text: result.xai)
            }
        }
        .padding(Spacing.lg)
        .background(AppColor.violet.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: Radius.md))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.md)
                .stroke(AppColor.violet.opacity(0.2), lineWidth: 1)
        )
    }

    private var fullText: String {
        result.hasXAI ? "\(result.body)\n\n---\n\(result.xai)" : result.body
    }
}

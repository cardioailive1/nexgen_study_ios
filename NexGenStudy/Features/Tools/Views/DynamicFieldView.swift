import SwiftUI
import UniformTypeIdentifiers

/// Renders one catalog field bound to its value string.
struct DynamicFieldView: View {
    let field: Field
    @Binding var value: String

    @State private var importing = false
    @State private var importNote: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(field.label.uppercased())
                .font(AppFont.caption())
                .foregroundStyle(AppColor.dim)

            switch field.type {
            case .text:
                styledInput { TextField(field.placeholder ?? "", text: $value) }
            case .select:
                selectMenu
            case .textarea, .upload:
                attachButton
                textArea
            }
        }
    }

    private var attachButton: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Button {
                importing = true
            } label: {
                Label("Attach file", systemImage: "paperclip")
                    .font(AppFont.caption())
                    .foregroundStyle(AppColor.accent)
            }
            if let importNote {
                Text(importNote)
                    .font(AppFont.caption())
                    .foregroundStyle(AppColor.muted)
            }
        }
        .fileImporter(isPresented: $importing,
                      allowedContentTypes: [.pdf, .plainText, .commaSeparatedText, .json, .rtf, .text],
                      allowsMultipleSelection: false) { result in
            handleImport(result)
        }
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        guard case let .success(urls) = result, let url = urls.first else { return }
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        if let text = DocumentTextExtractor.text(from: url), !text.isEmpty {
            value = value.isEmpty ? text : value + "\n\n" + text
            importNote = "Added \(url.lastPathComponent)."
        } else {
            importNote = "Couldn't read that file. Paste the text instead."
        }
    }

    private var selectMenu: some View {
        Menu {
            ForEach(field.options ?? [], id: \.self) { option in
                Button(option) { value = option }
            }
        } label: {
            HStack {
                Text(value.isEmpty ? (field.placeholder ?? "Select") : value)
                    .foregroundStyle(AppColor.text)
                Spacer()
                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption)
                    .foregroundStyle(AppColor.muted)
            }
            .padding(Spacing.md)
            .background(AppColor.panel)
            .clipShape(RoundedRectangle(cornerRadius: Radius.sm))
            .overlay(RoundedRectangle(cornerRadius: Radius.sm).stroke(AppColor.border, lineWidth: 1))
        }
    }

    private var textArea: some View {
        ZStack(alignment: .topLeading) {
            if value.isEmpty, let placeholder = field.placeholder {
                Text(placeholder)
                    .font(AppFont.body())
                    .foregroundStyle(AppColor.muted)
                    .padding(Spacing.md + 2)
            }
            TextEditor(text: $value)
                .font(AppFont.body())
                .foregroundStyle(AppColor.text)
                .frame(minHeight: CGFloat((field.rows ?? 4) * 22))
                .scrollContentBackground(.hidden)
                .padding(Spacing.sm)
        }
        .background(AppColor.panel)
        .clipShape(RoundedRectangle(cornerRadius: Radius.sm))
        .overlay(RoundedRectangle(cornerRadius: Radius.sm).stroke(AppColor.border, lineWidth: 1))
    }

    private func styledInput<V: View>(@ViewBuilder _ input: () -> V) -> some View {
        input()
            .font(AppFont.body())
            .foregroundStyle(AppColor.text)
            .padding(Spacing.md)
            .background(AppColor.panel)
            .clipShape(RoundedRectangle(cornerRadius: Radius.sm))
            .overlay(RoundedRectangle(cornerRadius: Radius.sm).stroke(AppColor.border, lineWidth: 1))
    }
}

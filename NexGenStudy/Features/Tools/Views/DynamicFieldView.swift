import SwiftUI

/// Renders one catalog field bound to its value string.
struct DynamicFieldView: View {
    let field: Field
    @Binding var value: String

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
                textArea
            }

            if field.type == .upload {
                Text("Paste text below (file upload arrives in a later release).")
                    .font(AppFont.caption())
                    .foregroundStyle(AppColor.muted)
            }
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

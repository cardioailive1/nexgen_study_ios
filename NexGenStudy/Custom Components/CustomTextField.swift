import SwiftUI

/// Labelled text field: a small title above, a styled input, and an optional
/// hint below. Signature is shared with `CustomSecureField`.
struct CustomTextField: View {
    let title: String
    let placeholder: String
    @Binding var text: String
    var keyboard: UIKeyboardType = .default
    var contentType: UITextContentType? = nil
    var hint: String? = nil

    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(title)
                .font(AppFont.caption())
                .foregroundStyle(AppColor.dim)

            TextField("", text: $text,
                      prompt: Text(placeholder).foregroundColor(AppColor.muted))
                .font(AppFont.body())
                .foregroundStyle(AppColor.text)
                .keyboardType(keyboard)
                .textContentType(contentType)
                .focused($focused)
                .padding(.horizontal, Spacing.lg)
                .padding(.vertical, Spacing.md + 2)
                .background(AppColor.panel)
                .clipShape(RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
                        .strokeBorder(focused ? AppColor.accent : AppColor.lift, lineWidth: 1)
                )
                .animation(.easeInOut(duration: 0.15), value: focused)

            if let hint {
                Text(hint)
                    .font(AppFont.caption())
                    .foregroundStyle(AppColor.muted)
            }
        }
    }
}

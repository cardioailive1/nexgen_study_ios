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
        VStack(alignment: .leading, spacing: 7) {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(AppColor.text)

            TextField("", text: $text,
                      prompt: Text(placeholder).foregroundColor(AppColor.muted))
                .font(AppFont.body())
                .foregroundStyle(AppColor.text)
                .keyboardType(keyboard)
                .textContentType(contentType)
                .focused($focused)
                .padding(.horizontal, Spacing.lg)
                .frame(minHeight: 50)
                .background(AppColor.panel)
                .clipShape(RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
                        .strokeBorder(focused ? AppColor.cyan : AppColor.lift, lineWidth: focused ? 1.5 : 1)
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

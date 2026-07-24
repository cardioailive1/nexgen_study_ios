import SwiftUI

/// Secure entry with a show/hide toggle. Same labelled layout as
/// `CustomTextField`.
struct CustomSecureField: View {
    let title: String
    let placeholder: String
    @Binding var text: String
    var hint: String? = nil

    @State private var isRevealed = false
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(title)
                .font(AppFont.caption())
                .foregroundStyle(AppColor.dim)

            HStack(spacing: Spacing.md) {
                Group {
                    if isRevealed {
                        TextField("", text: $text, prompt: prompt)
                    } else {
                        SecureField("", text: $text, prompt: prompt)
                    }
                }
                .font(AppFont.body())
                .foregroundStyle(AppColor.text)
                .textContentType(.password)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .focused($focused)

                Button {
                    isRevealed.toggle()
                } label: {
                    Image(systemName: isRevealed ? "eye.slash.fill" : "eye.fill")
                        .foregroundStyle(AppColor.muted)
                }
            }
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

    private var prompt: Text {
        Text(placeholder).foregroundColor(AppColor.muted)
    }
}

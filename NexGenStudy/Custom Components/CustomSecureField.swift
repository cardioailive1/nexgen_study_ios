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
        VStack(alignment: .leading, spacing: 7) {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(AppColor.text)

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

    private var prompt: Text {
        Text(placeholder).foregroundColor(AppColor.muted)
    }
}

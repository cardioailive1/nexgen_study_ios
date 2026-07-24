import SwiftUI

/// Inline form error. Renders nothing when there is no message.
struct InlineErrorBanner: View {
    let message: String?

    var body: some View {
        if let message {
            Text(message)
                .font(AppFont.caption())
                .foregroundStyle(AppColor.danger)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Spacing.md)
                .background(AppColor.danger.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: Radius.sm)
                        .stroke(AppColor.danger.opacity(0.25), lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: Radius.sm))
                .accessibilityAddTraits(.isStaticText)
        }
    }
}

#Preview {
    VStack(spacing: Spacing.lg) {
        InlineErrorBanner(message: "Invalid email or password.")
        InlineErrorBanner(message: nil)
    }
    .padding()
    .background(AppColor.background)
}

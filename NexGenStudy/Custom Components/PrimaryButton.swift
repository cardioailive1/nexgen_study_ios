import SwiftUI

/// Full-width primary CTA: solid logo cyan with navy text and a soft glow.
struct PrimaryButton: View {
    let title: String
    var isLoading: Bool = false
    var isEnabled: Bool = true
    var systemImage: String? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                if isLoading {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .tint(AppColor.onCyan)
                } else {
                    HStack(spacing: Spacing.sm) {
                        if let systemImage { Image(systemName: systemImage) }
                        Text(title)
                    }
                    .font(.system(size: 17, weight: .bold))
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .foregroundStyle(AppColor.onCyan)
            .background(AppColor.cyan)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .shadow(color: AppColor.cyan.opacity(isEnabled ? 0.3 : 0), radius: 14, y: 4)
        }
        .disabled(!isEnabled || isLoading)
        .opacity(isEnabled ? 1 : 0.5)
        .animation(.easeInOut(duration: 0.15), value: isEnabled)
    }
}

/// Outlined secondary CTA, the same size as `PrimaryButton`.
struct OutlineButton: View {
    let title: String
    var systemImage: String? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.sm) {
                if let systemImage { Image(systemName: systemImage) }
                Text(title)
            }
            .font(.system(size: 16, weight: .semibold))
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .foregroundStyle(AppColor.text)
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(AppColor.borderMid, lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

/// Text-style secondary button.
struct SecondaryButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(AppFont.callout())
                .foregroundStyle(AppColor.accent)
        }
    }
}

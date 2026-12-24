import SwiftUI

// Shared building blocks for the Corverxis redesign.

/// Small letter-spaced caption ("DASHBOARD", "WRITING"), as in the logo.
struct Eyebrow: View {
    let text: String
    var color: Color = AppColor.eyebrow

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 11, weight: .medium, design: .monospaced))
            .tracking(2.4)
            .foregroundStyle(color)
    }
}

/// Sun / moon button that flips between navy and light mode.
struct ThemeToggleButton: View {
    @AppStorage(AppTheme.storageKey) private var themeRaw = AppTheme.navy.rawValue

    private var theme: AppTheme { AppTheme(rawValue: themeRaw) ?? .navy }

    var body: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.25)) { themeRaw = theme.toggled.rawValue }
        } label: {
            // Shows what you switch *to*: a sun in navy mode, a moon in light mode.
            Image(systemName: theme.toggled.systemImage)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(AppColor.cyan.opacity(0.3), lineWidth: 1)
                )
        }
        .accessibilityLabel(theme == .light ? "Switch to navy mode" : "Switch to light mode")
    }
}

/// Rounded square tile holding a tool's SF Symbol.
struct IconTile: View {
    let systemName: String
    var size: CGFloat = 38

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: size * 0.45, weight: .semibold))
            .foregroundStyle(AppColor.accent)
            .frame(width: size, height: size)
            .background(AppColor.accentSoft)
            .clipShape(RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                    .strokeBorder(AppColor.borderMid, lineWidth: 1)
            )
    }
}

/// Selectable capsule used for sub-tool and filter choices.
struct ChipButton: View {
    let title: String
    var isSelected: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: isSelected ? .semibold : .medium))
                .foregroundStyle(isSelected ? Color.white : Color(hex: 0xA9C2D6))
                .padding(.horizontal, 14)
                .frame(height: 36)
                .background(isSelected ? AppColor.cyan.opacity(0.18) : Color.clear)
                .clipShape(Capsule())
                .overlay(
                    Capsule().strokeBorder(AppColor.cyan.opacity(isSelected ? 0.55 : 0.22), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

extension View {
    /// Card look: surface fill, thin border, rounded corners.
    func brandCard(radius: CGFloat = Radius.lg, strong: Bool = false) -> some View {
        self
            .background(AppColor.surface)
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(strong ? AppColor.borderStrong : AppColor.border, lineWidth: 1)
            )
    }

    /// Navy navigation bar with white title in both themes, plus the theme toggle.
    func brandNavigationBar(showsThemeToggle: Bool = true) -> some View {
        self
            .toolbarBackground(AppColor.navy, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                if showsThemeToggle {
                    ToolbarItem(placement: .topBarTrailing) { ThemeToggleButton() }
                }
            }
    }

    /// Full-width bar pinned above the tab bar / home indicator.
    func bottomActionBar<Bar: View>(@ViewBuilder _ bar: () -> Bar) -> some View {
        self.safeAreaInset(edge: .bottom, spacing: 0) {
            bar()
                .padding(.horizontal, Spacing.lg)
                .padding(.vertical, Spacing.md)
                .frame(maxWidth: .infinity)
                .background(AppColor.background)
                .overlay(alignment: .top) { Rectangle().fill(AppColor.border).frame(height: 1) }
        }
    }
}

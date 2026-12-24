import SwiftUI
import UIKit

/// Corverxis brand palette. Navy is the default look; every colour below also
/// has a light-mode value, picked automatically from the active colour scheme
/// (see `AppTheme`). The navigation and tab bars stay navy in both modes.
enum AppColor {
    // Brand constants — the same in both modes
    static let navy       = Color(hex: 0x001A30)   // logo background: nav bar, tab bar, headers
    static let navyRaised = Color(hex: 0x032B4A)
    static let cyan       = Color(hex: 0x00C8FF)   // logo cyan: fills, buttons, the mark
    static let onCyan     = Color(hex: 0x001A30)   // text on a cyan fill

    // Surfaces
    static let background = Color.dynamic(dark: 0x00223D, light: 0xE8F6FC)
    static let surface    = Color.dynamic(dark: 0x032B4A, light: 0xFFFFFF)
    /// Input and inset backgrounds.
    static let panel      = Color.dynamic(dark: 0x001A30, light: 0xF7FCFE)
    /// Resting input border.
    static let lift       = Color.dynamic(dark: 0x00C8FF, light: 0x93CFE6, darkAlpha: 0.28)

    // Borders
    static let border       = Color.dynamic(dark: 0x00C8FF, light: 0xCBE7F3, darkAlpha: 0.12)
    static let borderMid    = Color.dynamic(dark: 0x00C8FF, light: 0xA9D9EC, darkAlpha: 0.22)
    static let borderStrong = Color.dynamic(dark: 0x00C8FF, light: 0x6FC0DE, darkAlpha: 0.42)

    // Text
    static let text    = Color.dynamic(dark: 0xFFFFFF, light: 0x001A30)
    static let body    = Color.dynamic(dark: 0xC9DAE7, light: 0x1F3A52)
    static let dim     = Color.dynamic(dark: 0xA9C2D6, light: 0x3E5A72)
    static let muted   = Color.dynamic(dark: 0x8FB0C9, light: 0x56708A)
    /// Small letter-spaced captions, as in the logo's "TECHNOLOGIES" line.
    static let eyebrow = Color.dynamic(dark: 0x4FC9F0, light: 0x00739A)

    // Accent. `accent` is for text, icons and tint (darker in light mode so it
    // stays readable on white); use `cyan` for filled buttons.
    static let accent     = Color.dynamic(dark: 0x00C8FF, light: 0x00739A)
    static let accentSoft = Color.dynamic(dark: 0x00C8FF, light: 0x00C8FF, darkAlpha: 0.10, lightAlpha: 0.12)

    // Status
    static let success = Color.dynamic(dark: 0x4FD6A5, light: 0x0B7A55)
    static let warning = Color.dynamic(dark: 0xFFC85C, light: 0x8A5A00)
    static let danger  = Color.dynamic(dark: 0xFF8A8A, light: 0xB42318)
    static let violet  = Color.dynamic(dark: 0xB9A2FF, light: 0x5B3FC4)

    /// Screen background (kept as a gradient type so existing call sites work).
    static let backgroundGradient = LinearGradient(
        colors: [background, background],
        startPoint: .top,
        endPoint: .bottom
    )

    /// Primary call-to-action fill: solid logo cyan.
    static let accentGradient = LinearGradient(
        colors: [cyan, cyan],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

extension Color {
    /// A colour that follows the active colour scheme.
    static func dynamic(dark: UInt32, light: UInt32, darkAlpha: CGFloat = 1, lightAlpha: CGFloat = 1) -> Color {
        Color(UIColor { traits in
            traits.userInterfaceStyle == .light
                ? UIColor(hex: light, alpha: lightAlpha)
                : UIColor(hex: dark, alpha: darkAlpha)
        })
    }
}

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(
            red:   CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue:  CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }
}

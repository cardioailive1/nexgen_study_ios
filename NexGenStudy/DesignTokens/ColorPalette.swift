import SwiftUI

/// Brand palette, mirroring the NexGen Study web app's CSS custom properties.
enum AppColor {
    // Surfaces
    static let background = Color(hex: 0x0F2645)
    static let surface    = Color(hex: 0x162E52)
    static let panel      = Color(hex: 0x1B3560)
    static let lift       = Color(hex: 0x1E3D6E)

    // Borders — accent at low alpha, as on the web
    static let border       = Color(hex: 0x00C8FF, alpha: 0.10)
    static let borderMid    = Color(hex: 0x00C8FF, alpha: 0.20)
    static let borderStrong = Color(hex: 0x00C8FF, alpha: 0.38)

    // Text
    static let text  = Color(hex: 0xE8F2FB)
    static let dim   = Color(hex: 0x9BC0D8)
    static let muted = Color(hex: 0x5A84A8)

    // Accent
    static let accent     = Color(hex: 0x00C8FF)
    static let accentSoft = Color(hex: 0x00C8FF, alpha: 0.12)

    // Status
    static let success = Color(hex: 0x00C896)
    static let warning = Color(hex: 0xFFB830)
    static let danger  = Color(hex: 0xFF5C5C)
    static let violet  = Color(hex: 0x9B79FF)

    /// Primary app background gradient.
    static let backgroundGradient = LinearGradient(
        colors: [Color(hex: 0x0F2645), Color(hex: 0x0A1B33)],
        startPoint: .top,
        endPoint: .bottom
    )

    /// Accent gradient used on primary calls to action.
    static let accentGradient = LinearGradient(
        colors: [Color(hex: 0x00C8FF), Color(hex: 0x0077B6)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

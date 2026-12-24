import SwiftUI

/// Navy (dark) or light. Navy is the default; the choice is stored on the
/// device and applied at the app root with `.preferredColorScheme`.
enum AppTheme: String, CaseIterable, Identifiable {
    case navy
    case light

    /// `@AppStorage` key shared by every control that reads or changes the theme.
    static let storageKey = "ns_theme"

    var id: String { rawValue }

    var colorScheme: ColorScheme { self == .light ? .light : .dark }

    var label: String { self == .light ? "Light" : "Navy" }

    var systemImage: String { self == .light ? "sun.max" : "moon" }

    var toggled: AppTheme { self == .light ? .navy : .light }
}

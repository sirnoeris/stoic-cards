import SwiftUI

enum AppearancePreference: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

enum StoicTheme {
    static let lightBackground = Color(red: 0.957, green: 0.937, blue: 0.902)
    static let lightSurface = Color(red: 0.984, green: 0.973, blue: 0.949)
    static let lightText = Color(red: 0.165, green: 0.149, blue: 0.122)
    static let lightSecondary = Color(red: 0.325, green: 0.298, blue: 0.259)
    static let lightAccent = Color(red: 0.416, green: 0.306, blue: 0.165)
    static let lightAccentSoft = Color(red: 0.910, green: 0.875, blue: 0.816)

    static let darkBackground = Color(red: 0.086, green: 0.078, blue: 0.071)
    static let darkSurface = Color(red: 0.129, green: 0.118, blue: 0.102)
    static let darkText = Color(red: 0.902, green: 0.875, blue: 0.831)
    static let darkSecondary = Color(red: 0.769, green: 0.729, blue: 0.682)
    static let darkAccent = Color(red: 0.831, green: 0.706, blue: 0.514)
    static let darkAccentSoft = Color(red: 0.227, green: 0.208, blue: 0.173)

    static func background(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? darkBackground : lightBackground
    }

    static func surface(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? darkSurface : lightSurface
    }

    static func text(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? darkText : lightText
    }

    static func secondary(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? darkSecondary : lightSecondary
    }

    static func accent(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? darkAccent : lightAccent
    }

    static func accentSoft(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? darkAccentSoft : lightAccentSoft
    }

    static func buttonLabel(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? darkBackground : lightSurface
    }
}

struct StoicBackground: ViewModifier {
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        content
            .background(StoicTheme.background(scheme).ignoresSafeArea())
    }
}

extension View {
    func stoicBackground() -> some View {
        modifier(StoicBackground())
    }
}

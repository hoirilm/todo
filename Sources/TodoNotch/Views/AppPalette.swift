import AppKit
import SwiftUI

extension AppTheme {
    var preferredColorScheme: ColorScheme? {
        switch self {
        case .dark: return .dark
        case .light: return .light
        case .system: return nil
        }
    }

    var nsAppearance: NSAppearance? {
        switch self {
        case .dark: return NSAppearance(named: .darkAqua)
        case .light: return NSAppearance(named: .aqua)
        case .system: return nil
        }
    }
}

struct AppPalette {
    let colorScheme: ColorScheme

    var isDark: Bool { colorScheme == .dark }

    var surface: Color {
        isDark ? Color(red: 0.055, green: 0.059, blue: 0.075) : Color(red: 0.965, green: 0.973, blue: 0.988)
    }

    var notchExpandedTop: Color {
        isDark ? Color.black : Color.white
    }

    var card: Color {
        isDark ? Color(red: 0.115, green: 0.122, blue: 0.145) : Color.white
    }

    var rowHover: Color {
        isDark ? Color.white.opacity(0.06) : Color.black.opacity(0.045)
    }

    var subtleFill: Color {
        isDark ? Color.white.opacity(0.07) : Color.black.opacity(0.055)
    }

    var subtleBanner: Color {
        isDark ? Color.white.opacity(0.04) : Color.black.opacity(0.035)
    }

    var border: Color {
        isDark ? Color.white.opacity(0.11) : Color.black.opacity(0.10)
    }

    var divider: Color {
        isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.08)
    }

    var textPrimary: Color {
        isDark ? Color.white.opacity(0.95) : Color(red: 0.07, green: 0.09, blue: 0.15)
    }

    var textSecondary: Color {
        isDark ? Color.white.opacity(0.68) : Color(red: 0.29, green: 0.33, blue: 0.41)
    }

    var textMuted: Color {
        isDark ? Color.white.opacity(0.46) : Color(red: 0.44, green: 0.48, blue: 0.56)
    }

    var textCompleted: Color {
        isDark ? Color.white.opacity(0.42) : Color.black.opacity(0.38)
    }

    var accent: Color {
        isDark ? Color(red: 0.541, green: 0.706, blue: 0.973) : Color(red: 0.102, green: 0.451, blue: 0.910)
    }

    var accentFill: Color {
        isDark ? Color(red: 0.259, green: 0.522, blue: 0.957) : Color(red: 0.102, green: 0.451, blue: 0.910)
    }

    var star: Color {
        isDark ? Color(red: 0.984, green: 0.737, blue: 0.016) : Color(red: 0.898, green: 0.580, blue: 0.0)
    }

    var danger: Color {
        isDark ? Color(red: 0.949, green: 0.545, blue: 0.510) : Color(red: 0.851, green: 0.188, blue: 0.145)
    }

    var success: Color {
        isDark ? Color(red: 0.204, green: 0.659, blue: 0.325) : Color(red: 0.094, green: 0.502, blue: 0.220)
    }

    var checkboxRing: Color {
        isDark ? Color.white.opacity(0.45) : Color.black.opacity(0.30)
    }

    var faintStar: Color {
        isDark ? Color.white.opacity(0.18) : Color.black.opacity(0.16)
    }
}

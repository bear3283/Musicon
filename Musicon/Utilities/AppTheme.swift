//
//  AppTheme.swift
//  Musicon
//
//  사용자 선택 가능 테마 (6종). 시스템 다크/라이트 자동 모드 대체.
//

import SwiftUI

// MARK: - Theme Enumeration

enum AppTheme: String, CaseIterable, Identifiable {
    case cloudDancer
    case mocha
    case midnight
    case atlantic
    case terracotta
    case hematite

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .cloudDancer: return "클라우드 댄서"
        case .mocha:       return "모카"
        case .midnight:    return "미드나잇"
        case .atlantic:    return "애틀랜틱"
        case .terracotta:  return "테라코타"
        case .hematite:    return "헤마타이트"
        }
    }

    var subtitle: String {
        switch self {
        case .cloudDancer: return "차분한 오프-화이트 (Pantone 2026)"
        case .mocha:       return "따뜻한 카페 톤"
        case .midnight:    return "깊은 다크 (AMOLED 친화)"
        case .atlantic:    return "차분한 블루"
        case .terracotta:  return "따뜻한 클레이 톤"
        case .hematite:    return "부드러운 차콜 다크"
        }
    }

    var emoji: String {
        switch self {
        case .cloudDancer: return "☁️"
        case .mocha:       return "☕"
        case .midnight:    return "🌑"
        case .atlantic:    return "🌊"
        case .terracotta:  return "🏛️"
        case .hematite:    return "🌒"
        }
    }

    var isDark: Bool {
        switch self {
        case .midnight, .hematite: return true
        default: return false
        }
    }

    // MARK: Palette

    var palette: Palette {
        switch self {
        case .cloudDancer:
            return Palette(
                surface:        Color(hex: "#F0EEE9"),
                surfaceCard:    Color.white,
                surfaceSubtle:  Color(hex: "#E1DDD8"),
                borderLight:    Color(hex: "#C8C2BC"),
                textPrimary:    Color(hex: "#1A1A2E"),
                textSecondary:  Color(hex: "#756F6B"),
                textTertiary:   Color(hex: "#A8A4A0"),
                accent:         Color(hex: "#7AB6D9")
            )

        case .mocha:
            return Palette(
                surface:        Color(hex: "#F5EFE8"),
                surfaceCard:    Color(hex: "#FAF7F2"),
                surfaceSubtle:  Color(hex: "#E8DDD0"),
                borderLight:    Color(hex: "#D4C3B0"),
                textPrimary:    Color(hex: "#4A3528"),
                textSecondary:  Color(hex: "#7A6452"),
                textTertiary:   Color(hex: "#A89887"),
                accent:         Color(hex: "#C19A6B")
            )

        case .midnight:
            return Palette(
                surface:        Color(hex: "#121212"),
                surfaceCard:    Color(hex: "#1E1E1E"),
                surfaceSubtle:  Color(hex: "#1A1A1A"),
                borderLight:    Color(hex: "#2F2F2F"),
                textPrimary:    Color(hex: "#F0EEE9"),
                textSecondary:  Color(hex: "#B5B0AB"),
                textTertiary:   Color(hex: "#807A75"),
                accent:         Color(hex: "#95C8E5")
            )

        case .atlantic:
            return Palette(
                surface:        Color(hex: "#EFF4F8"),
                surfaceCard:    Color.white,
                surfaceSubtle:  Color(hex: "#DCE5EE"),
                borderLight:    Color(hex: "#BFCCDB"),
                textPrimary:    Color(hex: "#1E3A5F"),
                textSecondary:  Color(hex: "#5A7390"),
                textTertiary:   Color(hex: "#8FA2B7"),
                accent:         Color(hex: "#2E5C8A")
            )

        case .terracotta:
            return Palette(
                surface:        Color(hex: "#F7EBE5"),
                surfaceCard:    Color.white,
                surfaceSubtle:  Color(hex: "#E9D5CA"),
                borderLight:    Color(hex: "#D4B5A3"),
                textPrimary:    Color(hex: "#5D2E1F"),
                textSecondary:  Color(hex: "#8A5B47"),
                textTertiary:   Color(hex: "#B69680"),
                accent:         Color(hex: "#C56B4F")
            )

        case .hematite:
            return Palette(
                surface:        Color(hex: "#1A1816"),
                surfaceCard:    Color(hex: "#25221F"),
                surfaceSubtle:  Color(hex: "#221F1D"),
                borderLight:    Color(hex: "#3A3531"),
                textPrimary:    Color(hex: "#F0EEE9"),
                textSecondary:  Color(hex: "#B5AFA8"),
                textTertiary:   Color(hex: "#85807A"),
                accent:         Color(hex: "#95C8E5")
            )
        }
    }

    struct Palette {
        let surface: Color
        let surfaceCard: Color
        let surfaceSubtle: Color
        let borderLight: Color
        let textPrimary: Color
        let textSecondary: Color
        let textTertiary: Color
        let accent: Color
    }
}

// MARK: - ThemeManager

@Observable
final class ThemeManager {
    static let shared = ThemeManager()

    private static let storageKey = "appTheme"

    var current: AppTheme {
        didSet {
            UserDefaults.standard.set(current.rawValue, forKey: Self.storageKey)
        }
    }

    private init() {
        let saved = UserDefaults.standard.string(forKey: Self.storageKey)
        self.current = AppTheme(rawValue: saved ?? "") ?? .cloudDancer
    }
}

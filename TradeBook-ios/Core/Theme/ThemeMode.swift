import SwiftUI

enum ThemeMode: String, CaseIterable, Identifiable, Sendable {
    case light
    case dark
    case system

    var id: String { rawValue }

    var titleKey: L10n.Key {
        switch self {
        case .light: return .themeLight
        case .dark: return .themeDark
        case .system: return .themeSystem
        }
    }

    var title: String {
        L10n.tr(titleKey)
    }

    var subtitleKey: L10n.Key {
        switch self {
        case .light: return .themeLightSubtitle
        case .dark: return .themeDarkSubtitle
        case .system: return .themeSystemSubtitle
        }
    }

    var systemImage: String {
        switch self {
        case .light: return "sun.max.fill"
        case .dark: return "moon.fill"
        case .system: return "iphone"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .light: return .light
        case .dark: return .dark
        case .system: return nil
        }
    }
}

@Observable
@MainActor
final class ThemeManager {
    private static let storageKey = "tradebook_theme_mode"

    var mode: ThemeMode {
        didSet {
            UserDefaults.standard.set(mode.rawValue, forKey: Self.storageKey)
        }
    }

    init() {
        let saved = UserDefaults.standard.string(forKey: Self.storageKey)
        self.mode = ThemeMode(rawValue: saved ?? "") ?? .dark
    }
}

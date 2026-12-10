import Foundation
import Observation
import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case system
    case uk
    case en

    var id: String { rawValue }

    var titleKey: L10n.Key {
        switch self {
        case .system: return .languageSystem
        case .uk: return .languageUkrainian
        case .en: return .languageEnglish
        }
    }

    var title: String {
        L10n.tr(titleKey)
    }

    /// Effective language code supported by the app ("uk" or "en").
    var resolvedCode: String {
        switch self {
        case .uk:
            return "uk"
        case .en:
            return "en"
        case .system:
            return Self.systemLanguageCode
        }
    }

    var locale: Locale {
        Locale(identifier: resolvedCode)
    }

    private static var systemLanguageCode: String {
        for preferred in Locale.preferredLanguages {
            let code = Locale(identifier: preferred).language.languageCode?.identifier ?? preferred
            if code.hasPrefix("uk") { return "uk" }
            if code.hasPrefix("en") { return "en" }
        }
        return "en"
    }
}

@Observable
@MainActor
final class LanguageManager {
    static let storageKey = "tradebook_app_language"

    var language: AppLanguage {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: Self.storageKey)
            L10n.setCurrentLanguage(language)
        }
    }

    var locale: Locale {
        language.locale
    }

    init() {
        let saved = UserDefaults.standard.string(forKey: Self.storageKey)
        let resolved = AppLanguage(rawValue: saved ?? "") ?? .system
        self.language = resolved
        L10n.setCurrentLanguage(resolved)
    }

    func tr(_ key: L10n.Key) -> String {
        _ = language
        return L10n.tr(key, language: language)
    }

    func tr(_ key: L10n.Key, _ arguments: any L10nFormatArg...) -> String {
        _ = language
        let format = L10n.tr(key, language: language)
        let cArgs = arguments.map(\.cVarArg)
        return String(format: format, locale: language.locale, arguments: cArgs)
    }
}

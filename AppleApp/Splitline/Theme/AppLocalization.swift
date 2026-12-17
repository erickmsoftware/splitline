import Foundation
import SplitlineCore
import SwiftUI

// MARK: - Supported In-App Languages (Including Mexican Spanish es-MX)

public enum SplitlineLanguage: String, CaseIterable, Identifiable, Codable, Sendable {
    case system
    case english = "en"
    case spanishMX = "es-MX"
    case german = "de"
    case french = "fr"
    case portugueseBR = "pt-BR"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .system: "System"
        case .english: "English"
        case .spanishMX: "Español (México)"
        case .german: "Deutsch"
        case .french: "Français"
        case .portugueseBR: "Português (Brasil)"
        }
    }

    public var shortBadge: String {
        switch self {
        case .system: "AUTO"
        case .english: "EN"
        case .spanishMX: "ES-MX"
        case .german: "DE"
        case .french: "FR"
        case .portugueseBR: "PT-BR"
        }
    }

    public var flag: String {
        switch self {
        case .system: "🌐"
        case .english: "🇺🇸"
        case .spanishMX: "🇲🇽"
        case .german: "🇩🇪"
        case .french: "🇫🇷"
        case .portugueseBR: "🇧🇷"
        }
    }

    public var locale: Locale {
        switch self {
        case .system:
            let preferred = Locale.preferredLanguages.first?.lowercased() ?? "en"
            if preferred.hasPrefix("es") { return Locale(identifier: "es-MX") }
            if preferred.hasPrefix("de") { return Locale(identifier: "de") }
            if preferred.hasPrefix("fr") { return Locale(identifier: "fr") }
            if preferred.hasPrefix("pt") { return Locale(identifier: "pt-BR") }
            return Locale(identifier: "en")
        case .english:
            return Locale(identifier: "en")
        case .spanishMX:
            return Locale(identifier: "es-MX")
        case .german:
            return Locale(identifier: "de")
        case .french:
            return Locale(identifier: "fr")
        case .portugueseBR:
            return Locale(identifier: "pt-BR")
        }
    }

    public var speechLanguageCode: String {
        switch self {
        case .system:
            let id = locale.identifier.lowercased()
            if id.hasPrefix("es") { return "es-MX" }
            if id.hasPrefix("de") { return "de-DE" }
            if id.hasPrefix("fr") { return "fr-FR" }
            if id.hasPrefix("pt") { return "pt-BR" }
            return "en-US"
        case .english:
            return "en-US"
        case .spanishMX:
            return "es-MX"
        case .german:
            return "de-DE"
        case .french:
            return "fr-FR"
        case .portugueseBR:
            return "pt-BR"
        }
    }
}

// MARK: - Swift 6 Sendable Runtime Localization Helper

public enum L10n {
    /// Looks up a localized string inside the app's main bundle for the active SwiftUI `locale`.
    static func t(_ key: String, locale: Locale = .current) -> String {
        String(localized: String.LocalizationValue(key), bundle: .main, locale: locale)
    }
}

// MARK: - Core Model Localization Extensions

extension MainTab {
    func localizedTitle(locale: Locale) -> String {
        L10n.t(title, locale: locale)
    }
}

extension HybridStation {
    func localizedName(locale: Locale) -> String {
        L10n.t(displayName, locale: locale)
    }
}

extension DummyMuscleZone {
    func localizedName(locale: Locale) -> String {
        L10n.t(displayName, locale: locale)
    }
}

extension AthleteExperienceLevel {
    func localizedDisplayName(locale: Locale) -> String {
        L10n.t(displayName, locale: locale)
    }

    func localizedSubtitle(locale: Locale) -> String {
        L10n.t(subtitle, locale: locale)
    }

    func localizedBadge(locale: Locale) -> String {
        L10n.t(badge, locale: locale)
    }
}

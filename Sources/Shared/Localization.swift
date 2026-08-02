import Foundation

// The interface follows the phone's language rather than shipping in
// Russian only. Two languages are enough for now, so a tiny helper beats
// a full .strings pipeline: strings stay next to the code that uses
// them, and there is no catalogue to keep in sync.

enum AppLanguage {
    case russian
    case english

    /// Russian for ru/uk/be/kk speakers (the audience that reads the
    /// Russian copy comfortably), English for everyone else.
    static var current: AppLanguage {
        let code = Locale.preferredLanguages.first?
            .split(separator: "-").first?
            .lowercased() ?? "en"
        return ["ru", "uk", "be", "kk"].contains(code) ? .russian : .english
    }
}

/// `t("Поиск", "Search")` - Russian argument first, because the screens
/// were designed against the Russian copy.
func t(_ russian: String, _ english: String) -> String {
    AppLanguage.current == .russian ? russian : english
}

/// Same helper for APIs that take a `LocalizedStringResource` (widget
/// and control metadata). The value is resolved at runtime rather than
/// through a string catalogue, which is enough for the gallery labels.
func tr(_ russian: String, _ english: String) -> LocalizedStringResource {
    LocalizedStringResource(stringLiteral: t(russian, english))
}

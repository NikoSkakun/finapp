import Foundation

/// Languages the UI is available in. Ukrainian is the default.
enum Lang: String, CaseIterable, Identifiable {
    case uk, en
    var id: String { rawValue }
    var label: String { self == .uk ? "Українська" : "English" }
    var locale: Locale { Locale(identifier: self == .uk ? "uk_UA" : "en_US") }
    /// Currency proposed for a newly created account.
    var defaultCurrency: String { self == .uk ? "UAH" : "USD" }
}

/// Tiny in-app localization layer.
///
/// The app ships as a single `swiftc`-compiled module with no resource bundle
/// pipeline, so `.lproj`/`Localizable.strings` aren't available — and we want the
/// language to be an explicit in-app setting (defaulting to Ukrainian) rather
/// than following the device. Both translations therefore live inline at the
/// usage site: `Loc.s("Витрати", "Expense")`.
///
/// `lang` is mirrored from `AppState.language`; because that is `@Published`,
/// changing it re-renders the views that observe it and every string flips.
enum Loc {
    static var lang: Lang = .uk

    /// Ukrainian first, English second.
    static func s(_ uk: String, _ en: String) -> String { lang == .uk ? uk : en }

    static var locale: Locale { lang.locale }
}

import SwiftUI
import UIKit

// MARK: - Money / date formatting (ports lib/utils/formatters.dart)

enum Fmt {
    private static var currencyCache: [String: NumberFormatter] = [:]

    private static func currencyFormatter(_ code: String, compact: Bool = false) -> NumberFormatter {
        // Keyed by language too: the chosen UI language drives grouping,
        // separators and symbol placement.
        let key = "\(code)#\(Loc.lang.rawValue)\(compact ? "c" : "")"
        if let f = currencyCache[key] { return f }
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.locale = Loc.locale
        f.currencyCode = code
        f.maximumFractionDigits = 2
        f.minimumFractionDigits = 0
        currencyCache[key] = f
        return f
    }

    /// `sign: true` prefixes + / − (matching the Dart formatter's behaviour).
    static func money(_ v: Double, currency: String = "USD", sign: Bool = false) -> String {
        let s = currencyFormatter(currency).string(from: NSNumber(value: abs(v))) ?? "\(abs(v))"
        guard sign, v != 0 else { return s }
        return v < 0 ? "−\(s)" : "+\(s)"
    }

    /// For balances / net worth: shows a leading − for negative amounts (an
    /// account can be in the red), but no + for positive ones.
    static func balance(_ v: Double, currency: String = "USD") -> String {
        let s = currencyFormatter(currency).string(from: NSNumber(value: abs(v))) ?? "\(abs(v))"
        return v < 0 ? "−\(s)" : s
    }

    /// Short form for tight spaces: $1.2K / $3.4M.
    static func compactMoney(_ v: Double, currency: String = "USD") -> String {
        let a = abs(v)
        let symbol = currencyFormatter(currency).currencySymbol ?? "$"
        let neg = v < 0 ? "-" : ""
        switch a {
        case 1_000_000...:
            return "\(neg)\(symbol)\(trim(a / 1_000_000))M"
        case 1_000...:
            return "\(neg)\(symbol)\(trim(a / 1_000))K"
        default:
            return money(v, currency: currency)
        }
    }

    private static func trim(_ v: Double) -> String {
        v == v.rounded() ? String(Int(v)) : String(format: "%.1f", v)
    }

    static func dateShort(_ d: Date) -> String {
        d.formatted(.dateTime.month(.abbreviated).day().locale(Loc.locale))
    }

    /// "Today" / "Yesterday" / weekday within the last week / full date.
    static func dayHeader(_ d: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(d) { return Loc.s("Сьогодні", "Today") }
        if cal.isDateInYesterday(d) { return Loc.s("Учора", "Yesterday") }
        let days = cal.dateComponents([.day], from: cal.startOfDay(for: d),
                                      to: cal.startOfDay(for: Date())).day ?? 0
        if days > 0 && days < 7 { return d.formatted(.dateTime.weekday(.wide).locale(Loc.locale)) }
        return d.formatted(.dateTime.year().month(.wide).day().locale(Loc.locale))
    }

    static func month(_ d: Date) -> String {
        d.formatted(.dateTime.year().month(.wide).locale(Loc.locale))
    }
}

// MARK: - Icons + palette (ports lib/utils/icons.dart)

/// Icon tokens are stored in the DB (not code points) so they survive icon
/// changes — here each maps to an SF Symbol.
func symbolFor(_ token: String) -> String {
    switch token {
    case "wallet": return "wallet.pass.fill"
    case "bank": return "building.columns.fill"
    case "card": return "creditcard.fill"
    case "piggy": return "banknote.fill"
    case "restaurant": return "fork.knife"
    case "cart": return "cart.fill"
    case "car": return "car.fill"
    case "receipt": return "doc.text.fill"
    case "bag": return "bag.fill"
    case "heart": return "heart.fill"
    case "sparkles": return "sparkles"
    case "home": return "house.fill"
    case "work": return "briefcase.fill"
    case "briefcase": return "case.fill"
    case "gift": return "gift.fill"
    case "investment": return "chart.line.uptrend.xyaxis"
    case "loan": return "doc.plaintext.fill"
    default: return "circle"
    }
}

let availableIconTokens: [String] = [
    "wallet", "bank", "card", "piggy", "restaurant", "cart", "car", "receipt",
    "bag", "heart", "sparkles", "home", "work", "briefcase", "gift",
    "investment", "loan",
]

/// The app's ARGB palette, carried over verbatim from the Flutter original.
let palette: [Int] = [
    0xFF0E8388, 0xFF34C28A, 0xFFEF5C5C, 0xFFF2A93B, 0xFF6C7BFF,
    0xFFC56AE0, 0xFFFF7FA8, 0xFF8B9A7B, 0xFF4A6FA5, 0xFFE07A5F,
]

/// The Material seed colour the Flutter theme was built from.
let kSeedColorARGB = 0xFF0E8388

// MARK: - ARGB colour helpers

extension Color {
    init(argb: Int) {
        self.init(.sRGB,
                  red: Double((argb >> 16) & 0xFF) / 255,
                  green: Double((argb >> 8) & 0xFF) / 255,
                  blue: Double(argb & 0xFF) / 255,
                  opacity: Double((argb >> 24) & 0xFF) / 255)
    }
}

extension UIColor {
    convenience init(argb: Int) {
        self.init(red: CGFloat((argb >> 16) & 0xFF) / 255,
                  green: CGFloat((argb >> 8) & 0xFF) / 255,
                  blue: CGFloat(argb & 0xFF) / 255,
                  alpha: CGFloat((argb >> 24) & 0xFF) / 255)
    }
}

// MARK: - Haptics

enum Haptics {
    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }
    static func selection() { UISelectionFeedbackGenerator().selectionChanged() }
}

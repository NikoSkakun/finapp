import Foundation
import PDFKit

/// Which bank a statement came from — drives only the display label; parsing is
/// tolerant enough to be format-driven.
enum Bank {
    case monobank, abank, unknown
    var label: String {
        switch self {
        case .monobank: return "monobank"
        case .abank: return "a-bank"
        case .unknown: return Loc.s("Виписка", "Statement")
        }
    }
}

/// One transaction as read from a statement, before it becomes an editable
/// import row. `amount` is signed and in the card (account) currency:
/// negative = money out, positive = money in.
struct ParsedTx: Identifiable {
    let id = UUID()
    var date: Date
    var amount: Double
    var details: String
    var mcc: Int?
    var currency: String
}

struct StatementParseResult {
    var bank: Bank
    var currency: String
    var period: String?
    var txs: [ParsedTx]
}

/// A ready-to-commit import: which account to post to, the categories to
/// create first, and the transactions (each already resolved to an existing or
/// to-be-created category). Built by the review screen, executed by `AppState`.
struct ImportPlan {
    var accountId: String
    var categoriesToCreate: [CategoryDef]
    var items: [PlannedTx]
}

struct PlannedTx {
    var type: TxType
    var amount: Double            // positive; sign lives in `type`
    var date: Date
    var payee: String?
    var note: String?
    /// Exactly one of these resolves the category (or neither → uncategorised).
    var existingCategoryId: String?
    var newCategoryKey: String?  // a CategoryDef.key present in `categoriesToCreate`
}

enum StatementImportError: LocalizedError {
    case unreadable
    case noTransactions
    var errorDescription: String? {
        switch self {
        case .unreadable:
            return Loc.s("Не вдалося прочитати файл. Підтримуються виписки monobank та a-bank у форматах CSV і PDF.",
                         "Couldn't read the file. Supported: monobank and a-bank statements in CSV or PDF.")
        case .noTransactions:
            return Loc.s("У файлі не знайдено операцій.", "No transactions were found in the file.")
        }
    }
}

/// Parses monobank / a-bank card statements (CSV or PDF) into `ParsedTx`.
///
/// PDF text extracted by PDFKit arrives as one cell per line with the table
/// structure lost, so rows are re-assembled by anchoring on the date-time that
/// starts each row and locating the currency cell (a known ISO code) to pin the
/// numeric columns around it — robust to page breaks and multi-line merchant
/// names.
enum StatementParser {

    static func parse(data: Data, filename: String) throws -> StatementParseResult {
        // A PDF opens as a PDFDocument; anything else is treated as text (CSV).
        if let doc = PDFDocument(data: data) {
            var text = ""
            for i in 0..<doc.pageCount {
                text += (doc.page(at: i)?.string ?? "") + "\n"
            }
            let r = parsePDFText(text)
            guard !r.txs.isEmpty else { throw StatementImportError.noTransactions }
            return r
        }
        guard let text = decodeText(data) else { throw StatementImportError.unreadable }
        let r = parseCSV(text)
        guard !r.txs.isEmpty else { throw StatementImportError.noTransactions }
        return r
    }

    private static func decodeText(_ data: Data) -> String? {
        String(data: data, encoding: .utf8)
            ?? String(data: data, encoding: .windowsCP1251)
            ?? String(data: data, encoding: .isoLatin1)
    }

    // MARK: - Shared helpers

    private static let knownCurrencies: Set<String> = [
        "UAH", "USD", "EUR", "PLN", "GBP", "CZK", "CHF", "JPY", "CAD", "AUD",
        "TRY", "HUF", "RON", "BGN", "SEK", "NOK", "DKK", "GEL", "MDL", "KZT",
        "AED", "CNY", "ILS", "INR", "SGD", "HKD",
    ]

    /// Parses a money string that may use either `.` or `,` as the decimal mark
    /// and spaces (incl. non-breaking) as thousands separators.
    static func number(_ s: String) -> Double? {
        var t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        t = t.replacingOccurrences(of: "\u{00A0}", with: "")
        t = t.replacingOccurrences(of: "\u{202F}", with: "")
        t = t.replacingOccurrences(of: " ", with: "")
        t = t.replacingOccurrences(of: "\u{2212}", with: "-")   // U+2212 minus
        t = t.replacingOccurrences(of: "грн", with: "")
        t = t.replacingOccurrences(of: "₴", with: "")
        if t.isEmpty || t == "—" || t == "-" || t == "–" { return nil }
        let hasDot = t.contains("."), hasComma = t.contains(",")
        if hasDot && hasComma {
            if let lc = t.lastIndex(of: ","), let ld = t.lastIndex(of: "."), lc > ld {
                t = t.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: ".")
            } else {
                t = t.replacingOccurrences(of: ",", with: "")
            }
        } else if hasComma {
            t = t.replacingOccurrences(of: ",", with: ".")
        }
        return Double(t)
    }

    private static let dateFormats = ["dd.MM.yyyy HH:mm:ss", "dd.MM.yyyy HH:mm", "dd.MM.yyyy"]
    private static let dateFormatters: [DateFormatter] = dateFormats.map {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = .current
        f.dateFormat = $0
        return f
    }

    static func parseDate(_ s: String) -> Date? {
        let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        for f in dateFormatters { if let d = f.date(from: t) { return d } }
        return nil
    }

    private static func mcc(from s: String) -> Int? {
        guard let v = Int(s.trimmingCharacters(in: .whitespaces)), (1000...9999).contains(v) else { return nil }
        return v
    }

    // MARK: - PDF

    private static func parsePDFText(_ text: String) -> StatementParseResult {
        let bank: Bank = {
            if text.contains("АКЦЕНТ-БАНК") || text.contains("a-bank") { return .abank }
            if text.contains("УНІВЕРСАЛ БАНК") || text.localizedCaseInsensitiveContains("monobank") { return .monobank }
            return .unknown
        }()
        let hasCardColumn = text.contains("Номер картки")
        let period = firstMatch(in: text, pattern: "Період:\\s*([0-9.]{10}\\s*-\\s*[0-9.]{10})")

        let lines = text
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && !isFurniture($0) }

        // Assemble rows: each starts at a date-time line; the lines up to the
        // next date-time are that row's cells.
        var txs: [ParsedTx] = []
        var started = false
        var current: [String] = []
        var currentDate: String = ""

        func flush() {
            defer { current = [] }
            guard started,
                  let tx = mapPDFRow(dateLine: currentDate, fields: current, hasCard: hasCardColumn)
            else { return }
            txs.append(tx)
        }

        for line in lines {
            if isRowDate(line) {
                if started { flush() }
                started = true
                currentDate = line
            } else if started {
                current.append(line)
            }
        }
        if started { flush() }

        let currency = txs.first?.currency ?? "UAH"
        return StatementParseResult(bank: bank, currency: currency, period: period, txs: txs)
    }

    /// A line that is exactly a `dd.MM.yyyy HH:mm[:ss]` timestamp — the anchor
    /// that starts a transaction row.
    private static func isRowDate(_ l: String) -> Bool {
        l.range(of: "^\\d{2}\\.\\d{2}\\.\\d{4}\\s+\\d{1,2}:\\d{2}(:\\d{2})?$",
                options: .regularExpression) != nil
    }

    /// Maps a row's cells to a transaction by walking FORWARD from the reliable
    /// leading cells — card?, details…, MCC, amount-in-card-currency — and
    /// ignoring everything after. PDFKit sometimes collapses a page's last rows'
    /// trailing columns (currency/rate/fees/balance) onto shared lines, so those
    /// columns can't be trusted; the leading cells always survive.
    /// Layout: [card?] details… [mcc] amountCard amountOp currency rate fee cashback balance
    private static func mapPDFRow(dateLine: String, fields: [String], hasCard: Bool) -> ParsedTx? {
        guard let date = parseDate(dateLine) else { return nil }
        var idx = hasCard ? 1 : 0
        var detailParts: [String] = []
        var code: Int?

        // Collect details until the MCC cell (4 digits), an empty-MCC dash, or
        // the first money-like cell (the amount) is reached.
        while idx < fields.count {
            let f = fields[idx]
            if f == "—" || f == "-" || f == "–" { idx += 1; break }   // empty MCC cell
            if f.range(of: "^\\d{4}$", options: .regularExpression) != nil { code = Int(f); idx += 1; break }
            if isMoneyCell(f) { break }                                // no MCC column
            detailParts.append(f); idx += 1
        }
        // The amount in card currency is the next money-like cell.
        while idx < fields.count && !isMoneyCell(fields[idx]) { idx += 1 }
        guard idx < fields.count, let amount = number(fields[idx]) else { return nil }

        let currency = fields.compactMap { f in
            knownCurrencies.first { f == $0 || f.hasPrefix($0 + " ") }
        }.first ?? "UAH"

        return ParsedTx(date: date, amount: amount,
                        details: detailParts.joined(separator: " ").trimmingCharacters(in: .whitespaces),
                        mcc: code, currency: currency)
    }

    /// A signed decimal money cell (must carry a fractional part, which is how
    /// statement amounts are always printed) — distinguishes an amount from an
    /// MCC (bare 4 digits) or a masked card number.
    private static func isMoneyCell(_ f: String) -> Bool {
        f.range(of: "^[−-]?\\d[\\d \\u{00A0}\\u{202F}]*[.,]\\d{1,2}$", options: .regularExpression) != nil
    }

    /// Page headers / footers repeated on every page — dropped before row
    /// assembly so they never bleed into a row's cells.
    private static func isFurniture(_ l: String) -> Bool {
        // Exact single-word column labels.
        if l == "Валюта" || l == "Курс" || l == "MCC" || l == "МСС" { return true }
        // Distinctive header-cell fragments.
        let headerFragments = [
            "час операції", "Номер картки", "Деталі операції", "валюті карт",
            "валюті операції", "Залишок після операц", "Сума комісій",
            "Сума кешбеку", "Сума в", "Сума у",
        ]
        for f in headerFragments where l.contains(f) { return true }
        // Page furniture.
        let furniture = [
            "УНІВЕРСАЛ БАНК", "АКЦЕНТ-БАНК", "a-bank.com", "Ліцензія", "Телефон",
            "вул. Батумська", "Міжнародні дзвінки", "Рух коштів по картці",
            "Виписка по картці",
        ]
        for f in furniture where l.contains(f) { return true }
        if l.range(of: "^Сторінка\\s+\\d+\\s+з\\s+\\d+$", options: .regularExpression) != nil { return true }
        if l.hasPrefix("від ") && l.range(of: "\\d{2}\\.\\d{2}\\.\\d{4}", options: .regularExpression) != nil { return true }
        if l.range(of: "^No\\s+[A-Z0-9-]{4,}$", options: .regularExpression) != nil { return true }
        return false
    }

    // MARK: - CSV

    private static func parseCSV(_ text: String) -> StatementParseResult {
        let rows = csvRows(text)
        guard let header = rows.first, rows.count > 1 else {
            return StatementParseResult(bank: .unknown, currency: "UAH", period: nil, txs: [])
        }
        let lower = header.map { $0.lowercased() }
        func find(_ pred: (String) -> Bool) -> Int? { lower.firstIndex(where: pred) }

        let dateIdx = find { $0.contains("дата") } ?? 0
        let amountIdx = find { $0.contains("валют") && ($0.contains("картки") || $0.contains("карти")) }
            ?? find { $0.contains("сума") } ?? 3
        let detailsIdx = find { $0.contains("деталі") || $0.contains("опис") || $0.contains("призначенн") || $0.contains("контрагент") }
        let mccIdx = find { $0 == "mcc" || $0 == "мсс" || $0.contains("mcc") || $0.contains("мсс") }
        let currencyIdx = find { $0 == "валюта" }

        let bank: Bank = header.contains(where: { $0.lowercased().contains("картки") }) ? .monobank
            : header.contains(where: { $0.lowercased().contains("карти") }) ? .abank : .unknown

        var txs: [ParsedTx] = []
        for row in rows.dropFirst() {
            guard row.count > amountIdx, row.count > dateIdx else { continue }
            guard let date = parseDate(row[dateIdx]), let amount = number(row[amountIdx]) else { continue }
            let details = detailsIdx.flatMap { row.indices.contains($0) ? row[$0] : nil } ?? ""
            let code = mccIdx.flatMap { row.indices.contains($0) ? mcc(from: row[$0]) : nil }
            let currency = currencyIdx.flatMap { row.indices.contains($0) ? row[$0] : nil }?
                .trimmingCharacters(in: .whitespaces)
            txs.append(ParsedTx(date: date, amount: amount,
                                details: details.trimmingCharacters(in: .whitespaces),
                                mcc: code,
                                currency: (currency?.isEmpty == false ? currency! : "UAH")))
        }
        return StatementParseResult(bank: bank, currency: txs.first?.currency ?? "UAH", period: nil, txs: txs)
    }

    /// Minimal RFC-4180-ish CSV: quoted fields, "" escapes, quoted newlines.
    private static func csvRows(_ text: String) -> [[String]] {
        var rows: [[String]] = []
        var field = ""
        var row: [String] = []
        var inQuotes = false
        let chars = Array(text)
        var i = 0
        func endField() { row.append(field); field = "" }
        func endRow() { endField(); rows.append(row); row = [] }
        while i < chars.count {
            let ch = chars[i]
            if inQuotes {
                if ch == "\"" {
                    if i + 1 < chars.count && chars[i + 1] == "\"" { field.append("\""); i += 1 }
                    else { inQuotes = false }
                } else { field.append(ch) }
            } else {
                switch ch {
                case "\"": inQuotes = true
                case ",": endField()
                case "\r": break
                case "\n": endRow()
                default: field.append(ch)
                }
            }
            i += 1
        }
        if !field.isEmpty || !row.isEmpty { endRow() }
        return rows.filter { !($0.count == 1 && $0[0].trimmingCharacters(in: .whitespaces).isEmpty) }
    }

    private static func firstMatch(in text: String, pattern: String) -> String? {
        guard let re = try? NSRegularExpression(pattern: pattern) else { return nil }
        let range = NSRange(text.startIndex..., in: text)
        guard let m = re.firstMatch(in: text, range: range), m.numberOfRanges > 1,
              let r = Range(m.range(at: 1), in: text) else { return nil }
        return String(text[r]).trimmingCharacters(in: .whitespaces)
    }
}

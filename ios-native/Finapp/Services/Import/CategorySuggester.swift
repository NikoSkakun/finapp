import Foundation

/// A proposed category for an imported transaction. Carries both language
/// variants so it can be matched against categories the user already has
/// (regardless of the language they were created in) and created in the
/// currently selected language.
struct CategoryDef: Equatable, Hashable {
    let key: String          // canonical id (== nameUk); used for de-duplication
    let nameUk: String
    let nameEn: String
    let icon: String
    let color: Int
    let kind: CategoryKind

    /// Name to store when creating the category — follows the UI language.
    var displayName: String { Loc.s(nameUk, nameEn) }

    /// True if `c` is, for our purposes, the same category as this def.
    func matches(_ c: Category) -> Bool {
        guard c.kind == kind else { return false }
        let n = c.name.lowercased()
        return n == nameUk.lowercased() || n == nameEn.lowercased()
    }
}

/// Maps a bank statement line (its MCC and merchant text) to a category,
/// so imports arrive pre-categorised and missing categories can be offered
/// for creation. Ported knowledge: standard ISO merchant-category codes.
enum CategorySuggester {

    // MARK: Catalog

    private static func def(_ key: String, _ uk: String, _ en: String,
                            _ icon: String, _ color: Int, _ kind: CategoryKind = .expense) -> CategoryDef {
        CategoryDef(key: key, nameUk: uk, nameEn: en, icon: icon, color: color, kind: kind)
    }

    // Expense categories
    private static let groceries    = def("Продукти", "Продукти", "Groceries", "cart", 0xFF34C28A)
    private static let cafe         = def("Кафе та ресторани", "Кафе та ресторани", "Restaurants", "restaurant", 0xFFF2A93B)
    private static let fastfood     = def("Фастфуд", "Фастфуд", "Fast food", "restaurant", 0xFFEF5C5C)
    private static let pharmacy     = def("Аптека", "Аптека", "Pharmacy", "heart", 0xFF6C7BFF)
    private static let medical      = def("Медицина", "Медицина", "Health", "heart", 0xFFEF5C5C)
    private static let transport    = def("Транспорт", "Транспорт", "Transport", "car", 0xFF4A6FA5)
    private static let fuel         = def("Паливо", "Паливо", "Fuel", "car", 0xFF8B9A7B)
    private static let clothing     = def("Одяг", "Одяг", "Clothing", "bag", 0xFFC56AE0)
    private static let electronics  = def("Електроніка", "Електроніка", "Electronics", "receipt", 0xFF4A6FA5)
    private static let home         = def("Дім і ремонт", "Дім і ремонт", "Home & repairs", "home", 0xFF8B9A7B)
    private static let beauty       = def("Краса", "Краса", "Beauty", "sparkles", 0xFFFF7FA8)
    private static let entertain    = def("Розваги", "Розваги", "Entertainment", "sparkles", 0xFFC56AE0)
    private static let travel       = def("Подорожі", "Подорожі", "Travel", "car", 0xFF0E8388)
    private static let comms        = def("Звʼязок", "Звʼязок", "Communications", "receipt", 0xFF6C7BFF)
    private static let delivery     = def("Пошта і доставка", "Пошта і доставка", "Post & delivery", "bag", 0xFFF2A93B)
    private static let pets         = def("Тварини", "Тварини", "Pets", "heart", 0xFF34C28A)
    private static let cash         = def("Готівка", "Готівка", "Cash", "wallet", 0xFF8B9A7B)
    private static let education    = def("Освіта", "Освіта", "Education", "briefcase", 0xFF4A6FA5)
    private static let subscriptions = def("Підписки та сервіси", "Підписки та сервіси", "Subscriptions", "receipt", 0xFFC56AE0)
    private static let utilities    = def("Комунальні послуги", "Комунальні послуги", "Utilities", "home", 0xFF0E8388)
    private static let transfersOut = def("Перекази", "Перекази", "Transfers", "card", 0xFF6C7BFF)
    private static let other        = def("Інше", "Інше", "Other", "receipt", 0xFF8B9A7B)

    // Income categories
    private static let cashback     = def("Кешбек", "Кешбек", "Cashback", "gift", 0xFF34C28A, .income)
    private static let topUp        = def("Поповнення", "Поповнення", "Top-up", "card", 0xFF34C28A, .income)
    private static let otherIncome  = def("Інші надходження", "Інші надходження", "Other income", "work", 0xFF34C28A, .income)

    /// Every category this suggester can produce (used to prime the picker).
    static let allDefs: [CategoryDef] = [
        groceries, cafe, fastfood, pharmacy, medical, transport, fuel, clothing,
        electronics, home, beauty, entertain, travel, comms, delivery, pets,
        cash, education, subscriptions, utilities, transfersOut, other,
        cashback, topUp, otherIncome,
    ]

    // MARK: MCC → category

    /// Merchant-category-code → expense category. Covers the codes common on
    /// Ukrainian card statements; anything unmapped falls back to "Other".
    private static let mccMap: [Int: CategoryDef] = {
        var m: [Int: CategoryDef] = [:]
        func put(_ codes: [Int], _ d: CategoryDef) { for c in codes { m[c] = d } }
        put([5297, 5298, 5300, 5310, 5311, 5331, 5411, 5412, 5422, 5441, 5451, 5462, 5499], groceries)
        put([5811, 5812, 5813], cafe)
        put([5814], fastfood)
        put([5912], pharmacy)
        put([4119, 8011, 8021, 8031, 8041, 8042, 8043, 8049, 8050, 8062, 8071, 8099, 5047, 5975, 5976], medical)
        put([4111, 4112, 4121, 4131, 4457, 4468, 4784, 4789, 7523], transport)
        put([5172, 5541, 5542, 5983], fuel)
        put([5094, 5137, 5139, 5611, 5621, 5631, 5641, 5651, 5655, 5661, 5681, 5691, 5697, 5698, 5699, 5931, 5948, 5949], clothing)
        put([5045, 5065, 5722, 5732, 5733, 5734, 5735], electronics)
        put([1711, 1731, 1750, 1761, 5021, 5039, 5074, 5198, 5200, 5211, 5231, 5251, 5261, 5271, 5712, 5713, 5714, 5718, 5719, 5950, 5996], home)
        put([5977, 7230, 7297, 7298], beauty)
        put([5815, 5816, 7829, 7832, 7841, 7911, 7922, 7929, 7932, 7933, 7941, 7991, 7992, 7993, 7994, 7996, 7997, 7998, 7999], entertain)
        put(Array(3000...3350), travel)   // airlines
        put([4411, 4511, 4582, 4722, 7011, 7012, 7032, 7033, 7512, 7513, 7519], travel)
        put([4813, 4814, 4815, 4816, 4821, 4899], comms)
        put([4215, 5968, 7333], delivery)
        put([5995], pets)
        put([6010, 6011], cash)
        put([8211, 8220, 8241, 8244, 8249, 8299, 5942, 5943, 5192], education)
        put([5817, 5818, 5734 /* software */], subscriptions)
        put([4900], utilities)
        return m
    }()

    /// Money-transfer / wire MCCs — routed to Transfers (out) or Top-up (in)
    /// depending on the sign of the amount.
    private static let transferMCCs: Set<Int> = [
        4829, 6050, 6051, 6529, 6530, 6532, 6533, 6534, 6535, 6536, 6537, 6538, 6540, 6211,
    ]

    // MARK: Suggestion

    /// Best category for a parsed line. `isIncome` reflects the amount's sign.
    static func suggest(mcc: Int?, details: String, isIncome: Bool) -> CategoryDef {
        let text = details.lowercased()
        let looksCashback = text.contains("кешбек") || text.contains("кешбеку")
            || text.contains("cashback") || text.contains("cash back")

        if isIncome {
            if looksCashback { return cashback }
            if let mcc, transferMCCs.contains(mcc) { return topUp }
            return topUp   // any inbound money defaults to a top-up
        }

        // Expense
        if looksCashback { return other }                    // an outbound "cashback" line is unusual
        if let mcc, transferMCCs.contains(mcc) { return transfersOut }
        if let mcc, let d = mccMap[mcc] { return d }
        return other
    }
}

import Foundation

/// Earlier builds seeded sample accounts and categories on first launch. That
/// seeding is gone, but rows it already wrote are still sitting in installed
/// databases — so remove them once, on upgrade.
///
/// Only rows that still **exactly match** what the seeder produced and are
/// **unused** (no transaction or budget references them) are deleted, so
/// anything the user renamed, edited or actually spent against is preserved.
enum SeedCleanup {
    /// (name, type, openingBalance, color, icon)
    private static let accounts: [(String, String, Double, Int, String)] = [
        ("Wallet", "cash", 120, 0xFF34C28A, "wallet"),
        ("Checking", "bank", 2400, 0xFF0E8388, "bank"),
        ("Credit Card", "card", 0, 0xFFEF5C5C, "card"),
        ("Savings", "savings", 5600, 0xFFF2A93B, "piggy"),
    ]

    /// (name, kind, color, icon)
    private static let categories: [(String, String, Int, String)] = [
        ("Food", "expense", 0xFFEF5C5C, "restaurant"),
        ("Groceries", "expense", 0xFF34C28A, "cart"),
        ("Transport", "expense", 0xFF6C7BFF, "car"),
        ("Bills", "expense", 0xFFF2A93B, "receipt"),
        ("Shopping", "expense", 0xFFC56AE0, "bag"),
        ("Health", "expense", 0xFFFF7FA8, "heart"),
        ("Fun", "expense", 0xFF0E8388, "sparkles"),
        ("Home", "expense", 0xFF8B9A7B, "home"),
        ("Salary", "income", 0xFF34C28A, "work"),
        ("Side", "income", 0xFF0E8388, "briefcase"),
        ("Gift", "income", 0xFFF2A93B, "gift"),
    ]

    private static let flag = "didPurgeSeedData"

    static func runOnce(_ db: Database) {
        let d = UserDefaults.standard
        guard !d.bool(forKey: flag) else { return }

        // An account is "untouched" when nothing points at it from either side
        // of a transfer and it has no transactions of its own.
        let accountUnused = """
            id NOT IN (SELECT account_id FROM transactions_t)
            AND id NOT IN (SELECT to_account_id FROM transactions_t WHERE to_account_id IS NOT NULL)
            """
        for (name, type, opening, color, icon) in accounts {
            try? db.run("""
                DELETE FROM accounts
                WHERE name = ? AND type = ? AND opening_balance = ? AND color = ? AND icon = ?
                  AND \(accountUnused);
                """, [name, type, opening, color, icon])
        }

        let categoryUnused = """
            id NOT IN (SELECT category_id FROM transactions_t WHERE category_id IS NOT NULL)
            AND id NOT IN (SELECT category_id FROM budgets)
            """
        for (name, kind, color, icon) in categories {
            try? db.run("""
                DELETE FROM categories
                WHERE name = ? AND kind = ? AND color = ? AND icon = ?
                  AND \(categoryUnused);
                """, [name, kind, color, icon])
        }

        d.set(true, forKey: flag)
    }
}

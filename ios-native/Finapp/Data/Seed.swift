import Foundation

/// Seed sensible defaults on first launch so the app opens with something
/// useful rather than a blank slate (ports lib/data/seed.dart verbatim).
enum Seed {
    static func ifEmpty(accounts accountRepo: AccountRepository,
                        categories categoryRepo: CategoryRepository) throws {
        guard try accountRepo.all(includeArchived: true).isEmpty else { return }

        let accounts: [Account] = [
            Account(name: "Wallet", type: .cash, currency: "USD", openingBalance: 120,
                    color: 0xFF34C28A, icon: "wallet", sortOrder: 0),
            Account(name: "Checking", type: .bank, currency: "USD", openingBalance: 2400,
                    color: 0xFF0E8388, icon: "bank", sortOrder: 1),
            Account(name: "Credit Card", type: .card, currency: "USD", openingBalance: 0,
                    color: 0xFFEF5C5C, icon: "card", sortOrder: 2),
            Account(name: "Savings", type: .savings, currency: "USD", openingBalance: 5600,
                    color: 0xFFF2A93B, icon: "piggy", sortOrder: 3),
        ]
        for a in accounts { try accountRepo.upsert(a) }

        let expense: [(String, String, Int)] = [
            ("Food", "restaurant", 0xFFEF5C5C),
            ("Groceries", "cart", 0xFF34C28A),
            ("Transport", "car", 0xFF6C7BFF),
            ("Bills", "receipt", 0xFFF2A93B),
            ("Shopping", "bag", 0xFFC56AE0),
            ("Health", "heart", 0xFFFF7FA8),
            ("Fun", "sparkles", 0xFF0E8388),
            ("Home", "home", 0xFF8B9A7B),
        ]
        let income: [(String, String, Int)] = [
            ("Salary", "work", 0xFF34C28A),
            ("Side", "briefcase", 0xFF0E8388),
            ("Gift", "gift", 0xFFF2A93B),
        ]

        for (i, c) in expense.enumerated() {
            try categoryRepo.upsert(Category(name: c.0, kind: .expense, color: c.2, icon: c.1, sortOrder: i))
        }
        for (i, c) in income.enumerated() {
            try categoryRepo.upsert(Category(name: c.0, kind: .income, color: c.2, icon: c.1, sortOrder: i))
        }
    }
}

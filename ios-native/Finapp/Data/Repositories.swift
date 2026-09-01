import Foundation

struct AccountRepository {
    let db: Database
    private static let cols = "id, name, type, currency, opening_balance, color, icon, archived, sort_order, credit_daily, credit_start_date, credit_principal"

    private func map(_ r: Row) -> Account {
        Account(id: r.string(0), name: r.string(1),
                type: AccountType(rawValue: r.string(2)) ?? .cash,
                currency: r.string(3), openingBalance: r.double(4),
                color: r.int(5), icon: r.string(6),
                archived: r.bool(7), sortOrder: r.int(8),
                creditPrincipal: r.double(11),
                creditDailyAmount: r.double(9), creditStartDate: r.optDate(10))
    }

    func all(includeArchived: Bool = false) throws -> [Account] {
        let sql = "SELECT \(Self.cols) FROM accounts"
            + (includeArchived ? "" : " WHERE archived = 0")
            + " ORDER BY sort_order ASC, name ASC;"
        return try db.query(sql, [], map)
    }

    func upsert(_ a: Account) throws {
        try db.run("""
            INSERT OR REPLACE INTO accounts(id, name, type, currency, opening_balance, color, icon, archived, sort_order, credit_daily, credit_start_date, credit_principal)
            VALUES(?,?,?,?,?,?,?,?,?,?,?,?);
            """, [a.id, a.name, a.type.rawValue, a.currency, a.openingBalance,
                  a.color, a.icon, a.archived, a.sortOrder, a.creditDailyAmount, a.creditStartDate, a.creditPrincipal])
    }

    func delete(_ id: String) throws { try db.run("DELETE FROM accounts WHERE id = ?;", [id]) }

    /// balance = opening + income − expense − transfers out + transfers in.
    /// (Ported verbatim from the Dart repository's raw query.)
    func balances() throws -> [String: Double] {
        let rows = try db.query("""
            SELECT a.id AS id,
              a.opening_balance
                + COALESCE((SELECT SUM(amount) FROM transactions_t
                    WHERE account_id = a.id AND type = 'income'), 0)
                - COALESCE((SELECT SUM(amount) FROM transactions_t
                    WHERE account_id = a.id AND type = 'expense'), 0)
                - COALESCE((SELECT SUM(amount) FROM transactions_t
                    WHERE account_id = a.id AND type = 'transfer'), 0)
                + COALESCE((SELECT SUM(amount) FROM transactions_t
                    WHERE to_account_id = a.id AND type = 'transfer'), 0)
                AS balance
            FROM accounts a;
            """, []) { ($0.string(0), $0.double(1)) }
        return Dictionary(uniqueKeysWithValues: rows)
    }
}

struct CategoryRepository {
    let db: Database
    private static let cols = "id, name, kind, color, icon, parent_id, archived, sort_order"

    private func map(_ r: Row) -> Category {
        Category(id: r.string(0), name: r.string(1),
                 kind: CategoryKind(rawValue: r.string(2)) ?? .expense,
                 color: r.int(3), icon: r.string(4), parentId: r.optString(5),
                 archived: r.bool(6), sortOrder: r.int(7))
    }

    func all(includeArchived: Bool = false) throws -> [Category] {
        let sql = "SELECT \(Self.cols) FROM categories"
            + (includeArchived ? "" : " WHERE archived = 0")
            + " ORDER BY sort_order ASC, name ASC;"
        return try db.query(sql, [], map)
    }

    func upsert(_ c: Category) throws {
        try db.run("""
            INSERT OR REPLACE INTO categories(id, name, kind, color, icon, parent_id, archived, sort_order)
            VALUES(?,?,?,?,?,?,?,?);
            """, [c.id, c.name, c.kind.rawValue, c.color, c.icon, c.parentId, c.archived, c.sortOrder])
    }

    func delete(_ id: String) throws { try db.run("DELETE FROM categories WHERE id = ?;", [id]) }
}

struct TransactionRepository {
    let db: Database
    private static let cols = "id, type, amount, account_id, category_id, to_account_id, date, note, payee, created_at"

    private func map(_ r: Row) -> Tx {
        Tx(id: r.string(0), type: TxType(rawValue: r.string(1)) ?? .expense,
           amount: r.double(2), accountId: r.string(3),
           categoryId: r.optString(4), toAccountId: r.optString(5),
           date: r.date(6), note: r.optString(7), payee: r.optString(8),
           createdAt: r.optDate(9))
    }

    func all(limit: Int? = nil) throws -> [Tx] {
        var sql = "SELECT \(Self.cols) FROM transactions_t ORDER BY date DESC, created_at DESC"
        if let limit { sql += " LIMIT \(limit)" }
        return try db.query(sql + ";", [], map)
    }

    /// Half-open range [from, to).
    func inRange(from: Date, to: Date) throws -> [Tx] {
        try db.query("""
            SELECT \(Self.cols) FROM transactions_t
            WHERE date >= ? AND date < ? ORDER BY date DESC, created_at DESC;
            """, [from, to], map)
    }

    func upsert(_ t: Tx) throws {
        try db.run("""
            INSERT OR REPLACE INTO transactions_t(id, type, amount, account_id, category_id, to_account_id, date, note, payee, created_at)
            VALUES(?,?,?,?,?,?,?,?,?,?);
            """, [t.id, t.type.rawValue, t.amount, t.accountId, t.categoryId,
                  t.toAccountId, t.date, t.note, t.payee, t.createdAt ?? Date()])
    }

    func delete(_ id: String) throws { try db.run("DELETE FROM transactions_t WHERE id = ?;", [id]) }
}

struct BudgetRepository {
    let db: Database

    func all() throws -> [Budget] {
        try db.query("SELECT id, category_id, amount, period, start_date FROM budgets;", []) {
            Budget(id: $0.string(0), categoryId: $0.string(1), amount: $0.double(2),
                   period: BudgetPeriod(rawValue: $0.string(3)) ?? .monthly,
                   startDate: $0.date(4))
        }
    }

    func upsert(_ b: Budget) throws {
        try db.run("""
            INSERT OR REPLACE INTO budgets(id, category_id, amount, period, start_date)
            VALUES(?,?,?,?,?);
            """, [b.id, b.categoryId, b.amount, b.period.rawValue, b.startDate])
    }

    func delete(_ id: String) throws { try db.run("DELETE FROM budgets WHERE id = ?;", [id]) }
}

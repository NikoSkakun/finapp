import Foundation
import SwiftUI

/// Single source of truth (the Riverpod analog): owns the DB, exposes the
/// loaded entities, and funnels every mutation so views refresh.
@MainActor
final class AppState: ObservableObject {
    @Published private(set) var accounts: [Account] = []
    @Published private(set) var categories: [Category] = []
    @Published private(set) var transactions: [Tx] = []
    @Published private(set) var budgets: [Budget] = []
    @Published private(set) var balances: [String: Double] = [:]
    /// Month in focus for the dashboard / stats / budgets screens.
    @Published var selectedMonth: Date = Date().startOfMonth
    /// UI language. Ukrainian by default; mirrored into `Loc` so every string
    /// and formatter follows, and persisted across launches.
    @Published var language: Lang = .uk {
        didSet {
            Loc.lang = language
            UserDefaults.standard.set(language.rawValue, forKey: Self.kLanguage)
        }
    }
    /// False until the instructions have been shown once.
    @Published var hasSeenInstructions: Bool = false {
        didSet { UserDefaults.standard.set(hasSeenInstructions, forKey: Self.kSeenInstructions) }
    }

    private static let kLanguage = "language"
    private static let kSeenInstructions = "hasSeenInstructions"

    private let db: Database
    private let accountRepo: AccountRepository
    private let categoryRepo: CategoryRepository
    private let txRepo: TransactionRepository
    private let budgetRepo: BudgetRepository

    init() {
        do { db = try Database(url: AppPaths.databaseURL) }
        catch { fatalError("Cannot open database: \(error)") }
        accountRepo = AccountRepository(db: db)
        categoryRepo = CategoryRepository(db: db)
        txRepo = TransactionRepository(db: db)
        budgetRepo = BudgetRepository(db: db)

        // The app deliberately starts with NO sample data — the instructions walk
        // the user through creating their own. Installs seeded by an earlier
        // build get those untouched rows removed once, here.
        SeedCleanup.runOnce(db)

        let d = UserDefaults.standard
        language = (d.string(forKey: Self.kLanguage).flatMap(Lang.init(rawValue:))) ?? .uk
        Loc.lang = language
        hasSeenInstructions = d.bool(forKey: Self.kSeenInstructions)

        reloadAll()
    }

    // MARK: Loading

    func reloadAll() {
        accounts = (try? accountRepo.all()) ?? []
        categories = (try? categoryRepo.all()) ?? []
        transactions = (try? txRepo.all()) ?? []
        budgets = (try? budgetRepo.all()) ?? []
        balances = (try? accountRepo.balances()) ?? [:]
    }

    // MARK: Lookups

    var expenseCategories: [Category] { categories.filter { $0.kind == .expense } }
    var incomeCategories: [Category] { categories.filter { $0.kind == .income } }

    func account(_ id: String?) -> Account? { id.flatMap { i in accounts.first { $0.id == i } } }
    func category(_ id: String?) -> Category? { id.flatMap { i in categories.first { $0.id == i } } }

    /// Balance = the SQL balance (opening + transactions) minus any credit that
    /// has accrued to date. Computed live so the debt grows each day.
    func balance(_ id: String) -> Double {
        (balances[id] ?? 0) - (account(id)?.accruedDebt() ?? 0)
    }

    var netWorth: Double { accounts.reduce(0) { $0 + balance($1.id) } }
    /// Currency of the first account — the app is single-currency in practice.
    var primaryCurrency: String { accounts.first?.currency ?? "USD" }

    // MARK: Month-scoped views

    func transactions(in month: Date) -> [Tx] {
        let start = month.startOfMonth, end = month.nextMonth
        return transactions.filter { $0.date >= start && $0.date < end }
    }

    func total(_ type: TxType, in month: Date) -> Double {
        transactions(in: month).filter { $0.type == type }.reduce(0) { $0 + $1.amount }
    }

    /// Expense totals per category id for a month, biggest first.
    func spendByCategory(in month: Date) -> [(category: Category, total: Double)] {
        var sums: [String: Double] = [:]
        for t in transactions(in: month) where t.type == .expense {
            guard let cid = t.categoryId else { continue }
            sums[cid, default: 0] += t.amount
        }
        return sums.compactMap { id, total in
            category(id).map { (category: $0, total: total) }
        }.sorted { $0.total > $1.total }
    }

    /// Amount spent against a budget's category within the selected month.
    func spent(for budget: Budget, in month: Date) -> Double {
        transactions(in: month)
            .filter { $0.type == .expense && $0.categoryId == budget.categoryId }
            .reduce(0) { $0 + $1.amount }
    }

    // MARK: Mutations

    func addTransaction(_ t: Tx) {
        try? txRepo.upsert(t); reloadAll()
    }
    func deleteTransaction(_ id: String) {
        try? txRepo.delete(id); reloadAll()
    }
    func saveAccount(_ a: Account) {
        try? accountRepo.upsert(a); reloadAll()
    }
    func deleteAccount(_ id: String) {
        try? accountRepo.delete(id); reloadAll()
    }
    func saveCategory(_ c: Category) {
        try? categoryRepo.upsert(c); reloadAll()
    }
    func deleteCategory(_ id: String) {
        try? categoryRepo.delete(id); reloadAll()
    }
    func saveBudget(_ b: Budget) {
        try? budgetRepo.upsert(b); reloadAll()
    }
    func deleteBudget(_ id: String) {
        try? budgetRepo.delete(id); reloadAll()
    }

    /// Record a spend/income from the drag screen.
    func record(account: Account, category: Category, amount: Double, note: String?) {
        addTransaction(Tx(type: category.kind == .expense ? .expense : .income,
                          amount: amount, accountId: account.id,
                          categoryId: category.id, date: Date(),
                          note: note?.isEmpty == true ? nil : note))
    }

    /// Record a transfer between two accounts from the drag screen.
    func recordTransfer(from: Account, to: Account, amount: Double, note: String?) {
        guard from.id != to.id else { return }
        addTransaction(Tx(type: .transfer, amount: amount, accountId: from.id,
                          toAccountId: to.id, date: Date(),
                          note: note?.isEmpty == true ? nil : note))
    }

    // MARK: Statement import

    /// True if an existing transaction plausibly already records this statement
    /// line — same account, type and amount on the same calendar day. Used to
    /// pre-exclude rows the user has already imported or entered. Errs toward
    /// flagging (a false match is only unchecked-by-default, never dropped).
    func hasMatchingTransaction(accountId: String, type: TxType, amount: Double,
                                date: Date, payee: String?) -> Bool {
        let cal = Calendar.current
        return transactions.contains { t in
            t.accountId == accountId && t.type == type
                && abs(t.amount - amount) < 0.005
                && cal.isDate(t.date, inSameDayAs: date)
        }
    }

    /// Creates the plan's new categories (reusing any that already match by
    /// name), then inserts every planned transaction. Returns the number added.
    @discardableResult
    func runImport(_ plan: ImportPlan) -> Int {
        var idForKey: [String: String] = [:]
        for def in plan.categoriesToCreate {
            if let existing = categories.first(where: { def.matches($0) }) {
                idForKey[def.key] = existing.id
            } else {
                let c = Category(name: def.displayName, kind: def.kind, color: def.color, icon: def.icon,
                                 sortOrder: (def.kind == .expense ? expenseCategories : incomeCategories).count)
                try? categoryRepo.upsert(c)
                idForKey[def.key] = c.id
            }
        }
        var added = 0
        for item in plan.items {
            let categoryId = item.existingCategoryId ?? item.newCategoryKey.flatMap { idForKey[$0] }
            let tx = Tx(type: item.type, amount: item.amount, accountId: plan.accountId,
                        categoryId: categoryId, date: item.date,
                        note: item.note, payee: item.payee)
            try? txRepo.upsert(tx)
            added += 1
        }
        reloadAll()
        return added
    }

    /// Wipe every row (accounts cascade to their transactions).
    func deleteAllData() {
        try? db.exec("DELETE FROM transactions_t; DELETE FROM budgets; DELETE FROM categories; DELETE FROM accounts;")
        reloadAll()
    }

    func deleteAllTransactions() {
        try? db.exec("DELETE FROM transactions_t;")
        reloadAll()
    }
}

// MARK: - Date helpers

extension Date {
    var startOfMonth: Date {
        let c = Calendar.current
        return c.date(from: c.dateComponents([.year, .month], from: self)) ?? self
    }
    var nextMonth: Date {
        Calendar.current.date(byAdding: .month, value: 1, to: startOfMonth) ?? self
    }
    var previousMonth: Date {
        Calendar.current.date(byAdding: .month, value: -1, to: startOfMonth) ?? self
    }
    var startOfDay: Date { Calendar.current.startOfDay(for: self) }
}

import Foundation

// MARK: - Account

enum AccountType: String, CaseIterable, Identifiable, Codable {
    case cash, bank, card, savings, investment, loan
    var id: String { rawValue }
    var label: String {
        switch self {
        case .cash: return Loc.s("Готівка", "Cash")
        case .bank: return Loc.s("Банк", "Bank")
        case .card: return Loc.s("Картка", "Card")
        case .savings: return Loc.s("Заощадження", "Savings")
        case .investment: return Loc.s("Інвестиції", "Investment")
        case .loan: return Loc.s("Кредит", "Loan")
        }
    }
    /// Default icon token for a freshly created account of this type.
    var defaultIcon: String {
        switch self {
        case .cash: return "wallet"
        case .bank: return "bank"
        case .card: return "card"
        case .savings: return "piggy"
        case .investment: return "investment"
        case .loan: return "loan"
        }
    }
}

struct Account: Identifiable, Equatable, Hashable {
    var id: String = UUID().uuidString
    var name: String
    var type: AccountType
    var currency: String = "USD"
    /// May be negative — an account can start in debt.
    var openingBalance: Double = 0
    /// 32-bit ARGB, as stored by the Flutter original.
    var color: Int
    var icon: String
    var archived: Bool = false
    var sortOrder: Int = 0

    // Credit line: a `creditPrincipal` owed from `creditStartDate`, growing by
    // `creditDailyAmount` every day since. Lets a card/loan start (and stay) in
    // the negative. All zero / nil = not a credit account.
    var creditPrincipal: Double = 0
    var creditDailyAmount: Double = 0
    var creditStartDate: Date? = nil

    var isCredit: Bool { creditStartDate != nil && (creditPrincipal > 0 || creditDailyAmount > 0) }

    /// Total debt owed to date — the principal plus the daily accrual so far (a
    /// positive number to subtract from the balance).
    func accruedDebt(asOf date: Date = Date()) -> Double {
        guard let start = creditStartDate, isCredit else { return 0 }
        let days = max(0, Calendar.current.dateComponents([.day], from: start.startOfDay, to: date.startOfDay).day ?? 0)
        return creditPrincipal + creditDailyAmount * Double(days)
    }
}

// MARK: - Category

enum CategoryKind: String, CaseIterable, Identifiable, Codable {
    case expense, income
    var id: String { rawValue }
    var label: String { self == .expense ? Loc.s("Витрати", "Expense") : Loc.s("Дохід", "Income") }
}

struct Category: Identifiable, Equatable, Hashable {
    var id: String = UUID().uuidString
    var name: String
    var kind: CategoryKind
    var color: Int
    var icon: String
    var parentId: String? = nil
    var archived: Bool = false
    var sortOrder: Int = 0
}

// MARK: - Transaction

enum TxType: String, CaseIterable, Identifiable, Codable {
    case expense, income, transfer
    var id: String { rawValue }
    var label: String {
        switch self {
        case .expense: return Loc.s("Витрата", "Expense")
        case .income: return Loc.s("Дохід", "Income")
        case .transfer: return Loc.s("Переказ", "Transfer")
        }
    }
}

/// A single ledger entry. `amount` is ALWAYS positive — the sign is derived
/// from `type` (matching the Flutter model).
struct Tx: Identifiable, Equatable, Hashable {
    var id: String = UUID().uuidString
    var type: TxType
    var amount: Double
    var accountId: String
    var categoryId: String? = nil
    var toAccountId: String? = nil
    var date: Date = Date()
    var note: String? = nil
    var payee: String? = nil
    var createdAt: Date? = nil

    /// Signed effect on the owning account (transfers leave the source account).
    var signedAmount: Double {
        switch type {
        case .income: return amount
        case .expense, .transfer: return -amount
        }
    }
}

// MARK: - Budget

enum BudgetPeriod: String, CaseIterable, Identifiable, Codable {
    case weekly, monthly, yearly
    var id: String { rawValue }
    var label: String {
        switch self {
        case .weekly: return Loc.s("Щотижня", "Weekly")
        case .monthly: return Loc.s("Щомісяця", "Monthly")
        case .yearly: return Loc.s("Щороку", "Yearly")
        }
    }
}

struct Budget: Identifiable, Equatable, Hashable {
    var id: String = UUID().uuidString
    var categoryId: String
    var amount: Double
    var period: BudgetPeriod = .monthly
    var startDate: Date = Date()
}

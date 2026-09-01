import Foundation

// MARK: - Account

enum AccountType: String, CaseIterable, Identifiable, Codable {
    case cash, bank, card, savings, investment, loan
    var id: String { rawValue }
    var label: String {
        switch self {
        case .cash: return "Cash"
        case .bank: return "Bank"
        case .card: return "Card"
        case .savings: return "Savings"
        case .investment: return "Investment"
        case .loan: return "Loan"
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
    var openingBalance: Double = 0
    /// 32-bit ARGB, as stored by the Flutter original.
    var color: Int
    var icon: String
    var archived: Bool = false
    var sortOrder: Int = 0
}

// MARK: - Category

enum CategoryKind: String, CaseIterable, Identifiable, Codable {
    case expense, income
    var id: String { rawValue }
    var label: String { self == .expense ? "Expense" : "Income" }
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
        case .expense: return "Expense"
        case .income: return "Income"
        case .transfer: return "Transfer"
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
        case .weekly: return "Weekly"
        case .monthly: return "Monthly"
        case .yearly: return "Yearly"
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

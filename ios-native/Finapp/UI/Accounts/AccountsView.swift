import SwiftUI

struct AccountsView: View {
    @EnvironmentObject var app: AppState
    @State private var editing: Account?
    @State private var creating = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        Text(Loc.s("Чистий капітал", "Net worth")).font(.subheadline)
                        Spacer()
                        Text(Fmt.balance(app.netWorth, currency: app.primaryCurrency))
                            .font(.headline).monospacedDigit()
                            .foregroundStyle(app.netWorth < 0 ? .red : .primary)
                    }
                }
                Section(Loc.s("Рахунки", "Accounts")) {
                    if app.accounts.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(Loc.s("Рахунків ще немає", "No accounts yet")).font(.headline)
                            Text(Loc.s("Натисніть + угорі, щоб додати перший рахунок — готівку, картку або банківський рахунок.",
                                       "Tap + above to add your first account — cash, a card or a bank account."))
                                .font(.subheadline).foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.vertical, 6)
                    }
                    ForEach(app.accounts) { a in
                        Button { editing = a } label: {
                            HStack(spacing: 12) {
                                AccountCoin(account: a, size: 38)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(a.name).font(.body)
                                    Text(accountSubtitle(a)).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text(Fmt.balance(app.balance(a.id), currency: a.currency))
                                    .font(.callout.weight(.medium)).monospacedDigit()
                                    .foregroundStyle(app.balance(a.id) < 0 ? .red : .primary)
                            }
                        }
                        .buttonStyle(.plain)
                        .swipeActions {
                            Button(role: .destructive) { app.deleteAccount(a.id) } label: {
                                Label(Loc.s("Видалити", "Delete"), systemImage: "trash")
                            }
                        }
                    }
                }
                Section {
                    NavigationLink { CategoriesView() } label: { Label(Loc.s("Категорії", "Categories"), systemImage: "square.grid.2x2") }
                    NavigationLink { BudgetsView() } label: { Label(Loc.s("Бюджети", "Budgets"), systemImage: "target") }
                    NavigationLink { SettingsView() } label: { Label(Loc.s("Налаштування", "Settings"), systemImage: "gearshape") }
                }
                Color.clear.frame(height: 72).listRowBackground(Color.clear)
            }
            .navigationTitle(Loc.s("Рахунки", "Accounts"))
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { creating = true } label: { Image(systemName: "plus") }
                }
            }
            .sheet(item: $editing) { AccountEditor(account: $0) }
            .sheet(isPresented: $creating) {
                AccountEditor(account: Account(name: "", type: .cash, currency: Loc.lang.defaultCurrency,
                                               color: palette[0], icon: "wallet"),
                              isNew: true)
            }
        }
    }

    /// Account type — or, for a credit account, "Credit" plus its daily rate.
    private func accountSubtitle(_ a: Account) -> String {
        guard a.isCredit else { return a.type.label }
        var s = Loc.s("Кредит", "Credit")
        if a.creditDailyAmount > 0 {
            s += " · \(Fmt.balance(-a.creditDailyAmount, currency: a.currency))/\(Loc.s("день", "day"))"
        }
        return s
    }
}

struct AccountEditor: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @State var account: Account
    var isNew = false

    @State private var openingText = ""
    @State private var creditEnabled = false
    @State private var creditPrincipalText = ""
    @State private var creditDailyText = ""
    @State private var creditStart = Date()

    private func trimmed(_ v: Double) -> String { v == v.rounded() ? String(Int(v)) : String(v) }
    private func num(_ s: String) -> Double { Double(s.replacingOccurrences(of: ",", with: ".")) ?? 0 }
    private var creditPrincipal: Double { num(creditPrincipalText) }
    private var creditDaily: Double { num(creditDailyText) }
    /// Live preview of the total debt owed today (principal + accrual).
    private var previewDebt: Double {
        guard creditEnabled, creditPrincipal > 0 || creditDaily > 0 else { return 0 }
        var a = account
        a.creditPrincipal = creditPrincipal
        a.creditDailyAmount = creditDaily
        a.creditStartDate = creditStart
        return a.accruedDebt()
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(Loc.s("Назва", "Name"), text: $account.name)
                    Picker(Loc.s("Тип", "Type"), selection: $account.type) {
                        ForEach(AccountType.allCases) { t in Text(t.label).tag(t) }
                    }
                    TextField(Loc.s("Валюта", "Currency"), text: $account.currency)
                        .textInputAutocapitalization(.characters)
                    HStack {
                        Text(Loc.s("Початковий баланс", "Opening balance"))
                        Spacer()
                        TextField("0", text: $openingText)
                            .keyboardType(.numbersAndPunctuation)   // allows a leading −
                            .multilineTextAlignment(.trailing)
                            .monospacedDigit()
                    }
                } footer: {
                    Text(Loc.s("Можна вказати відʼємне значення, щоб почати рахунок у мінусі.",
                               "Enter a negative value to start the account in the red."))
                }

                Section {
                    Toggle(Loc.s("Кредит", "Credit"), isOn: $creditEnabled.animation())
                    if creditEnabled {
                        HStack {
                            Text(Loc.s("Сума кредиту", "Credit amount"))
                            Spacer()
                            TextField("0", text: $creditPrincipalText)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                                .monospacedDigit()
                        }
                        HStack {
                            Text(Loc.s("Щоденне нарахування", "Daily interest"))
                            Spacer()
                            TextField("0", text: $creditDailyText)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                                .monospacedDigit()
                        }
                        DatePicker(Loc.s("Дата початку", "Start date"), selection: $creditStart, displayedComponents: .date)
                        if previewDebt > 0 {
                            LabeledContent(Loc.s("Поточний борг", "Current debt")) {
                                Text(Fmt.balance(-previewDebt, currency: account.currency))
                                    .foregroundStyle(.red).monospacedDigit()
                            }
                        }
                    }
                } header: {
                    Text(Loc.s("Кредит", "Credit"))
                } footer: {
                    Text(Loc.s("Борг = сума кредиту плюс щоденне нарахування за кожен день від дати початку. Так рахунок стартує в мінусі, а борг зростає щодня.",
                               "The debt is the credit amount plus the daily interest for every day since the start date. The account starts negative and the debt grows daily."))
                }

                Section {
                    IconColorPicker(icon: $account.icon, color: $account.color)
                }
                if !isNew {
                    Section {
                        Toggle(Loc.s("В архіві", "Archived"), isOn: $account.archived)
                        Button(Loc.s("Видалити рахунок", "Delete account"), role: .destructive) {
                            app.deleteAccount(account.id); dismiss()
                        }
                    }
                }
            }
            .navigationTitle(isNew ? Loc.s("Новий рахунок", "New account") : account.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(Loc.s("Скасувати", "Cancel")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(Loc.s("Зберегти", "Save")) {
                        account.openingBalance = num(openingText)
                        if creditEnabled && (creditPrincipal > 0 || creditDaily > 0) {
                            account.creditPrincipal = creditPrincipal
                            account.creditDailyAmount = creditDaily
                            account.creditStartDate = creditStart
                        } else {
                            account.creditPrincipal = 0
                            account.creditDailyAmount = 0
                            account.creditStartDate = nil
                        }
                        if account.name.trimmingCharacters(in: .whitespaces).isEmpty { account.name = Loc.s("Рахунок", "Account") }
                        app.saveAccount(account)
                        dismiss()
                    }
                }
            }
            .onAppear {
                openingText = account.openingBalance == 0 ? "" : trimmed(account.openingBalance)
                creditEnabled = account.isCredit
                creditPrincipalText = account.creditPrincipal == 0 ? "" : trimmed(account.creditPrincipal)
                creditDailyText = account.creditDailyAmount == 0 ? "" : trimmed(account.creditDailyAmount)
                creditStart = account.creditStartDate ?? Date()
                if isNew { account.sortOrder = app.accounts.count }
            }
        }
    }
}

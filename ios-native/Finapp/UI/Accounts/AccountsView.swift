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
                        Text(Fmt.money(app.netWorth, currency: app.primaryCurrency))
                            .font(.headline).monospacedDigit()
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
                                    Text(a.type.label).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text(Fmt.money(app.balance(a.id), currency: a.currency))
                                    .font(.callout.weight(.medium)).monospacedDigit()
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
}

struct AccountEditor: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @State var account: Account
    var isNew = false

    @State private var openingText = ""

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
                            .keyboardType(.numbersAndPunctuation)
                            .multilineTextAlignment(.trailing)
                            .monospacedDigit()
                    }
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
                        account.openingBalance = Double(openingText.replacingOccurrences(of: ",", with: ".")) ?? 0
                        if account.name.trimmingCharacters(in: .whitespaces).isEmpty { account.name = Loc.s("Рахунок", "Account") }
                        app.saveAccount(account)
                        dismiss()
                    }
                }
            }
            .onAppear {
                openingText = account.openingBalance == 0 ? "" : String(account.openingBalance)
                if isNew { account.sortOrder = app.accounts.count }
            }
        }
    }
}

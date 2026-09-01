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
                        Text("Net worth").font(.subheadline)
                        Spacer()
                        Text(Fmt.money(app.netWorth, currency: app.primaryCurrency))
                            .font(.headline).monospacedDigit()
                    }
                }
                Section("Accounts") {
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
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
                Section {
                    NavigationLink { CategoriesView() } label: { Label("Categories", systemImage: "square.grid.2x2") }
                    NavigationLink { BudgetsView() } label: { Label("Budgets", systemImage: "target") }
                    NavigationLink { SettingsView() } label: { Label("Settings", systemImage: "gearshape") }
                }
                Color.clear.frame(height: 72).listRowBackground(Color.clear)
            }
            .navigationTitle("Accounts")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { creating = true } label: { Image(systemName: "plus") }
                }
            }
            .sheet(item: $editing) { AccountEditor(account: $0) }
            .sheet(isPresented: $creating) {
                AccountEditor(account: Account(name: "", type: .cash, color: palette[0], icon: "wallet"),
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
                    TextField("Name", text: $account.name)
                    Picker("Type", selection: $account.type) {
                        ForEach(AccountType.allCases) { t in Text(t.label).tag(t) }
                    }
                    TextField("Currency", text: $account.currency)
                        .textInputAutocapitalization(.characters)
                    HStack {
                        Text("Opening balance")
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
                        Toggle("Archived", isOn: $account.archived)
                        Button("Delete account", role: .destructive) {
                            app.deleteAccount(account.id); dismiss()
                        }
                    }
                }
            }
            .navigationTitle(isNew ? "New account" : account.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        account.openingBalance = Double(openingText.replacingOccurrences(of: ",", with: ".")) ?? 0
                        if account.name.trimmingCharacters(in: .whitespaces).isEmpty { account.name = "Account" }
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

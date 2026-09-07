import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var app: AppState
    @State private var confirmResetTx = false
    @State private var confirmResetAll = false
    @State private var showInstructions = false
    @State private var showImport = false

    var body: some View {
        Form {
            Section(Loc.s("Мова", "Language")) {
                Picker(Loc.s("Мова інтерфейсу", "Interface language"), selection: $app.language) {
                    ForEach(Lang.allCases) { l in Text(l.label).tag(l) }
                }
            }

            Section {
                Button { showInstructions = true } label: {
                    Label(Loc.s("Як це працює", "How it works"), systemImage: "questionmark.circle")
                }
                NavigationLink { CategoriesView() } label: {
                    Label(Loc.s("Категорії", "Categories"), systemImage: "square.grid.2x2")
                }
                NavigationLink { BudgetsView() } label: {
                    Label(Loc.s("Бюджети", "Budgets"), systemImage: "target")
                }
            }

            Section {
                Button { showImport = true } label: {
                    Label(Loc.s("Імпорт виписки банку", "Import bank statement"), systemImage: "square.and.arrow.down")
                }
            } footer: {
                Text(Loc.s("Завантажте виписку monobank або a-bank (CSV чи PDF) — операції розпізнаються, категоризуються та додаються після вашого підтвердження.",
                           "Load a monobank or a-bank statement (CSV or PDF) — transactions are parsed, categorised and added after your review."))
            }

            Section(Loc.s("Дані", "Data")) {
                LabeledContent(Loc.s("Рахунки", "Accounts"), value: "\(app.accounts.count)")
                LabeledContent(Loc.s("Категорії", "Categories"), value: "\(app.categories.count)")
                LabeledContent(Loc.s("Операції", "Transactions"), value: "\(app.transactions.count)")
                LabeledContent(Loc.s("Бюджети", "Budgets"), value: "\(app.budgets.count)")
            }

            Section {
                Button(Loc.s("Видалити всі операції", "Delete all transactions"), role: .destructive) {
                    confirmResetTx = true
                }
                Button(Loc.s("Видалити всі дані", "Delete all data"), role: .destructive) {
                    confirmResetAll = true
                }
            } footer: {
                Text(Loc.s("«Видалити всі операції» лишає рахунки, категорії та бюджети — баланси повертаються до початкових значень. «Видалити всі дані» очищає застосунок повністю.",
                           "“Delete all transactions” keeps accounts, categories and budgets — balances return to their opening values. “Delete all data” empties the app completely."))
            }

            Section(Loc.s("Про застосунок", "About")) {
                LabeledContent(Loc.s("Застосунок", "App"), value: "finapp")
                Text(Loc.s("Облік особистих фінансів. Усі дані зберігаються лише на цьому пристрої — без акаунтів і без мережі.",
                           "Personal finance tracker. All data stays on this device — no account, no network."))
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .navigationTitle(Loc.s("Налаштування", "Settings"))
        .sheet(isPresented: $showInstructions) { InstructionsView() }
        .sheet(isPresented: $showImport) { ImportView() }
        .confirmationDialog(Loc.s("Видалити всі операції?", "Delete all transactions?"),
                            isPresented: $confirmResetTx, titleVisibility: .visible) {
            Button(Loc.s("Видалити", "Delete all"), role: .destructive) { app.deleteAllTransactions() }
            Button(Loc.s("Скасувати", "Cancel"), role: .cancel) {}
        }
        .confirmationDialog(Loc.s("Видалити всі дані?", "Delete all data?"),
                            isPresented: $confirmResetAll, titleVisibility: .visible) {
            Button(Loc.s("Видалити все", "Delete everything"), role: .destructive) { app.deleteAllData() }
            Button(Loc.s("Скасувати", "Cancel"), role: .cancel) {}
        }
    }
}

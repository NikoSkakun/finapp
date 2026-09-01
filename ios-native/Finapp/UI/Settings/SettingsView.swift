import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var app: AppState
    @State private var confirmReset = false

    var body: some View {
        Form {
            Section("Data") {
                LabeledContent("Accounts", value: "\(app.accounts.count)")
                LabeledContent("Categories", value: "\(app.categories.count)")
                LabeledContent("Transactions", value: "\(app.transactions.count)")
                LabeledContent("Budgets", value: "\(app.budgets.count)")
            }
            Section {
                NavigationLink { CategoriesView() } label: { Label("Categories", systemImage: "square.grid.2x2") }
                NavigationLink { BudgetsView() } label: { Label("Budgets", systemImage: "target") }
            }
            Section {
                Button("Delete all transactions", role: .destructive) { confirmReset = true }
            } footer: {
                Text("Accounts, categories and budgets are kept. Balances return to their opening values.")
            }
            Section("About") {
                LabeledContent("App", value: "finapp")
                Text("Personal finance tracker. All data stays on this device — no account, no network.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Settings")
        .confirmationDialog("Delete all transactions?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Delete all", role: .destructive) {
                for t in app.transactions { app.deleteTransaction(t.id) }
            }
            Button("Cancel", role: .cancel) {}
        }
    }
}

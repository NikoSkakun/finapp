import SwiftUI

/// Manual entry for any transaction type (the FAB path).
struct AddTransactionView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var type: TxType = .expense
    @State private var amountText = ""
    @State private var accountId: String = ""
    @State private var toAccountId: String = ""
    @State private var categoryId: String = ""
    @State private var date = Date()
    @State private var note = ""
    @State private var payee = ""

    private var amount: Double? {
        let v = Double(amountText.replacingOccurrences(of: ",", with: "."))
        return (v ?? 0) > 0 ? v : nil
    }
    private var categories: [Category] {
        type == .income ? app.incomeCategories : app.expenseCategories
    }
    private var canSave: Bool {
        guard amount != nil, !accountId.isEmpty else { return false }
        if type == .transfer { return !toAccountId.isEmpty && toAccountId != accountId }
        return true
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker(Loc.s("Тип", "Type"), selection: $type) {
                        ForEach(TxType.allCases) { t in Text(t.label).tag(t) }
                    }
                    .pickerStyle(.segmented)

                    HStack {
                        Text(app.account(accountId)?.currency ?? "USD").foregroundStyle(.secondary)
                        TextField("0", text: $amountText)
                            .keyboardType(.decimalPad)
                            .font(.title2.weight(.semibold))
                            .monospacedDigit()
                    }
                }

                Section {
                    Picker(type == .transfer ? Loc.s("З рахунку", "From") : Loc.s("Рахунок", "Account"), selection: $accountId) {
                        ForEach(app.accounts) { a in Text(a.name).tag(a.id) }
                    }
                    if type == .transfer {
                        Picker(Loc.s("На рахунок", "To"), selection: $toAccountId) {
                            Text(Loc.s("Оберіть", "Select")).tag("")
                            ForEach(app.accounts.filter { $0.id != accountId }) { a in Text(a.name).tag(a.id) }
                        }
                    } else {
                        Picker(Loc.s("Категорія", "Category"), selection: $categoryId) {
                            Text(Loc.s("Немає", "None")).tag("")
                            ForEach(categories) { c in
                                Label(c.name, systemImage: symbolFor(c.icon)).tag(c.id)
                            }
                        }
                    }
                    DatePicker(Loc.s("Дата", "Date"), selection: $date, displayedComponents: .date)
                }

                Section {
                    if type != .transfer {
                        TextField(Loc.s("Отримувач (необовʼязково)", "Payee (optional)"), text: $payee)
                    }
                    TextField(Loc.s("Нотатка (необовʼязково)", "Note (optional)"), text: $note)
                }
            }
            .navigationTitle(Loc.s("Нова операція", "Add transaction"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(Loc.s("Скасувати", "Cancel")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(Loc.s("Зберегти", "Save"), action: save).disabled(!canSave)
                }
            }
            .onAppear {
                if accountId.isEmpty { accountId = app.accounts.first?.id ?? "" }
                if categoryId.isEmpty { categoryId = categories.first?.id ?? "" }
            }
            .onChange(of: type) {
                // Keep the category valid when switching between expense/income.
                if !categories.contains(where: { $0.id == categoryId }) {
                    categoryId = categories.first?.id ?? ""
                }
            }
        }
    }

    private func save() {
        guard let amount else { return }
        func nilIfEmpty(_ s: String) -> String? { s.trimmingCharacters(in: .whitespaces).isEmpty ? nil : s }
        app.addTransaction(Tx(
            type: type,
            amount: amount,
            accountId: accountId,
            categoryId: type == .transfer ? nil : nilIfEmpty(categoryId),
            toAccountId: type == .transfer ? toAccountId : nil,
            date: date,
            note: nilIfEmpty(note),
            payee: type == .transfer ? nil : nilIfEmpty(payee)))
        Haptics.impact(.light)
        dismiss()
    }
}

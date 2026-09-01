import SwiftUI

struct BudgetsView: View {
    @EnvironmentObject var app: AppState
    @State private var editing: Budget?
    @State private var creating = false

    var body: some View {
        List {
            Section {
                MonthSwitcher(month: $app.selectedMonth)
                    .listRowBackground(Color.clear)
            }
            if app.budgets.isEmpty {
                Section {
                    Text("No budgets yet. Set a monthly limit for a category to track it here.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            ForEach(app.budgets) { b in
                if let category = app.category(b.categoryId) {
                    Section {
                        Button { editing = b } label: { row(b, category) }.buttonStyle(.plain)
                            .swipeActions {
                                Button(role: .destructive) { app.deleteBudget(b.id) } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                    }
                }
            }
        }
        .navigationTitle("Budgets")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { creating = true } label: { Image(systemName: "plus") }
            }
        }
        .sheet(item: $editing) { BudgetEditor(budget: $0) }
        .sheet(isPresented: $creating) {
            if let first = app.expenseCategories.first {
                BudgetEditor(budget: Budget(categoryId: first.id, amount: 0), isNew: true)
            }
        }
    }

    @ViewBuilder
    private func row(_ b: Budget, _ category: Category) -> some View {
        let spent = app.spent(for: b, in: app.selectedMonth)
        let ratio = b.amount > 0 ? min(spent / b.amount, 1) : 0
        let over = spent > b.amount && b.amount > 0
        let color = over ? Color(argb: 0xFFEF5C5C) : Color(argb: category.color)

        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                ZStack {
                    Circle().fill(Color(argb: category.color).opacity(0.16))
                    Image(systemName: symbolFor(category.icon))
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color(argb: category.color))
                }
                .frame(width: 32, height: 32)
                VStack(alignment: .leading, spacing: 1) {
                    Text(category.name).font(.body)
                    Text(b.period.label).font(.caption2).foregroundStyle(.secondary)
                }
                Spacer()
                Text("\(Fmt.money(spent, currency: app.primaryCurrency)) / \(Fmt.money(b.amount, currency: app.primaryCurrency))")
                    .font(.caption.weight(.medium)).monospacedDigit()
                    .foregroundStyle(over ? color : .secondary)
            }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(.tertiarySystemFill))
                    Capsule().fill(color).frame(width: g.size.width * ratio)
                }
            }
            .frame(height: 7)
            if over {
                Text("Over by \(Fmt.money(spent - b.amount, currency: app.primaryCurrency))")
                    .font(.caption2).foregroundStyle(color)
            }
        }
        .padding(.vertical, 4)
    }
}

struct BudgetEditor: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @State var budget: Budget
    var isNew = false
    @State private var amountText = ""

    var body: some View {
        NavigationStack {
            Form {
                Picker("Category", selection: $budget.categoryId) {
                    ForEach(app.expenseCategories) { c in
                        Label(c.name, systemImage: symbolFor(c.icon)).tag(c.id)
                    }
                }
                Picker("Period", selection: $budget.period) {
                    ForEach(BudgetPeriod.allCases) { p in Text(p.label).tag(p) }
                }
                HStack {
                    Text("Amount")
                    Spacer()
                    TextField("0", text: $amountText)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .monospacedDigit()
                }
                if !isNew {
                    Button("Delete budget", role: .destructive) { app.deleteBudget(budget.id); dismiss() }
                }
            }
            .navigationTitle(isNew ? "New budget" : "Edit budget")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        budget.amount = Double(amountText.replacingOccurrences(of: ",", with: ".")) ?? 0
                        app.saveBudget(budget)
                        dismiss()
                    }
                }
            }
            .onAppear { amountText = budget.amount == 0 ? "" : String(budget.amount) }
        }
    }
}

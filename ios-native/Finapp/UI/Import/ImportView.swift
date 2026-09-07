import SwiftUI
import UniformTypeIdentifiers

/// Bank-statement import: pick a monobank / a-bank CSV or PDF, review the parsed
/// transactions (each editable), approve the new categories to create, and post
/// them to an account. Rows that look already-imported are shown but unchecked.
struct ImportView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    /// One editable line in the review list.
    struct Row: Identifiable {
        let id = UUID()
        var date: Date
        var amount: Double        // always positive; the sign is `type`
        var type: TxType          // .expense / .income
        var payee: String
        var note: String
        var mcc: Int?
        var suggestion: CategoryDef?     // MCC-derived proposal, if any
        /// "new" (create `suggestion`), "none", or an existing category id.
        var selection: String
        var included: Bool
        var isDuplicate: Bool
    }

    @State private var showFileImporter = false
    @State private var result: StatementParseResult?
    @State private var rows: [Row] = []
    @State private var accountId = ""
    @State private var suppressed: Set<String> = []     // CategoryDef.key not to create
    @State private var parseError: String?
    @State private var editingIndex: Int?
    @State private var importedCount: Int?

    var body: some View {
        NavigationStack {
            Group {
                if app.accounts.isEmpty {
                    ContentUnavailableView(
                        Loc.s("Спочатку створіть рахунок", "Create an account first"),
                        systemImage: "wallet.pass",
                        description: Text(Loc.s("Імпорт зараховує операції на рахунок. Додайте рахунок на вкладці «Рахунки».",
                                                "Import posts transactions to an account. Add one on the Accounts tab.")))
                } else if result == nil {
                    picker
                } else {
                    review
                }
            }
            .navigationTitle(Loc.s("Імпорт виписки", "Import statement"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(Loc.s("Закрити", "Close")) { dismiss() }
                }
                if result != nil {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(Loc.s("Імпортувати (\(includedCount))", "Import (\(includedCount))")) { runImport() }
                            .disabled(includedCount == 0 || accountId.isEmpty)
                    }
                }
            }
            .fileImporter(isPresented: $showFileImporter,
                          allowedContentTypes: [.pdf, .commaSeparatedText, .plainText, .text],
                          onCompletion: handlePick)
            .sheet(item: Binding(get: { editingIndex.map { IndexBox(id: $0) } },
                                 set: { editingIndex = $0?.id })) { box in
                ImportRowEditor(row: $rows[box.id], currency: currency)
            }
            .alert(Loc.s("Не вдалося імпортувати", "Import failed"),
                   isPresented: Binding(get: { parseError != nil }, set: { if !$0 { parseError = nil } })) {
                Button("OK", role: .cancel) { parseError = nil }
            } message: { Text(parseError ?? "") }
            .alert(Loc.s("Готово", "Done"),
                   isPresented: Binding(get: { importedCount != nil }, set: { if !$0 { importedCount = nil } })) {
                Button("OK") { dismiss() }
            } message: {
                Text(Loc.s("Імпортовано операцій: \(importedCount ?? 0).",
                           "Imported \(importedCount ?? 0) transactions."))
            }
        }
    }

    // MARK: File picker (empty state)

    private var picker: some View {
        VStack(spacing: 20) {
            Image(systemName: "square.and.arrow.down.on.square")
                .font(.system(size: 46)).foregroundStyle(Color(argb: kSeedColorARGB))
            Text(Loc.s("Оберіть файл виписки", "Choose a statement file"))
                .font(.title3.weight(.semibold))
            Text(Loc.s("Підтримуються виписки monobank та a-bank у форматах CSV і PDF. Дані обробляються лише на пристрої.",
                       "monobank and a-bank statements in CSV or PDF are supported. Everything is processed on-device."))
                .font(.subheadline).foregroundStyle(.secondary)
                .multilineTextAlignment(.center).padding(.horizontal, 32)
            Button { showFileImporter = true } label: {
                Label(Loc.s("Вибрати файл", "Select file"), systemImage: "folder")
                    .font(.headline).padding(.horizontal, 22).padding(.vertical, 12)
            }
            .background(Color(argb: kSeedColorARGB), in: Capsule())
            .foregroundStyle(.white)
        }
        .padding()
        .onAppear { if result == nil { showFileImporter = true } }
    }

    // MARK: Review

    private var review: some View {
        List {
            Section {
                Picker(Loc.s("Рахунок", "Account"), selection: $accountId) {
                    ForEach(app.accounts) { a in Text(a.name).tag(a.id) }
                }
                .onChange(of: accountId) { refreshDuplicates() }
            } header: {
                Text(statementSummary)
            } footer: {
                if duplicateCount > 0 {
                    Text(Loc.s("\(duplicateCount) операцій, схоже, вже імпортовано — їх знято з галочки, але вони лишаються у списку.",
                               "\(duplicateCount) transactions look already imported — unchecked, but still listed."))
                }
            }

            if !newCategories.isEmpty {
                Section {
                    ForEach(newCategories, id: \.key) { def in
                        Toggle(isOn: Binding(
                            get: { !suppressed.contains(def.key) },
                            set: { on in if on { suppressed.remove(def.key) } else { suppressed.insert(def.key) } })
                        ) {
                            HStack(spacing: 12) {
                                categoryIcon(icon: def.icon, color: def.color)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(def.displayName)
                                    Text(def.kind == .expense ? Loc.s("Витрати", "Expense") : Loc.s("Дохід", "Income"))
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                } header: {
                    Text(Loc.s("Нові категорії", "New categories"))
                } footer: {
                    Text(Loc.s("Категорії, яких ще немає. Вимкніть будь-яку, щоб не створювати — тоді операції залишаться без категорії.",
                               "Categories you don't have yet. Turn any off to skip creating it — those transactions stay uncategorised."))
                }
            }

            Section(Loc.s("Операції (\(rows.count))", "Transactions (\(rows.count))")) {
                ForEach(rows.indices, id: \.self) { i in
                    rowView(i)
                }
            }
            Color.clear.frame(height: 12).listRowBackground(Color.clear)
        }
    }

    private func rowView(_ i: Int) -> some View {
        let row = rows[i]
        return HStack(spacing: 10) {
            Button {
                rows[i].included.toggle()
            } label: {
                Image(systemName: row.included ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundStyle(row.included ? Color(argb: kSeedColorARGB) : Color.secondary)
            }
            .buttonStyle(.plain)

            Button { editingIndex = i } label: {
                HStack(spacing: 10) {
                    categoryIcon(icon: categoryIconToken(row), color: categoryColor(row))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(row.payee.isEmpty ? categoryName(row) : row.payee)
                            .font(.body).lineLimit(1).foregroundStyle(.primary)
                        HStack(spacing: 6) {
                            Text(Fmt.dateShort(row.date)).foregroundStyle(.secondary)
                            Text("·").foregroundStyle(.secondary)
                            Text(categoryName(row)).foregroundStyle(.secondary).lineLimit(1)
                            if row.isDuplicate {
                                Text(Loc.s("дубль", "duplicate"))
                                    .foregroundStyle(Color(argb: 0xFFF2A93B))
                            }
                        }
                        .font(.caption)
                    }
                    Spacer(minLength: 6)
                    Text(Fmt.money(row.type == .income ? row.amount : -row.amount,
                                   currency: currency, sign: true))
                        .font(.callout.weight(.medium)).monospacedDigit()
                        .foregroundStyle(row.type == .income ? Color(argb: 0xFF34C28A) : .primary)
                }
            }
            .buttonStyle(.plain)
        }
        .opacity(row.included ? 1 : 0.5)
    }

    // MARK: Derived

    private var currency: String { app.account(accountId)?.currency ?? result?.currency ?? "UAH" }
    private var includedCount: Int { rows.filter { $0.included }.count }
    private var duplicateCount: Int { rows.filter { $0.isDuplicate }.count }

    private var statementSummary: String {
        guard let r = result else { return "" }
        var s = "\(r.bank.label) · \(rows.count) \(Loc.s("операцій", "transactions"))"
        if let p = r.period { s += " · \(p)" }
        return s
    }

    /// Distinct categories to be created: suggestions of included "new" rows that
    /// don't already exist.
    private var newCategories: [CategoryDef] {
        var seen = Set<String>(), out: [CategoryDef] = []
        for r in rows where r.included && r.selection == "new" {
            guard let s = r.suggestion, !seen.contains(s.key),
                  !app.categories.contains(where: { s.matches($0) }) else { continue }
            seen.insert(s.key); out.append(s)
        }
        return out
    }

    // Category display resolution for a row's current selection.
    private func selectedCategory(_ row: Row) -> Category? {
        guard row.selection != "new", row.selection != "none" else { return nil }
        return app.category(row.selection)
    }
    private func categoryName(_ row: Row) -> String {
        if let c = selectedCategory(row) { return c.name }
        if row.selection == "new", let s = row.suggestion { return s.displayName }
        return Loc.s("Без категорії", "Uncategorised")
    }
    private func categoryIconToken(_ row: Row) -> String {
        if let c = selectedCategory(row) { return c.icon }
        if row.selection == "new", let s = row.suggestion { return s.icon }
        return "receipt"
    }
    private func categoryColor(_ row: Row) -> Int {
        if let c = selectedCategory(row) { return c.color }
        if row.selection == "new", let s = row.suggestion { return s.color }
        return 0xFF8B9A7B
    }

    private func categoryIcon(icon: String, color: Int) -> some View {
        ZStack {
            Circle().fill(Color(argb: color).opacity(0.16))
            Image(systemName: symbolFor(icon))
                .font(.system(size: 14, weight: .semibold)).foregroundStyle(Color(argb: color))
        }
        .frame(width: 32, height: 32)
    }

    // MARK: Actions

    private func handlePick(_ res: Result<URL, Error>) {
        switch res {
        case .failure(let e):
            parseError = e.localizedDescription
        case .success(let url):
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            do {
                let data = try Data(contentsOf: url)
                let r = try StatementParser.parse(data: data, filename: url.lastPathComponent)
                accountId = app.accounts.first?.id ?? ""
                rows = buildRows(r)
                result = r
            } catch {
                var msg = error.localizedDescription
                // On "no transactions", append a short extraction summary so an
                // on-device text layout that differs from desktop can be
                // diagnosed from a screenshot.
                if case StatementImportError.noTransactions = error,
                   !StatementParser.lastPDFDiagnostic.isEmpty {
                    msg += "\n\n" + StatementParser.lastPDFDiagnostic
                }
                parseError = msg
            }
        }
    }

    private func buildRows(_ r: StatementParseResult) -> [Row] {
        r.txs.map { tx in
            let isIncome = tx.amount > 0
            let type: TxType = isIncome ? .income : .expense
            let amount = abs(tx.amount)
            let sugg = CategorySuggester.suggest(mcc: tx.mcc, details: tx.details, isIncome: isIncome)
            let existing = app.categories.first(where: { sugg.matches($0) })
            let dup = app.hasMatchingTransaction(accountId: accountId, type: type,
                                                 amount: amount, date: tx.date,
                                                 payee: tx.details.isEmpty ? nil : tx.details)
            return Row(date: tx.date, amount: amount, type: type,
                       payee: tx.details, note: "", mcc: tx.mcc,
                       suggestion: sugg, selection: existing?.id ?? "new",
                       included: !dup, isDuplicate: dup)
        }
    }

    private func refreshDuplicates() {
        for i in rows.indices {
            let dup = app.hasMatchingTransaction(accountId: accountId, type: rows[i].type,
                                                 amount: rows[i].amount, date: rows[i].date,
                                                 payee: rows[i].payee.isEmpty ? nil : rows[i].payee)
            rows[i].isDuplicate = dup
            rows[i].included = !dup
        }
    }

    private func runImport() {
        let create = newCategories.filter { !suppressed.contains($0.key) }
        let items: [PlannedTx] = rows.filter { $0.included }.map { r in
            var existingId: String?, newKey: String?
            switch r.selection {
            case "new":
                if let s = r.suggestion, !suppressed.contains(s.key) { newKey = s.key }
            case "none":
                break
            default:
                existingId = r.selection
            }
            return PlannedTx(type: r.type, amount: r.amount, date: r.date,
                             payee: r.payee.isEmpty ? nil : r.payee,
                             note: r.note.isEmpty ? nil : r.note,
                             existingCategoryId: existingId, newCategoryKey: newKey)
        }
        let n = app.runImport(ImportPlan(accountId: accountId, categoriesToCreate: create, items: items))
        Haptics.impact(.medium)
        importedCount = n
    }
}

/// Boxes an Int index so it can drive a `sheet(item:)`.
private struct IndexBox: Identifiable { let id: Int }

private extension TxType {
    /// The category kind this transaction type draws from (transfers: none).
    var categoryKind: CategoryKind? {
        switch self {
        case .expense: return .expense
        case .income: return .income
        case .transfer: return nil
        }
    }
}

// MARK: - Row editor

/// Edits a single parsed transaction before import.
struct ImportRowEditor: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @Binding var row: ImportView.Row
    var currency: String = ""

    @State private var amountText = ""

    private var categoriesForType: [Category] {
        row.type == .income ? app.incomeCategories : app.expenseCategories
    }
    /// The "create new" option is offered only when the suggestion matches the
    /// current type and isn't an existing category already.
    private var canCreateSuggested: Bool {
        guard let s = row.suggestion else { return false }
        return s.kind == row.type.categoryKind && !app.categories.contains(where: { s.matches($0) })
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker(Loc.s("Тип", "Type"), selection: $row.type) {
                        Text(TxType.expense.label).tag(TxType.expense)
                        Text(TxType.income.label).tag(TxType.income)
                    }
                    .pickerStyle(.segmented)
                    HStack {
                        Text(currency).foregroundStyle(.secondary)
                        TextField("0", text: $amountText)
                            .keyboardType(.decimalPad).monospacedDigit()
                            .font(.title3.weight(.semibold))
                    }
                }
                Section {
                    Picker(Loc.s("Категорія", "Category"), selection: $row.selection) {
                        if canCreateSuggested, let s = row.suggestion {
                            Text(Loc.s("＋ Створити: \(s.displayName)", "＋ Create: \(s.displayName)")).tag("new")
                        }
                        Text(Loc.s("Без категорії", "Uncategorised")).tag("none")
                        ForEach(categoriesForType) { c in
                            Text(c.name).tag(c.id)
                        }
                    }
                    DatePicker(Loc.s("Дата", "Date"), selection: $row.date, displayedComponents: [.date, .hourAndMinute])
                }
                Section {
                    TextField(Loc.s("Отримувач", "Payee"), text: $row.payee)
                    TextField(Loc.s("Нотатка", "Note"), text: $row.note)
                }
            }
            .navigationTitle(Loc.s("Операція", "Transaction"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(Loc.s("Готово", "Done")) { commit(); dismiss() }
                }
            }
            .onAppear { amountText = trimmed(row.amount) }
            .onChange(of: row.type) {
                // Keep the category selection valid across a type flip.
                if row.selection != "new" && row.selection != "none",
                   app.category(row.selection)?.kind != row.type.categoryKind {
                    row.selection = canCreateSuggested ? "new" : "none"
                }
                if row.selection == "new" && !canCreateSuggested { row.selection = "none" }
            }
        }
    }

    private func commit() {
        let v = Double(amountText.replacingOccurrences(of: ",", with: ".")) ?? row.amount
        row.amount = abs(v)
    }
    private func trimmed(_ v: Double) -> String { v == v.rounded() ? String(Int(v)) : String(v) }
}

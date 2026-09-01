import SwiftUI

/// The full ledger, grouped by day (Today / Yesterday / weekday / date).
struct TransactionsView: View {
    @EnvironmentObject var app: AppState
    @State private var filter: TxType?

    private var visible: [Tx] {
        filter == nil ? app.transactions : app.transactions.filter { $0.type == filter }
    }

    /// Day-keyed sections, newest first.
    private var sections: [(day: Date, items: [Tx])] {
        let grouped = Dictionary(grouping: visible) { $0.date.startOfDay }
        return grouped.map { (day: $0.key, items: $0.value.sorted { $0.date > $1.date }) }
            .sorted { $0.day > $1.day }
    }

    var body: some View {
        NavigationStack {
            Group {
                if app.transactions.isEmpty {
                    ContentUnavailableView("No activity yet", systemImage: "arrow.left.arrow.right",
                        description: Text("Add a transaction, or drag an account onto a category on the Spend tab."))
                } else {
                    List {
                        Section {
                            Picker("Filter", selection: $filter) {
                                Text("All").tag(TxType?.none)
                                ForEach(TxType.allCases) { t in Text(t.label).tag(TxType?.some(t)) }
                            }
                            .pickerStyle(.segmented)
                            .listRowInsets(EdgeInsets(top: 4, leading: 12, bottom: 4, trailing: 12))
                            .listRowBackground(Color.clear)
                        }
                        ForEach(sections, id: \.day) { section in
                            Section(Fmt.dayHeader(section.day)) {
                                ForEach(section.items) { tx in
                                    TransactionRow(tx: tx)
                                        .swipeActions {
                                            Button(role: .destructive) { app.deleteTransaction(tx.id) } label: {
                                                Label("Delete", systemImage: "trash")
                                            }
                                        }
                                }
                            }
                        }
                        Color.clear.frame(height: 72).listRowBackground(Color.clear)   // FAB clearance
                    }
                }
            }
            .navigationTitle("Activity")
        }
    }
}

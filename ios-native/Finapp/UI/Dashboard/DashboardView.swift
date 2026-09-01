import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var app: AppState

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    netWorthCard
                    MonthSwitcher(month: $app.selectedMonth)
                    incomeExpenseRow
                    accountsSection
                    recentSection
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 96)   // clear the FAB + tab bar
            }
            .navigationTitle(Loc.s("Головна", "Home"))
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    NavigationLink { SettingsView() } label: { Image(systemName: "gearshape") }
                }
            }
        }
    }

    private var netWorthCard: some View {
        VStack(spacing: 6) {
            Text(Loc.s("Чистий капітал", "Net worth")).font(.caption).foregroundStyle(.white.opacity(0.8))
            Text(Fmt.balance(app.netWorth, currency: app.primaryCurrency))
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .background(Color(argb: kSeedColorARGB).gradient,
                    in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .padding(.top, 8)
    }

    private var incomeExpenseRow: some View {
        HStack(spacing: 12) {
            totalTile(Loc.s("Дохід", "Income"), app.total(.income, in: app.selectedMonth),
                      color: Color(argb: 0xFF34C28A), symbol: "arrow.down.left")
            totalTile(Loc.s("Витрати", "Expense"), app.total(.expense, in: app.selectedMonth),
                      color: Color(argb: 0xFFEF5C5C), symbol: "arrow.up.right")
        }
    }

    private func totalTile(_ label: String, _ value: Double, color: Color, symbol: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: symbol).font(.caption.weight(.bold)).foregroundStyle(color)
                Text(label).font(.caption).foregroundStyle(.secondary)
            }
            Text(Fmt.money(value, currency: app.primaryCurrency))
                .font(.title3.weight(.semibold)).monospacedDigit()
                .minimumScaleFactor(0.7).lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(Color(.secondarySystemBackground)))
    }

    private var accountsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader(Loc.s("Рахунки", "Accounts")) { AccountsView() }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(app.accounts) { a in
                        VStack(alignment: .leading, spacing: 10) {
                            AccountCoin(account: a, size: 40)
                            Text(a.name).font(.caption).lineLimit(1)
                            Text(Fmt.balance(app.balance(a.id), currency: a.currency))
                                .font(.callout.weight(.semibold)).monospacedDigit()
                                .foregroundStyle(app.balance(a.id) < 0 ? .red : .primary)
                                .lineLimit(1).minimumScaleFactor(0.7)
                        }
                        .frame(width: 130, alignment: .leading)
                        .padding(14)
                        .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Color(.secondarySystemBackground)))
                    }
                }
                .padding(.horizontal, 1)
            }
        }
    }

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader(Loc.s("Останні", "Recent")) { TransactionsView() }
            let recent = Array(app.transactions.prefix(8))
            if recent.isEmpty {
                Text(Loc.s("Операцій ще немає — перетягніть рахунок на категорію на вкладці «Витрати».",
                       "No transactions yet — drag an account onto a category on the Spend tab."))
                    .font(.footnote).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 8)
            } else {
                VStack(spacing: 10) {
                    ForEach(recent) { TransactionRow(tx: $0) }
                }
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color(.secondarySystemBackground)))
            }
        }
    }

    @ViewBuilder
    private func sectionHeader<D: View>(_ title: String, @ViewBuilder destination: @escaping () -> D) -> some View {
        HStack {
            Text(title).font(.headline)
            Spacer()
            NavigationLink { destination() } label: { Text(Loc.s("Усі", "See all")).font(.caption) }
        }
    }
}

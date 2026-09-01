import SwiftUI

struct RootView: View {
    @EnvironmentObject var app: AppState
    @State private var tab = 0
    @State private var showAdd = false
    @State private var showInstructions = false

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            TabView(selection: $tab) {
                DashboardView()
                    .tabItem { Label(Loc.s("Головна", "Home"), systemImage: "house.fill") }.tag(0)
                TransactionsView()
                    .tabItem { Label(Loc.s("Операції", "Activity"), systemImage: "arrow.left.arrow.right") }.tag(1)
                SpendDragView()
                    .tabItem { Label(Loc.s("Витрати", "Spend"), systemImage: "hand.tap.fill") }.tag(2)
                StatsView()
                    .tabItem { Label(Loc.s("Статистика", "Stats"), systemImage: "chart.pie.fill") }.tag(3)
                AccountsView()
                    .tabItem { Label(Loc.s("Рахунки", "Accounts"), systemImage: "wallet.pass.fill") }.tag(4)
            }

            // The Spend tab is its own fast path for adding, so no FAB there.
            // Adding also needs at least one account to post against.
            if tab != 2 && !app.accounts.isEmpty {
                Button { showAdd = true } label: {
                    Label(Loc.s("Додати", "Add"), systemImage: "plus")
                        .font(.callout.weight(.semibold))
                        .padding(.horizontal, 18).padding(.vertical, 14)
                        .background(Color(argb: kSeedColorARGB), in: Capsule())
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.2), radius: 8, y: 3)
                }
                .padding(.trailing, 18)
                .padding(.bottom, 64)   // clear of the tab bar
                .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(.snappy(duration: 0.18), value: tab)
        .sheet(isPresented: $showAdd) { AddTransactionView() }
        .sheet(isPresented: $showInstructions) {
            InstructionsView(isOnboarding: true).interactiveDismissDisabled()
        }
        .onAppear {
            // First launch: the app has no data, so explain how to start.
            if !app.hasSeenInstructions { showInstructions = true }
        }
    }
}

import SwiftUI

struct RootView: View {
    @EnvironmentObject var app: AppState
    @State private var tab = 0
    @State private var showAdd = false

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            TabView(selection: $tab) {
                DashboardView().tabItem { Label("Home", systemImage: "house.fill") }.tag(0)
                TransactionsView().tabItem { Label("Activity", systemImage: "arrow.left.arrow.right") }.tag(1)
                SpendDragView().tabItem { Label("Spend", systemImage: "hand.tap.fill") }.tag(2)
                StatsView().tabItem { Label("Stats", systemImage: "chart.pie.fill") }.tag(3)
                AccountsView().tabItem { Label("Accounts", systemImage: "wallet.pass.fill") }.tag(4)
            }

            // The Spend tab is its own fast path for adding, so no FAB there.
            if tab != 2 {
                Button { showAdd = true } label: {
                    Label("Add", systemImage: "plus")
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
    }
}

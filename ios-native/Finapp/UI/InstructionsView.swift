import SwiftUI

/// How the app works. Shown automatically on first launch (the app starts with
/// no data at all) and available any time from Settings.
struct InstructionsView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    /// First-run presentation gets a "Start" button; from Settings, "Done".
    var isOnboarding = false

    private struct Step: Identifiable {
        let id = UUID()
        let symbol: String
        let color: Int
        let title: String
        let body: String
    }

    private var steps: [Step] {
        [
            Step(symbol: "wallet.pass.fill", color: 0xFF0E8388,
                 title: Loc.s("1. Створіть рахунки", "1. Create your accounts"),
                 body: Loc.s("Відкрийте вкладку «Рахунки» і натисніть + . Додайте готівку, картку чи банківський рахунок і вкажіть початковий баланс — далі баланс рахується автоматично з ваших операцій.",
                             "Open the Accounts tab and tap +. Add cash, a card or a bank account and set its opening balance — the balance is then computed automatically from your transactions.")),
            Step(symbol: "square.grid.2x2.fill", color: 0xFF6C7BFF,
                 title: Loc.s("2. Додайте категорії", "2. Add categories"),
                 body: Loc.s("У «Рахунки → Категорії» створіть категорії витрат (їжа, транспорт, оренда) і доходів (зарплата, підробіток). Оберіть іконку та колір — вони використовуються на всіх екранах.",
                             "In Accounts → Categories create expense categories (food, transport, rent) and income ones (salary, side income). Pick an icon and colour — they are used across every screen.")),
            Step(symbol: "hand.tap.fill", color: 0xFFF2A93B,
                 title: Loc.s("3. Витрачайте перетягуванням", "3. Spend by dragging"),
                 body: Loc.s("На вкладці «Витрати» затисніть монету рахунку внизу й перетягніть її на категорію — відкриється вікно суми. Це найшвидший спосіб записати витрату.",
                             "On the Spend tab, press and hold an account coin at the bottom and drag it onto a category — an amount sheet opens. It's the fastest way to log a expense.")),
            Step(symbol: "arrow.left.arrow.right", color: 0xFF34C28A,
                 title: Loc.s("4. Перекази між рахунками", "4. Transfer between accounts"),
                 body: Loc.s("Перетягніть монету одного рахунку на інший рахунок — і операція запишеться як переказ. Перетягування на категорію доходу запише дохід.",
                             "Drag one account's coin onto another account and it is recorded as a transfer. Dropping onto an income category records income instead.")),
            Step(symbol: "target", color: 0xFFC56AE0,
                 title: Loc.s("5. Бюджети та статистика", "5. Budgets and stats"),
                 body: Loc.s("Задайте місячний ліміт для категорії в «Бюджети», щоб бачити прогрес. На вкладці «Статистика» — діаграма витрат за місяць із розбивкою по категоріях.",
                             "Set a monthly limit for a category under Budgets to track progress. The Stats tab shows the month's spending as a donut with a per-category breakdown.")),
            Step(symbol: "square.and.arrow.down", color: 0xFF4A6FA5,
                 title: Loc.s("6. Імпорт виписки банку", "6. Import a bank statement"),
                 body: Loc.s("На вкладці «Операції» (або в «Налаштуваннях») натисніть значок імпорту й оберіть виписку monobank чи a-bank (CSV або PDF). Операції розпізнаються та категоризуються — перегляньте, відредагуйте й підтвердіть; уже наявні операції позначаються як дублікати.",
                             "On the Activity tab (or in Settings) tap the import icon and pick a monobank or a-bank statement (CSV or PDF). Transactions are parsed and categorised — review, edit and confirm; ones you already have are flagged as duplicates.")),
        ]
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Text(Loc.s("Застосунок починає з порожнього стану — жодних тестових даних. Ось як почати:",
                               "The app starts completely empty — no sample data. Here's how to get going:"))
                        .font(.subheadline).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    ForEach(steps) { step in
                        HStack(alignment: .top, spacing: 14) {
                            ZStack {
                                Circle().fill(Color(argb: step.color).opacity(0.16))
                                Image(systemName: step.symbol)
                                    .font(.system(size: 17, weight: .semibold))
                                    .foregroundStyle(Color(argb: step.color))
                            }
                            .frame(width: 40, height: 40)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(step.title).font(.headline)
                                Text(step.body)
                                    .font(.subheadline).foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }

                    Text(Loc.s("Усі дані зберігаються лише на цьому пристрої.",
                               "All data stays on this device only."))
                        .font(.footnote).foregroundStyle(.tertiary)
                        .padding(.top, 4)

                    if isOnboarding {
                        Button {
                            app.hasSeenInstructions = true
                            dismiss()
                        } label: {
                            Text(Loc.s("Почати", "Get started"))
                                .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 14)
                        }
                        .background(Color(argb: kSeedColorARGB),
                                    in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .foregroundStyle(.white)
                        .padding(.top, 8)
                    }
                }
                .padding(20)
            }
            .navigationTitle(Loc.s("Як це працює", "How it works"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if !isOnboarding {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(Loc.s("Готово", "Done")) { dismiss() }
                    }
                }
            }
        }
    }
}

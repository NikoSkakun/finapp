import SwiftUI

/// A single ring segment, expressed as a fraction of the whole (0…1).
private struct DonutSlice: Shape {
    let start: Double
    let end: Double
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2
        p.addArc(center: c, radius: r,
                 startAngle: .degrees(start * 360 - 90),
                 endAngle: .degrees(end * 360 - 90),
                 clockwise: false)
        return p
    }
}

struct StatsView: View {
    @EnvironmentObject var app: AppState

    private var breakdown: [(category: Category, total: Double)] {
        app.spendByCategory(in: app.selectedMonth)
    }
    private var total: Double { breakdown.reduce(0) { $0 + $1.total } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    MonthSwitcher(month: $app.selectedMonth)

                    if breakdown.isEmpty {
                        ContentUnavailableView(Loc.s("Цього місяця витрат немає", "Nothing spent this month"), systemImage: "chart.pie",
                            description: Text(Loc.s("Тут зʼявиться розбивка ваших витрат за категоріями.",
                                                    "Expenses you record will break down here.")))
                            .padding(.top, 40)
                    } else {
                        donut
                        legend
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 96)
            }
            .navigationTitle(Loc.s("Статистика", "Stats"))
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    NavigationLink { BudgetsView() } label: { Image(systemName: "target") }
                }
            }
        }
    }

    private var donut: some View {
        ZStack {
            ForEach(Array(slices().enumerated()), id: \.offset) { _, s in
                DonutSlice(start: s.start, end: s.end)
                    .stroke(Color(argb: s.color), style: StrokeStyle(lineWidth: 30, lineCap: .butt))
            }
            VStack(spacing: 2) {
                Text(Loc.s("Витрачено", "Spent")).font(.caption).foregroundStyle(.secondary)
                Text(Fmt.money(total, currency: app.primaryCurrency))
                    .font(.title3.weight(.bold)).monospacedDigit()
                    .minimumScaleFactor(0.6).lineLimit(1)
            }
            .padding(.horizontal, 40)
        }
        .frame(height: 220)
        .padding(.vertical, 8)
    }

    /// Consecutive ring segments with a small visual gap between them.
    private func slices() -> [(start: Double, end: Double, color: Int)] {
        guard total > 0 else { return [] }
        var out: [(Double, Double, Int)] = []
        var cursor = 0.0
        let gap = breakdown.count > 1 ? 0.006 : 0.0
        for item in breakdown {
            let frac = item.total / total
            out.append((cursor, max(cursor, cursor + frac - gap), item.category.color))
            cursor += frac
        }
        return out.map { (start: $0.0, end: $0.1, color: $0.2) }
    }

    private var legend: some View {
        VStack(spacing: 10) {
            ForEach(breakdown, id: \.category.id) { item in
                HStack(spacing: 12) {
                    ZStack {
                        Circle().fill(Color(argb: item.category.color).opacity(0.16))
                        Image(systemName: symbolFor(item.category.icon))
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Color(argb: item.category.color))
                    }
                    .frame(width: 34, height: 34)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.category.name).font(.subheadline)
                        // Share-of-total bar.
                        GeometryReader { g in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color(.tertiarySystemFill))
                                Capsule().fill(Color(argb: item.category.color))
                                    .frame(width: total > 0 ? g.size.width * item.total / total : 0)
                            }
                        }
                        .frame(height: 5)
                    }

                    VStack(alignment: .trailing, spacing: 2) {
                        Text(Fmt.money(item.total, currency: app.primaryCurrency))
                            .font(.callout.weight(.medium)).monospacedDigit()
                        Text(total > 0 ? "\(Int((item.total / total * 100).rounded()))%" : "0%")
                            .font(.caption2).foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(Color(.secondarySystemBackground)))
    }
}

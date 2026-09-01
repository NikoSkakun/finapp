import SwiftUI

/// Circular account "coin" — the draggable token on the Spend screen and the
/// avatar in lists.
struct AccountCoin: View {
    let account: Account
    var size: CGFloat = 56
    var body: some View {
        ZStack {
            Circle().fill(Color(argb: account.color).gradient)
            Image(systemName: symbolFor(account.icon))
                .font(.system(size: size * 0.38, weight: .semibold))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
        .shadow(color: Color(argb: account.color).opacity(0.35), radius: 6, y: 3)
    }
}

/// Rounded category tile with icon + name, tinted by the category colour.
struct CategoryTile: View {
    let category: Category
    var highlighted = false
    var body: some View {
        let color = Color(argb: category.color)
        VStack(spacing: 8) {
            ZStack {
                Circle().fill(color.opacity(highlighted ? 0.30 : 0.16))
                Image(systemName: symbolFor(category.icon))
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(color)
            }
            .frame(width: 46, height: 46)
            Text(category.name)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(highlighted ? color.opacity(0.16) : Color(.secondarySystemBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(highlighted ? color : .clear, lineWidth: 2)
        )
        .scaleEffect(highlighted ? 1.08 : 1)
        .animation(.snappy(duration: 0.15), value: highlighted)
    }
}

/// ‹ September 2026 › month stepper.
struct MonthSwitcher: View {
    @Binding var month: Date
    var body: some View {
        HStack {
            Button { month = month.previousMonth } label: {
                Image(systemName: "chevron.left").padding(8)
            }
            Spacer()
            Text(Fmt.month(month)).font(.headline)
            Spacer()
            Button { month = month.nextMonth } label: {
                Image(systemName: "chevron.right").padding(8)
            }
        }
        .buttonStyle(.plain)
        .foregroundStyle(.primary)
        .padding(.horizontal, 4)
    }
}

/// One ledger line: what it was, which account, and the signed amount.
struct TransactionRow: View {
    @EnvironmentObject var app: AppState
    let tx: Tx

    private var tint: Color {
        switch tx.type {
        case .expense: return Color(argb: app.category(tx.categoryId)?.color ?? 0xFFEF5C5C)
        case .income: return Color(argb: app.category(tx.categoryId)?.color ?? 0xFF34C28A)
        case .transfer: return Color(argb: kSeedColorARGB)
        }
    }

    private var symbol: String {
        switch tx.type {
        case .transfer: return "arrow.left.arrow.right"
        default: return symbolFor(app.category(tx.categoryId)?.icon ?? "circle")
        }
    }

    private var title: String {
        switch tx.type {
        case .transfer:
            let from = app.account(tx.accountId)?.name ?? "?"
            let to = app.account(tx.toAccountId)?.name ?? "?"
            return "\(from) → \(to)"
        default:
            return app.category(tx.categoryId)?.name ?? (tx.payee ?? tx.type.label)
        }
    }

    private var subtitle: String {
        var parts: [String] = []
        if tx.type != .transfer, let a = app.account(tx.accountId) { parts.append(a.name) }
        if let n = tx.note, !n.isEmpty { parts.append(n) }
        return parts.joined(separator: " · ")
    }

    private var amountText: String {
        let currency = app.account(tx.accountId)?.currency ?? "USD"
        switch tx.type {
        case .expense: return Fmt.money(-tx.amount, currency: currency, sign: true)
        case .income: return Fmt.money(tx.amount, currency: currency, sign: true)
        case .transfer: return Fmt.money(tx.amount, currency: currency)
        }
    }

    private var amountColor: Color {
        switch tx.type {
        case .expense: return .primary
        case .income: return Color(argb: 0xFF34C28A)
        case .transfer: return .secondary
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(tint.opacity(0.16))
                Image(systemName: symbol).font(.system(size: 15, weight: .semibold)).foregroundStyle(tint)
            }
            .frame(width: 38, height: 38)

            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.body).lineLimit(1)
                if !subtitle.isEmpty {
                    Text(subtitle).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            Text(amountText)
                .font(.callout.weight(.medium))
                .foregroundStyle(amountColor)
                .monospacedDigit()
        }
        .padding(.vertical, 2)
    }
}

/// Reusable icon + colour picker used by the account / category editors.
struct IconColorPicker: View {
    @Binding var icon: String
    @Binding var color: Int

    private let cols = [GridItem(.adaptive(minimum: 44), spacing: 10)]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Icon").font(.caption).foregroundStyle(.secondary)
            LazyVGrid(columns: cols, spacing: 10) {
                ForEach(availableIconTokens, id: \.self) { token in
                    Image(systemName: symbolFor(token))
                        .font(.system(size: 17, weight: .semibold))
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(icon == token ? Color(argb: color).opacity(0.22)
                                                                : Color(.tertiarySystemFill)))
                        .foregroundStyle(icon == token ? Color(argb: color) : .secondary)
                        .overlay(Circle().strokeBorder(icon == token ? Color(argb: color) : .clear, lineWidth: 2))
                        .onTapGesture { icon = token }
                }
            }
            Text("Colour").font(.caption).foregroundStyle(.secondary)
            LazyVGrid(columns: cols, spacing: 10) {
                ForEach(palette, id: \.self) { p in
                    Circle()
                        .fill(Color(argb: p))
                        .frame(width: 34, height: 34)
                        .overlay(Circle().strokeBorder(.primary, lineWidth: color == p ? 2 : 0))
                        .onTapGesture { color = p }
                }
            }
        }
    }
}

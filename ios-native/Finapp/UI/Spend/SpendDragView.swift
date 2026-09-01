import SwiftUI

// MARK: - Drop target plumbing

/// A registered drop target's frame in the Spend screen's coordinate space.
struct DropFrame: Equatable {
    let id: String
    let isAccount: Bool
    let rect: CGRect
}

struct DropFramesKey: PreferenceKey {
    static var defaultValue: [DropFrame] = []
    static func reduce(value: inout [DropFrame], nextValue: () -> [DropFrame]) {
        value += nextValue()
    }
}

extension View {
    /// Publish this view's frame so the Spend screen can hit-test drops onto it.
    func dropTarget(id: String, isAccount: Bool, space: String) -> some View {
        background(GeometryReader { g in
            Color.clear.preference(key: DropFramesKey.self,
                                   value: [DropFrame(id: id, isAccount: isAccount,
                                                     rect: g.frame(in: .named(space)))])
        })
    }
}

/// What a completed drag resolved to, pending an amount.
enum PendingDrop: Identifiable {
    case spend(Account, Category)
    case transfer(Account, Account)

    var id: String {
        switch self {
        case let .spend(a, c): return "s-\(a.id)-\(c.id)"
        case let .transfer(f, t): return "t-\(f.id)-\(t.id)"
        }
    }
}

// MARK: - Screen

/// Drag an account "coin" onto a category to record spending (or income, for an
/// income category); drop it on another account to transfer.
struct SpendDragView: View {
    @EnvironmentObject var app: AppState
    private static let space = "spend"

    @State private var frames: [DropFrame] = []
    @State private var dragging: Account?
    @State private var dragLocation: CGPoint = .zero
    @State private var hoveredId: String?
    @State private var pending: PendingDrop?

    var body: some View {
        NavigationStack {
            ZStack {
                VStack(spacing: 0) {
                    categoryArea
                    Divider()
                    accountStrip
                }
                // The coin under the finger.
                if let dragging {
                    AccountCoin(account: dragging, size: 64)
                        .scaleEffect(1.1)
                        .opacity(0.95)
                        .position(dragLocation)
                        .allowsHitTesting(false)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .coordinateSpace(name: Self.space)
            .onPreferenceChange(DropFramesKey.self) { frames = $0 }
            .navigationTitle(Loc.s("Витрати", "Spend"))
            .navigationBarTitleDisplayMode(.inline)
        }
        .sheet(item: $pending) { drop in
            AmountSheet(drop: drop) { amount, note in
                switch drop {
                case let .spend(account, category):
                    app.record(account: account, category: category, amount: amount, note: note)
                case let .transfer(from, to):
                    app.recordTransfer(from: from, to: to, amount: amount, note: note)
                }
                Haptics.impact(.light)
            }
        }
    }

    // MARK: Categories (drop targets)

    private var categoryArea: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if app.accounts.isEmpty || app.categories.isEmpty {
                    emptyHint
                } else {
                    Text(Loc.s("Затисніть монету рахунку внизу і перетягніть її на категорію.",
                               "Press and hold an account coin below, then drag it onto a category."))
                        .font(.footnote).foregroundStyle(.secondary)
                        .padding(.horizontal, 4)
                }
                group(Loc.s("Витрати", "Expense"), app.expenseCategories)
                group(Loc.s("Доходи", "Income"), app.incomeCategories)
            }
            .padding(.horizontal, 12)
            .padding(.top, 12)
            .padding(.bottom, 16)
        }
    }

    /// Shown until there is at least one account and one category to drag between.
    @ViewBuilder private var emptyHint: some View {
        let needAccount = app.accounts.isEmpty
        VStack(alignment: .leading, spacing: 8) {
            Label(needAccount ? Loc.s("Спочатку створіть рахунок", "Create an account first")
                              : Loc.s("Тепер додайте категорії", "Now add some categories"),
                  systemImage: needAccount ? "wallet.pass" : "square.grid.2x2")
                .font(.headline)
            Text(needAccount
                 ? Loc.s("Відкрийте вкладку «Рахунки» → + , щоб додати перший рахунок.",
                         "Open the Accounts tab → + to add your first account.")
                 : Loc.s("Відкрийте «Рахунки» → «Категорії», щоб додати категорії витрат і доходів.",
                         "Open Accounts → Categories to add expense and income categories."))
                .font(.subheadline).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(Color(argb: kSeedColorARGB).opacity(0.10)))
    }

    @ViewBuilder private func group(_ title: String, _ cats: [Category]) -> some View {
        if !cats.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text(title.uppercased())
                    .font(.system(size: 11, weight: .bold)).kerning(1.2)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 4)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
                    ForEach(cats) { c in
                        CategoryTile(category: c, highlighted: hoveredId == c.id)
                            .dropTarget(id: c.id, isAccount: false, space: Self.space)
                    }
                }
            }
        }
    }

    // MARK: Accounts (draggable + transfer targets)

    private var accountStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 14) {
                ForEach(app.accounts) { a in
                    accountCell(a)
                        .dropTarget(id: a.id, isAccount: true, space: Self.space)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .frame(height: 168)
        .background(Color(.secondarySystemBackground))
    }

    private func accountCell(_ a: Account) -> some View {
        let isSource = dragging?.id == a.id
        let isHovered = hoveredId == a.id
        return VStack(spacing: 6) {
            AccountCoin(account: a, size: 56)
                .opacity(isSource ? 0.25 : 1)
                .scaleEffect(isHovered ? 1.12 : 1)
                .overlay(
                    Circle().strokeBorder(Color(argb: kSeedColorARGB), lineWidth: isHovered ? 3 : 0)
                        .frame(width: 62, height: 62)
                )
            Text(a.name).font(.caption).lineLimit(1)
            Text(Fmt.compactMoney(app.balance(a.id), currency: a.currency))
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
        .frame(width: 84)
        .animation(.snappy(duration: 0.15), value: isHovered)
        .contentShape(Rectangle())
        // Press-then-drag: a plain swipe still scrolls the strip.
        .gesture(
            LongPressGesture(minimumDuration: 0.15)
                .sequenced(before: DragGesture(coordinateSpace: .named(Self.space)))
                .onChanged { value in
                    guard case let .second(_, drag?) = value else { return }
                    if dragging == nil {
                        dragging = a
                        Haptics.impact(.medium)
                    }
                    dragLocation = drag.location
                    let hit = target(at: drag.location)?.id
                    if hit != hoveredId {
                        hoveredId = hit
                        if hit != nil { Haptics.selection() }
                    }
                }
                .onEnded { _ in finishDrag() }
        )
    }

    // MARK: Drag resolution

    private func target(at p: CGPoint) -> DropFrame? {
        frames.first { $0.rect.contains(p) && $0.id != dragging?.id }
    }

    private func finishDrag() {
        defer { dragging = nil; hoveredId = nil }
        guard let from = dragging, let hit = hoveredId else { return }
        if let to = app.accounts.first(where: { $0.id == hit }) {
            guard to.id != from.id else { return }
            pending = .transfer(from, to)
        } else if let category = app.categories.first(where: { $0.id == hit }) {
            pending = .spend(from, category)
        }
    }
}

// MARK: - Amount entry

/// Bottom sheet asking for the amount (and an optional note) for a resolved drop.
struct AmountSheet: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    let drop: PendingDrop
    let onConfirm: (Double, String?) -> Void

    @State private var text = ""
    @State private var note = ""
    @FocusState private var focused: Bool

    private var title: String {
        switch drop {
        case let .spend(a, c): return c.kind == .expense ? Loc.s("Витрата з «\(a.name)»", "Spend from \(a.name)")
                                     : Loc.s("Дохід на «\(a.name)»", "Income to \(a.name)")
        case .transfer: return Loc.s("Переказ", "Transfer")
        }
    }
    private var subtitle: String {
        switch drop {
        case let .spend(_, c): return c.name
        case let .transfer(f, t): return "\(f.name) → \(t.name)"
        }
    }
    private var accent: Color {
        switch drop {
        case let .spend(_, c): return Color(argb: c.color)
        case .transfer: return Color(argb: kSeedColorARGB)
        }
    }
    private var amount: Double? {
        let v = Double(text.replacingOccurrences(of: ",", with: "."))
        return (v ?? 0) > 0 ? v : nil
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                VStack(spacing: 4) {
                    Text(title).font(.headline)
                    Text(subtitle).font(.subheadline).foregroundStyle(accent)
                }
                .padding(.top, 8)

                TextField("0", text: $text)
                    .font(.system(size: 44, weight: .semibold, design: .rounded))
                    .multilineTextAlignment(.center)
                    .keyboardType(.decimalPad)
                    .focused($focused)
                    .monospacedDigit()

                TextField(Loc.s("Нотатка (необовʼязково)", "Note (optional)"), text: $note)
                    .textFieldStyle(.roundedBorder)

                Button {
                    if let amount { onConfirm(amount, note.isEmpty ? nil : note); dismiss() }
                } label: {
                    Text(Loc.s("Зберегти", "Save")).font(.headline).frame(maxWidth: .infinity).padding(.vertical, 14)
                }
                .background(amount == nil ? Color.gray.opacity(0.3) : accent,
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .foregroundStyle(amount == nil ? Color.secondary : Color.white)
                .disabled(amount == nil)

                Spacer(minLength: 0)
            }
            .padding(20)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(Loc.s("Скасувати", "Cancel")) { dismiss() } }
            }
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.height(340)])
        .onAppear { focused = true }
    }
}

import SwiftUI

struct CategoriesView: View {
    @EnvironmentObject var app: AppState
    @State private var editing: Category?
    @State private var creatingKind: CategoryKind?

    var body: some View {
        List {
            section(Loc.s("Витрати", "Expense"), app.expenseCategories, kind: .expense)
            section(Loc.s("Доходи", "Income"), app.incomeCategories, kind: .income)
        }
        .navigationTitle(Loc.s("Категорії", "Categories"))
        .sheet(item: $editing) { CategoryEditor(category: $0) }
        .sheet(item: $creatingKind) { kind in
            CategoryEditor(category: Category(name: "", kind: kind, color: palette[0],
                                              icon: kind == .expense ? "cart" : "work"),
                           isNew: true)
        }
    }

    @ViewBuilder
    private func section(_ title: String, _ cats: [Category], kind: CategoryKind) -> some View {
        Section {
            ForEach(cats) { c in
                Button { editing = c } label: {
                    HStack(spacing: 12) {
                        ZStack {
                            Circle().fill(Color(argb: c.color).opacity(0.16))
                            Image(systemName: symbolFor(c.icon))
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(Color(argb: c.color))
                        }
                        .frame(width: 34, height: 34)
                        Text(c.name)
                        Spacer()
                    }
                }
                .buttonStyle(.plain)
                .swipeActions {
                    Button(role: .destructive) { app.deleteCategory(c.id) } label: {
                        Label(Loc.s("Видалити", "Delete"), systemImage: "trash")
                    }
                }
            }
            Button { creatingKind = kind } label: {
                Label(Loc.s("Додати категорію: \(title.lowercased())", "Add \(title.lowercased()) category"), systemImage: "plus")
            }
        } header: { Text(title) }
    }
}

struct CategoryEditor: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @State var category: Category
    var isNew = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(Loc.s("Назва", "Name"), text: $category.name)
                    Picker(Loc.s("Тип", "Kind"), selection: $category.kind) {
                        ForEach(CategoryKind.allCases) { k in Text(k.label).tag(k) }
                    }
                }
                Section { IconColorPicker(icon: $category.icon, color: $category.color) }
                if !isNew {
                    Section {
                        Button(Loc.s("Видалити категорію", "Delete category"), role: .destructive) {
                            app.deleteCategory(category.id); dismiss()
                        }
                    }
                }
            }
            .navigationTitle(isNew ? Loc.s("Нова категорія", "New category") : category.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(Loc.s("Скасувати", "Cancel")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(Loc.s("Зберегти", "Save")) {
                        if category.name.trimmingCharacters(in: .whitespaces).isEmpty { category.name = Loc.s("Категорія", "Category") }
                        app.saveCategory(category)
                        dismiss()
                    }
                }
            }
            .onAppear {
                if isNew {
                    category.sortOrder = (category.kind == .expense ? app.expenseCategories : app.incomeCategories).count
                }
            }
        }
    }
}

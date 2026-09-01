import SwiftUI

struct CategoriesView: View {
    @EnvironmentObject var app: AppState
    @State private var editing: Category?
    @State private var creatingKind: CategoryKind?

    var body: some View {
        List {
            section("Expense", app.expenseCategories, kind: .expense)
            section("Income", app.incomeCategories, kind: .income)
        }
        .navigationTitle("Categories")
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
                        Label("Delete", systemImage: "trash")
                    }
                }
            }
            Button { creatingKind = kind } label: {
                Label("Add \(title.lowercased()) category", systemImage: "plus")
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
                    TextField("Name", text: $category.name)
                    Picker("Kind", selection: $category.kind) {
                        ForEach(CategoryKind.allCases) { k in Text(k.label).tag(k) }
                    }
                }
                Section { IconColorPicker(icon: $category.icon, color: $category.color) }
                if !isNew {
                    Section {
                        Button("Delete category", role: .destructive) {
                            app.deleteCategory(category.id); dismiss()
                        }
                    }
                }
            }
            .navigationTitle(isNew ? "New category" : category.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if category.name.trimmingCharacters(in: .whitespaces).isEmpty { category.name = "Category" }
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

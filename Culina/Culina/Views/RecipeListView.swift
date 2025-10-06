import SwiftUI

struct RecipeListView: View {
    @EnvironmentObject var store: RecipeStore
    @EnvironmentObject var categoryStore: CategoryStore

    @AppStorage("recipeSortMode") private var recipeSortMode = "Alphabet"

    @State private var searchText = ""
    @State private var showingSettings = false

    // Auswahl & Teilen
    @State private var selectionMode = false
    @State private var selectedRecipes = Set<UUID>()
    @State private var shareURL: URL?
    @State private var showingShareSheet = false

    var groupedRecipes: [(category: String, recipes: [Recipe])] {
        let filtered = searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? store.recipes
            : store.recipes.filter { $0.title.localizedCaseInsensitiveContains(searchText) }

        switch recipeSortMode {
        case "Category":
            let grouped = Dictionary(grouping: filtered, by: { $0.category })
            return grouped
                .map { (category: $0.key, recipes: $0.value.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }) }
                .sorted { $0.category.localizedCaseInsensitiveCompare($1.category) == .orderedAscending }

        case "LastAdded":
            let sorted = filtered.sorted { $0.dateAdded > $1.dateAdded }
            return [("Neueste", sorted)]

        default:
            let sorted = filtered.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
            return [("Alle Rezepte", sorted)]
        }
    }

    var body: some View {
        NavigationView {
            List {
                ForEach(groupedRecipes, id: \.category) { section in
                    Section(header: Text(section.category)) {
                        ForEach(section.recipes) { recipe in
                            row(for: recipe)
                        }
                        .onDelete { offsets in
                            guard !selectionMode else { return }
                            deleteRecipe(in: section.recipes, at: offsets)
                        }
                    }
                }
            }
            .searchable(text: $searchText, prompt: "Rezept suchen...")
            .navigationTitle(selectionMode ? "\(selectedRecipes.count) ausgewählt" : "Rezepte")
            .toolbar {
                if selectionMode {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button("Abbrechen") { leaveSelectionMode() }
                    }
                    ToolbarItemGroup(placement: .navigationBarTrailing) {
                        Button {
                            shareSelected()
                        } label: {
                            Image(systemName: "square.and.arrow.up")
                        }.disabled(selectedRecipes.isEmpty)

                        Button {
                            deleteSelected()
                        } label: {
                            Image(systemName: "trash")
                        }.disabled(selectedRecipes.isEmpty)
                    }
                } else {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button(action: { showingSettings = true }) {
                            Image(systemName: "gear")
                        }
                    }
                }
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView()
                    .environmentObject(store)
                    .environmentObject(categoryStore)
            }
            .sheet(isPresented: $showingShareSheet, onDismiss: {
                shareURL = nil
            }) {
                if let url = shareURL {
                    ShareSheet(items: [url]) {
                        // nach Teilen wieder aus dem Auswahlmodus raus
                        leaveSelectionMode()
                    }
                } else {
                    Text("Nichts zu teilen").padding()
                }
            }
        }
    }

    // MARK: - Row

    @ViewBuilder
    private func row(for recipe: Recipe) -> some View {
        // Long-Press, um in Auswahlmodus zu gehen
        let longPress = LongPressGesture(minimumDuration: 0.45).onEnded { _ in
            if !selectionMode {
                selectionMode = true
                selectedRecipes.insert(recipe.id)
            }
        }

        // Der NavigationLink bleibt der Container. Im Auswahlmodus wird er deaktiviert,
        // und Taps toggeln stattdessen die Auswahl.
        NavigationLink(
            destination:
                RecipeDetailView(recipe: recipe)
                    .environmentObject(store)
                    .environmentObject(categoryStore)
        ) {
            HStack(spacing: 12) {
                if selectionMode {
                    Image(systemName: selectedRecipes.contains(recipe.id) ? "checkmark.circle.fill" : "circle")
                        .foregroundColor(.orange)
                }
                Text(recipe.title)
                    .lineLimit(1)
            }
            .contentShape(Rectangle()) // voller Zeilenbereich tappbar
        }
        .disabled(selectionMode) // Navigation aus, wenn wir selektieren
        .simultaneousGesture(longPress)
        .onTapGesture {
            if selectionMode {
                toggleSelection(for: recipe)
            }
            // wenn nicht im Auswahlmodus, übernimmt der NavigationLink den Tap
        }
    }

    // MARK: - Actions

    private func toggleSelection(for recipe: Recipe) {
        if selectedRecipes.contains(recipe.id) {
            selectedRecipes.remove(recipe.id)
        } else {
            selectedRecipes.insert(recipe.id)
        }
    }

    private func deleteRecipe(in sectionRecipes: [Recipe], at offsets: IndexSet) {
        for index in offsets {
            let recipe = sectionRecipes[index]
            store.delete(recipe: recipe)
        }
    }

    private func deleteSelected() {
        let toDelete = store.recipes.filter { selectedRecipes.contains($0.id) }
        for r in toDelete { store.delete(recipe: r) }
        leaveSelectionMode()
    }

    private func shareSelected() {
        let toShare = store.recipes.filter { selectedRecipes.contains($0.id) }
        guard let url = RecipeShareManager.export(recipes: toShare) else { return }
        shareURL = url
        showingShareSheet = true
    }

    private func leaveSelectionMode() {
        selectionMode = false
        selectedRecipes.removeAll()
    }
}

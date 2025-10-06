import SwiftUI

struct MealPickerView: View {
    @ObservedObject var store: RecipeStore
    @Binding var selectedMeal: UUID?

    /// Wenn true (Default) zeigt diese View einen Button, der ein internes Sheet öffnet.
    /// Wenn false, zeigt die View das Auswahl-UI direkt (ideal, wenn du die View selbst in einem Sheet präsentierst).
    var showsInternalSheet: Bool = true

    @State private var showingSheet = false
    @State private var searchText = ""

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Group {
            if showsInternalSheet {
                Button(action: { showingSheet = true }) {
                    labelView
                }
                .sheet(isPresented: $showingSheet) {
                    pickerContent
                }
            } else {
                // direkt das Auswahl-UI anzeigen (z.B. innerhalb eines bereits geöffneten Sheets)
                pickerContent
            }
        }
    }

    private var labelView: some View {
        Group {
            if let selectedID = selectedMeal,
               let recipe = store.recipes.first(where: { $0.id == selectedID }) {
                HStack(spacing: 8) {
                    Image(systemName: "fork.knife")
                    Text(recipe.title)
                        .lineLimit(1)
                }
                .padding(8)
                .background(Color.accentColor.opacity(0.9))
                .cornerRadius(8)
                .foregroundColor(.white)
            } else {
                Label("Rezept wählen", systemImage: "book")
                    .padding(8)
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
            }
        }
    }

    private var pickerContent: some View {
        NavigationView {
            VStack(spacing: 0) {
                TextField("Rezept suchen...", text: $searchText)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .padding(.horizontal)
                    .padding(.top)

                List(filteredRecipes) { recipe in
                    Button(action: {
                        selectedMeal = recipe.id
                        // schließe das interne Sheet oder das übergeordnete Sheet
                        if showsInternalSheet {
                            showingSheet = false
                        } else {
                            dismiss()
                        }
                    }) {
                        HStack {
                            Text(recipe.title)
                                .foregroundColor(.primary)
                            Spacer()
                            if selectedMeal == recipe.id {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.accentColor)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                }
            }
            .navigationTitle("Rezept wählen")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Schließen") {
                        if showsInternalSheet {
                            showingSheet = false
                        } else {
                            dismiss()
                        }
                    }
                }
            }
        }
    }

    private var filteredRecipes: [Recipe] {
        if searchText.isEmpty {
            return store.recipes
        } else {
            return store.recipes.filter {
                $0.title.localizedCaseInsensitiveContains(searchText)
            }
        }
    }
}

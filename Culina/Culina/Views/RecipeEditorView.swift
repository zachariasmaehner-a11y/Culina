import SwiftUI

struct RecipeEditorView: View {
    @EnvironmentObject var store: RecipeStore
    @Environment(\.dismiss) var dismiss

    @AppStorage("caloriesEnabled") private var caloriesEnabled: Bool = false

    @State var recipe: Recipe
    @State private var showingImagePicker = false
    @State private var selectedImage: UIImage? = nil

    private var isNew: Bool {
        !store.recipes.contains(where: { $0.id == recipe.id })
    }

    var body: some View {
        NavigationView {
            Form {
                titleSection
                categorySection
                ingredientsSection
                servingsSection
                ratingSection   // ⭐️ Sterne-Auswahl
                if caloriesEnabled { caloriesSection }
                notesSection
                cookingTimeSection
                imageSection
            }
            .navigationTitle(isNew ? "Neues Rezept" : "Rezept bearbeiten")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Speichern") {
                        if isNew {
                            store.add(recipe: recipe)
                        } else {
                            store.update(recipe: recipe)
                        }
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showingImagePicker) {
                ImagePicker(image: $selectedImage)
            }
            .onAppear {
                if let data = recipe.imageData, let ui = UIImage(data: data) {
                    selectedImage = ui
                }
            }
            .onChange(of: selectedImage) {
                if let ui = selectedImage {
                    recipe.imageData = ui.jpegData(compressionQuality: 0.8)
                } else {
                    recipe.imageData = nil
                }
            }
        }
    }

    // MARK: - Sections

    private var titleSection: some View {
        Section(header: Text("Titel")) {
            TextField("Rezepttitel", text: $recipe.title)
        }
    }

    private var categorySection: some View {
        Section(header: Text("Kategorie")) {
            TextField("Kategorie", text: $recipe.category)
        }
    }

    private var ingredientsSection: some View {
        Section(header: Text("Zutaten")) {
            ForEach(recipe.ingredients.indices, id: \.self) { index in
                HStack(spacing: 8) {
                    TextField("Menge", text: $recipe.ingredients[index].quantity)
                        .frame(width: 80)
                    TextField("Einheit", text: $recipe.ingredients[index].unit)
                        .frame(width: 80)
                    TextField("Name", text: $recipe.ingredients[index].name)
                    Spacer()
                    Button {
                        recipe.ingredients.remove(at: index)
                    } label: {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(BorderlessButtonStyle())
                }
                .padding(.vertical, 4)
            }
            Button("Zutat hinzufügen") {
                recipe.ingredients.append(Ingredient(quantity: "", unit: "", name: ""))
            }
        }
    }

    private var servingsSection: some View {
        Section(header: Text("Portionen")) {
            Stepper(value: $recipe.servings, in: 1...20) {
                Text("\(recipe.servings) Person(en)")
            }
        }
    }

    private var ratingSection: some View {
        Section(header: Text("Bewertung")) {
            HStack {
                Spacer()
                StarRatingView(rating: $recipe.rating)
                Spacer()
            }
        }
    }

    private var caloriesSection: some View {
        Section(header: Text("Kalorien pro 100g")) {
            TextField("z. B. 600", text: $recipe.calories)
                .keyboardType(.numberPad)
        }
    }

    private var notesSection: some View {
        Section(header: Text("Notizen")) {
            TextEditor(text: $recipe.notes)
                .frame(minHeight: 100)
        }
    }

    private var cookingTimeSection: some View {
        Section(header: Text("Kochdauer")) {
            Stepper("\(recipe.cookingTimeMinutes) Minuten",
                    value: $recipe.cookingTimeMinutes, in: 0...180)
        }
    }

    private var imageSection: some View {
        Section(header: Text("Bild")) {
            if let img = selectedImage {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFit()
                    .frame(height: 200)
                    .cornerRadius(8)
                HStack {
                    Button("Bild löschen") { selectedImage = nil }
                    Spacer()
                    Button("Bild auswählen") { showingImagePicker = true }
                }
            } else {
                Button("Bild auswählen") { showingImagePicker = true }
            }
        }
    }
}

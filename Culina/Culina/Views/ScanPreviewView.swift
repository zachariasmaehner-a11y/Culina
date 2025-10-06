import SwiftUI

struct ScanPreviewView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var workingRecipe: Recipe
    let onAccept: (Recipe) -> Void
    
    @AppStorage("caloriesEnabled") private var caloriesEnabled: Bool = false
    @State private var selectedImage: UIImage? = nil
    @State private var showingImagePicker = false
    
    init(parsed: ParsedRecipe, onAccept: @escaping (Recipe) -> Void) {
        self.onAccept = onAccept
        
        let ingredients = parsed.ingredients
        var recipe = Recipe(
            title: parsed.title?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
                ? parsed.title!
                : "Gescanntes Rezept",
            category: "Allgemein",
            ingredients: ingredients,
            notes: parsed.notes
        )
        
        if let servings = parsed.servings {
            recipe.servings = servings
        }
        if let time = parsed.cookingTimeMinutes {
            recipe.cookingTimeMinutes = time
        }
        if let kcal = parsed.calories {
            recipe.calories = kcal
        }
        
        _workingRecipe = State(initialValue: recipe)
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
            .navigationTitle("Scan-Vorschau")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Übernehmen") {
                        onAccept(workingRecipe)
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showingImagePicker) {
                ImagePicker(image: $selectedImage)
            }
            .onAppear {
                if let data = workingRecipe.imageData,
                   let ui = UIImage(data: data) {
                    selectedImage = ui
                }
            }
            .onChange(of: selectedImage) {
                if let ui = selectedImage {
                    workingRecipe.imageData = ui.jpegData(compressionQuality: 0.8)
                } else {
                    workingRecipe.imageData = nil
                }
            }
        }
    }
    
    // MARK: - Sections
    
    private var titleSection: some View {
        Section(header: Text("Titel")) {
            TextField("Rezepttitel", text: $workingRecipe.title)
        }
    }
    
    private var categorySection: some View {
        Section(header: Text("Kategorie")) {
            TextField("Kategorie", text: $workingRecipe.category)
        }
    }
    
    private var ingredientsSection: some View {
        Section(header: Text("Zutaten")) {
            ForEach(workingRecipe.ingredients.indices, id: \.self) { index in
                HStack(spacing: 8) {
                    TextField("Menge", text: $workingRecipe.ingredients[index].quantity)
                        .frame(width: 80)
                    TextField("Einheit", text: $workingRecipe.ingredients[index].unit)
                        .frame(width: 80)
                    TextField("Name", text: $workingRecipe.ingredients[index].name)
                    Spacer()
                    Button {
                        workingRecipe.ingredients.remove(at: index)
                    } label: {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(BorderlessButtonStyle())
                }
                .padding(.vertical, 4)
            }
            Button("Zutat hinzufügen") {
                workingRecipe.ingredients.append(Ingredient(quantity: "", unit: "", name: ""))
            }
        }
    }
    
    private var servingsSection: some View {
        Section(header: Text("Portionen")) {
            Stepper(value: $workingRecipe.servings, in: 1...20) {
                Text("\(workingRecipe.servings) Person(en)")
            }
        }
    }
    
    private var ratingSection: some View {
        Section(header: Text("Bewertung")) {
            StarRatingView(rating: $workingRecipe.rating)
        }
    }
    
    private var caloriesSection: some View {
        Section(header: Text("Kalorien pro 100g")) {
            TextField("z. B. 600", text: $workingRecipe.calories)
                .keyboardType(.numberPad)
        }
    }
    
    private var notesSection: some View {
        Section(header: Text("Notizen")) {
            TextEditor(text: $workingRecipe.notes)
                .frame(minHeight: 100)
        }
    }
    
    private var cookingTimeSection: some View {
        Section(header: Text("Kochdauer")) {
            Stepper("\(workingRecipe.cookingTimeMinutes) Minuten",
                    value: $workingRecipe.cookingTimeMinutes, in: 0...180)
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

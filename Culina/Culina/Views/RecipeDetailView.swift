import SwiftUI

struct RecipeDetailView: View {
    @EnvironmentObject var store: RecipeStore

    let recipe: Recipe
    @State private var showingEditor = false
    @AppStorage("caloriesEnabled") private var caloriesEnabled: Bool = false

    var body: some View {
        ScrollView {
            VStack(alignment: .center, spacing: 12) {
                // MARK: Bild
                if let data = recipe.imageData,
                   let ui = UIImage(data: data) {
                    Image(uiImage: ui)
                        .resizable()
                        .scaledToFit()
                        .cornerRadius(8)
                }

                // MARK: Bewertung (Sterne, zentriert)
                if recipe.rating > 0 {
                    HStack(spacing: 2) {
                        ForEach(1...5, id: \.self) { i in
                            Image(systemName: i <= recipe.rating ? "star.fill" : "star")
                                .foregroundColor(.yellow)
                                .font(.title2)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }

                // MARK: Titel
                Text(recipe.title)
                    .font(.largeTitle)
                    .bold()
                    .multilineTextAlignment(.center)

                // MARK: Kalorien
                if caloriesEnabled && !recipe.calories.trimmingCharacters(in: .whitespaces).isEmpty {
                    HStack {
                        Text("Kalorien:")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Text("\(recipe.calories) kcal")
                            .font(.subheadline)
                        Text("/ 100g")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 4)
                }
                
                // MARK: Zutaten-Box
                if !recipe.ingredients.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Zutaten")
                            .font(.headline)
                        ForEach(recipe.ingredients) { ing in
                            HStack(spacing: 8) {
                                Text(ing.quantity)
                                    .frame(width: 50, alignment: .trailing)
                                Text(ing.unit)
                                    .frame(width: 60, alignment: .leading)
                                Text(ing.name)
                                Spacer()
                            }
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
                }

                // MARK: Notizen-Box
                if !recipe.notes.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Notizen")
                            .font(.headline)
                        Text(recipe.notes)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
                }

                // MARK: Bearbeiten-Link
                HStack {
                    Spacer()
                    Button("Bearbeiten") {
                        showingEditor = true
                    }
                    .font(.subheadline)
                    .buttonStyle(PlainButtonStyle())
                    .foregroundColor(.blue)
                    Spacer()
                }
                .padding(.top, 8)
                .padding(.bottom, 20)
            }
            .padding(16)
        }
        .navigationTitle(recipe.title)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingEditor) {
            RecipeEditorView(recipe: recipe)
                .environmentObject(store)
        }
    }
}

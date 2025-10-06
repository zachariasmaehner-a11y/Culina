import SwiftUI

struct IngredientSection: Identifiable {
    let id: String
    let items: [Ingredient]
}

struct SummaryViewContainer: View {
    @EnvironmentObject var recipeStore: RecipeStore
    @EnvironmentObject var planStore: PlanStore
    @EnvironmentObject var summaryStore: SummaryStore

    @State private var showingAlert = false
    @State private var alertMessage = ""

    private var sections: [IngredientSection] {
        [IngredientSection(id: "Einkaufsliste", items: summaryStore.items)]
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                List {
                    ForEach(sections) { section in
                        Section(header: Text(section.id)) {
                            ForEach(section.items) { ing in
                                HStack {
                                    Text(ing.quantity).frame(width: 60, alignment: .trailing)
                                    Text(ing.unit).frame(width: 60, alignment: .leading)
                                    Text(ing.name)
                                }
                            }
                        }
                    }
                }
                .listStyle(InsetGroupedListStyle())

                VStack(spacing: 12) {
                    Button("Zusammenfassen", action: summarize)
                        .buttonStyle(PrimaryActionStyle(color: .yellow, foreground: .black))
                    Button("In Erinnerungen speichern", action: saveReminders)
                        .buttonStyle(PrimaryActionStyle(color: .red, foreground: .white))
                }
                .padding()
                .background(Color(.systemBackground).shadow(radius: 5))
            }
            .navigationTitle("Einkaufsliste")
            .alert("Erinnerungen", isPresented: $showingAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(alertMessage)
            }
        }
    }

    private func summarize() {
        let recipesWithMultiplier: [(recipe: Recipe, multiplier: Double)] = planStore.weeklyPlan.days.flatMap { day in
            day.recipeSlots.compactMap { slot in
                guard let recipeID = slot.recipeID,
                      let recipe = recipeStore.recipes.first(where: { $0.id == recipeID }) else {
                    return nil
                }
                let multiplier = day.numberOfPersons > 0 && recipe.servings > 0
                    ? Double(day.numberOfPersons) / Double(recipe.servings)
                    : 1.0
                return (recipe, multiplier)
            }
        }

        let aggregated = Aggregator().aggregatedIngredients(from: recipesWithMultiplier)
        summaryStore.items = aggregated
        showingAlert = false
    }

    private func saveReminders() {
        ReminderManager.shared.addReminders(for: summaryStore.items) { result in
            switch result {
            case .success:
                alertMessage = "Erinnerungen wurden erfolgreich erstellt."
            case .failure(let error):
                alertMessage = "Fehler: \(error.localizedDescription)"
            }
            showingAlert = true
        }
    }
}

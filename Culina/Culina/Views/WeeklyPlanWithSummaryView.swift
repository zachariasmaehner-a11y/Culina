import SwiftUI

struct WeeklyPlanWithSummaryView: View {
    @EnvironmentObject var recipeStore: RecipeStore
    @EnvironmentObject var planStore: PlanStore
    @EnvironmentObject var summaryStore: SummaryStore

    @State private var showingSummary = false
    @State private var alertMessage = ""
    @State private var showingAlert = false

    /// Enthält die ausgewählten Rezepte mit Multiplikator (Anzahl Personen)
    private var recipesWithMultiplier: [(recipe: Recipe, multiplier: Double)] {
        planStore.weeklyPlan.days.flatMap { day in
            day.recipeSlots.compactMap { slot in
                guard let recipeID = slot.recipeID,
                      let recipe = recipeStore.recipes.first(where: { $0.id == recipeID }) else {
                    return nil
                }
                return (recipe: recipe, multiplier: Double(day.numberOfPersons))
            }
        }
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Tage anzeigen
                    ForEach(planStore.weeklyPlan.days.indices, id: \.self) { dayIndex in
                        DaySectionView(dayIndex: dayIndex)
                            .environmentObject(recipeStore)
                            .environmentObject(planStore)
                    }

                    // Zusammenfassen-Button
                    Button(action: {
                        showingSummary = true
                    }) {
                        HStack {
                            Image(systemName: "cart")
                            Text("Zusammenfassen")
                                .fontWeight(.bold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.yellow)
                        .foregroundColor(.black)
                        .cornerRadius(12)
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical)
            }
            .navigationTitle("Wochenplan")
            .sheet(isPresented: $showingSummary) {
                SummarySheetView(
                    recipesWithMultiplier: recipesWithMultiplier,
                    onSaveReminders: saveReminders
                )
            }
            .alert("Erinnerungen", isPresented: $showingAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(alertMessage)
            }
        }
    }

    private func saveReminders() {
        let items = Aggregator().aggregatedIngredients(from: recipesWithMultiplier)
        ReminderManager.shared.addReminders(for: items) { result in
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

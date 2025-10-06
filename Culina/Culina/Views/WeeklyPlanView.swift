import SwiftUI

struct WeeklyPlanView: View {
    @EnvironmentObject var recipeStore: RecipeStore
    @EnvironmentObject var planStore: PlanStore
    @EnvironmentObject var summaryStore: SummaryStore

    let onShowSummarySheet: () -> Void

    var body: some View {
        WeeklyPlanContentView(onShowSummary: {
            // Rezepte + Personen-Multiplikator vorbereiten
            let recipesWithServings: [(recipe: Recipe, multiplier: Double)] = planStore.weeklyPlan.days.flatMap { day in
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

            summaryStore.items = Aggregator().aggregatedIngredients(from: recipesWithServings)
            onShowSummarySheet()
        })
        .navigationTitle("Wochenplan")
        .navigationBarTitleDisplayMode(.large)
    }
}

struct WeeklyPlanContentView: View {
    @EnvironmentObject var recipeStore: RecipeStore
    @EnvironmentObject var planStore: PlanStore
    let onShowSummary: () -> Void
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        List {
            Section {
                ForEach(planStore.weeklyPlan.days.indices, id: \.self) { idx in
                    DaySectionView(dayIndex: idx)
                        .environmentObject(recipeStore)
                        .environmentObject(planStore)
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                        .padding(.vertical, 2)
                }
                .onDelete(perform: deleteDay)
            }

            Section {
                Button(action: addNextDay) {
                    Label("Neuen Tag hinzufügen", systemImage: "plus.circle.fill")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.green.opacity(0.2)))
                        .foregroundColor(.green)
                        .cornerRadius(12)
                }
                .listRowBackground(Color.clear)

                Button(action: onShowSummary) {
                    Label("Zusammenfassen", systemImage: "cart.fill")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.orange.opacity(0.2)))
                        .foregroundColor(.orange)
                        .cornerRadius(12)
                }
                .listRowBackground(Color.clear)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Color(.systemBackground))
    }

    private func deleteDay(at offsets: IndexSet) {
        planStore.weeklyPlan.days.remove(atOffsets: offsets)
        planStore.save()
    }

    private func addNextDay() {
        let existing = planStore.weeklyPlan.days.map { $0.date }
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let next = existing.contains(where: { cal.isDate($0, inSameDayAs: today) }) ? (existing.max()!.addingTimeInterval(86400)) : today
        planStore.weeklyPlan.days.append(DayPlan(date: next))
        planStore.save()
    }
}

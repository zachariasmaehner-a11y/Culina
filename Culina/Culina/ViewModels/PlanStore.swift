import Foundation

class PlanStore: ObservableObject {
    @Published var weeklyPlan = WeeklyPlan()
    private let filename = "plan.json"

    init() {
        load()
    }

    func load() {
        if let loaded: WeeklyPlan = JSONManager.load(filename, as: WeeklyPlan.self) {
            if loaded.days.allSatisfy({ $0.date == Date.distantPast }) {
                weeklyPlan = WeeklyPlan()
            } else {
                weeklyPlan = loaded
            }
        }
    }

    func save() {
        JSONManager.save(weeklyPlan, to: filename)
        objectWillChange.send()
    }

    func removeRecipe(at recipeIndex: Int, inDay dayIndex: Int) {
        guard weeklyPlan.days.indices.contains(dayIndex),
              weeklyPlan.days[dayIndex].recipeSlots.indices.contains(recipeIndex) else {
            return
        }
        weeklyPlan.days[dayIndex].recipeSlots.remove(at: recipeIndex)
        save()
    }
}

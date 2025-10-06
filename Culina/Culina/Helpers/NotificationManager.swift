import Foundation
import UserNotifications

enum NotificationError: Error {
    case notAuthorized
}

final class NotificationManager {
    static let shared = NotificationManager()

    // MARK: - Berechtigung anfragen
    func requestAuthorization() async throws {
        let center = UNUserNotificationCenter.current()
        let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
        if !granted {
            throw NotificationError.notAuthorized
        }
    }

    // MARK: - Tägliche Übersicht
    func scheduleDailyOverview(planStore: PlanStore,
                               recipeStore: RecipeStore,
                               overviewTime: Int) async throws {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["daily-overview"]) // kein await nötig

        let content = UNMutableNotificationContent()
        content.title = "Heutige Rezepte"
        content.body = todaysRecipeList(planStore: planStore, recipeStore: recipeStore)
        content.sound = .default

        let trigger = UNCalendarNotificationTrigger(
            dateMatching: Self.dateComponents(from: overviewTime),
            repeats: true
        )
        let request = UNNotificationRequest(identifier: "daily-overview", content: content, trigger: trigger)
        try await center.add(request)
    }

    // MARK: - Einzelne Mahlzeit-Erinnerungen
    func scheduleMealReminders(planStore: PlanStore,
                               recipeStore: RecipeStore,
                               breakfastTime: Int,
                               lunchTime: Int,
                               dinnerTime: Int) async throws {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["meal-0", "meal-1", "meal-2"]) // kein await nötig

        let meals = [
            (label: "Frühstück", time: breakfastTime, type: MealType.breakfast),
            (label: "Mittagessen", time: lunchTime, type: MealType.lunch),
            (label: "Abendessen", time: dinnerTime, type: MealType.dinner)
        ]

        let today = Calendar.current.startOfDay(for: Date())

        guard let todayPlan = planStore.weeklyPlan.days.first(where: {
            Calendar.current.isDate($0.date, inSameDayAs: today)
        }) else {
            return
        }

        for (index, meal) in meals.enumerated() {
            guard let slot = todayPlan.recipeSlots.first(where: { $0.mealType == meal.type }),
                  let recipeID = slot.recipeID,
                  let recipe = recipeStore.recipes.first(where: { $0.id == recipeID }) else {
                continue
            }

            let prepMinutes = recipe.cookingTimeMinutes // sollte Int sein, nicht optional
            let notifyTime = max(0, meal.time - prepMinutes)

            let content = UNMutableNotificationContent()
            content.title = "Zeit zum Kochen für \(meal.label)"
            content.body = "🧑‍🍳 \(recipe.title)"
            content.sound = .default

            let trigger = UNCalendarNotificationTrigger(
                dateMatching: Self.dateComponents(from: notifyTime),
                repeats: true
            )

            let request = UNNotificationRequest(
                identifier: "meal-\(index)",
                content: content,
                trigger: trigger
            )

            try await center.add(request)
        }
    }

    // MARK: - Helpers
    private func todaysRecipeList(planStore: PlanStore, recipeStore: RecipeStore) -> String {
        let recipes = recipesForToday(planStore: planStore, recipeStore: recipeStore)
        return recipes.isEmpty
            ? "Du hast heute nichts geplant."
            : recipes.map(\.title).joined(separator: ", ")
    }

    private func recipesForToday(planStore: PlanStore, recipeStore: RecipeStore) -> [Recipe] {
        let today = Calendar.current.startOfDay(for: Date())

        guard let todayPlan = planStore.weeklyPlan.days.first(where: {
            Calendar.current.isDate($0.date, inSameDayAs: today)
        }) else {
            return []
        }

        return todayPlan.recipeSlots.compactMap { slot in
            guard let recipeID = slot.recipeID else { return nil }
            return recipeStore.recipes.first(where: { $0.id == recipeID })
        }
    }

    static func dateComponents(from minutes: Int) -> DateComponents {
        DateComponents(hour: minutes / 60, minute: minutes % 60)
    }
}

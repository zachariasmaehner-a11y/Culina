import Foundation
import SwiftUI

// MARK: - MealType

enum MealType: String, Codable, CaseIterable, Identifiable {
    case breakfast
    case lunch
    case dinner

    var id: String { rawValue }
}

// Erweiterung für Anzeige, Farbe und Umschalten
extension MealType {
    var next: MealType {
        switch self {
        case .breakfast: return .lunch
        case .lunch: return .dinner
        case .dinner: return .breakfast
        }
    }

    var color: Color {
        switch self {
        case .breakfast: return Color.yellow
        case .lunch: return Color.orange
        case .dinner: return Color.purple
        }
    }

    var displayName: String {
        switch self {
        case .breakfast: return "Frühstück"
        case .lunch: return "Mittagessen"
        case .dinner: return "Abendessen"
        }
    }
}

// MARK: - RecipeSlot

struct RecipeSlot: Codable, Equatable, Identifiable {
    var id = UUID()
    var recipeID: UUID?
    var mealType: MealType = .lunch
}

// MARK: - DayPlan

struct DayPlan: Codable, Equatable, Identifiable {
    var id = UUID()
    var date: Date = Date()
    var recipeSlots: [RecipeSlot] = []
    var numberOfPersons: Int = 1
}

// MARK: - WeeklyPlan

struct WeeklyPlan: Codable, Equatable {
    var days: [DayPlan]

    init() {
        let today = Calendar.current.startOfDay(for: Date())
        days = (0..<3).map { offset in
            DayPlan(date: Calendar.current.date(byAdding: .day, value: offset, to: today) ?? today)
        }
    }
}

import Foundation

struct Recipe: Identifiable, Codable {
    var id = UUID()
    var title: String
    var category: String  // z.B. "Hauptmahlzeit", "Dessert"
    var ingredients: [Ingredient]
    var calories: String = ""   // Kalorien als Text
    var notes: String = ""
    var rating: Int = 0         // NEU: Bewertung in Sternen (0 = keine Bewertung)
    var imageData: Data? = nil
    var servings: Int = 1       // Anzahl Personen
    var cookingTimeMinutes: Int = 30 // Default 30 Minuten
    var dateAdded: Date = Date() // NEU: für "Zuletzt hinzugefügt"

    init(id: UUID = UUID(),
         title: String,
         category: String,
         ingredients: [Ingredient] = [],
         calories: String = "",
         notes: String = "",
         rating: Int = 0,
         imageData: Data? = nil,
         servings: Int = 1,
         cookingTimeMinutes: Int = 30,
         dateAdded: Date = Date()) {
        self.id = id
        self.title = title
        self.category = category
        self.ingredients = ingredients
        self.calories = calories
        self.notes = notes
        self.rating = rating         // Wert übernehmen
        self.imageData = imageData
        self.servings = servings
        self.cookingTimeMinutes = cookingTimeMinutes
        self.dateAdded = dateAdded
    }
}

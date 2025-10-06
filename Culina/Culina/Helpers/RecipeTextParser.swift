import Foundation

struct ParsedRecipe {
    var title: String?
    var ingredients: [Ingredient]
    var notes: String
    var servings: Int?
    var cookingTimeMinutes: Int?
    var calories: String?
}

enum RecipeTextParser {
    
    static func parseRecipeText(_ text: String) -> ParsedRecipe {
        let lines = text
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        
        let units: [String] = [
            "g", "gramm", "kg",
            "ml", "milliliter", "l", "liter",
            "el", "esslöffel", "tl", "teelöffel",
            "stück", "prise", "prisen", "tasse", "scheibe", "scheiben",
            "packung", "päckchen", "bund", "schuss", "dose", "becher"
        ]
        
        // Meta-Daten-Erkennung
        var servings: Int? = nil
        var cookingTimeMinutes: Int? = nil
        var calories: String? = nil
        
        // Zutaten-Erkennung
        var ingredients: [Ingredient] = []
        var notesLines: [String] = []
        var inIngredientsSection = true
        
        let title = lines.first
        
        // Regex für Zutatenzeilen (Menge + Einheit optional + Rest)
        // Erfasst auch Bruchzahlen wie 1/2, ½, ¼ sowie Spannen wie 1-2
        let quantityPattern = #"(\d+(?:[.,]\d+)?(?:\s*-\s*\d+)?|[½¼¾⅓⅔]|\d+\/\d+)"#
        let unitPattern = "([a-zA-ZäöüÄÖÜß]+)"
        let ingredientRegex = try! NSRegularExpression(
            pattern: #"^\s*\#(quantityPattern)\s*\#(unitPattern)?\s*(.+)$"#,
            options: [.caseInsensitive]
        )
        
        for line in lines.dropFirst() {
            let lowerLine = line.lowercased()
            
            // Meta-Daten suchen
            if servings == nil, let match = lowerLine.range(of: #"(\d+)\s*(personen|portionen|pers\.)"#, options: .regularExpression) {
                if let number = Int(lowerLine[match].components(separatedBy: CharacterSet.decimalDigits.inverted).joined()) {
                    servings = number
                }
            }
            if cookingTimeMinutes == nil, let match = lowerLine.range(of: #"(\d+)\s*(min|minute|minuten)"#, options: .regularExpression) {
                cookingTimeMinutes = Int(lowerLine[match].components(separatedBy: CharacterSet.decimalDigits.inverted).joined())
            }
            if cookingTimeMinutes == nil, let match = lowerLine.range(of: #"(\d+)\s*(h|std|stunde|stunden)"#, options: .regularExpression) {
                if let hours = Int(lowerLine[match].components(separatedBy: CharacterSet.decimalDigits.inverted).joined()) {
                    cookingTimeMinutes = hours * 60
                }
            }
            if calories == nil, lowerLine.contains("kcal") || lowerLine.contains("kalorien") {
                calories = line
            }
            
            // Zutaten-Parsing
            if inIngredientsSection {
                // Linie ohne Listenzeichen wie "-", "*", "•" am Anfang
                let cleanLine = line.replacingOccurrences(of: #"^[\-\*\•]\s*"#, with: "", options: .regularExpression)
                
                if let match = ingredientRegex.firstMatch(in: cleanLine, options: [], range: NSRange(location: 0, length: cleanLine.utf16.count)) {
                    
                    var quantity = match.string(from: cleanLine, at: 1) ?? ""
                    var unitCandidate = match.string(from: cleanLine, at: 2) ?? ""
                    var namePart = match.string(from: cleanLine, at: 3) ?? ""
                    
                    // Einheit robust erkennen
                    if !unitCandidate.isEmpty && !units.contains(unitCandidate.lowercased()) {
                        // Falls die Einheit eigentlich schon Teil des Namens ist
                        namePart = unitCandidate + " " + namePart
                        unitCandidate = ""
                    }
                    
                    // Ergebnis speichern
                    ingredients.append(Ingredient(
                        quantity: quantity.trimmingCharacters(in: .whitespaces),
                        unit: unitCandidate.trimmingCharacters(in: .whitespaces),
                        name: namePart.trimmingCharacters(in: .whitespaces)
                    ))
                    continue
                }
                else if units.contains(where: { lowerLine.contains($0) }) {
                    ingredients.append(Ingredient(quantity: "", unit: "", name: cleanLine))
                    continue
                }
                
                // Falls keine Zutat → ab hier Notizen/Zubereitung
                inIngredientsSection = false
            }
            
            notesLines.append(line)
        }
        
        // Fallback: Zutaten raten
        if ingredients.isEmpty {
            let guessed = guessIngredients(from: notesLines.joined(separator: "\n"))
            if !guessed.isEmpty {
                ingredients = guessed
                notesLines.removeAll { noteLine in
                    guessed.contains { $0.name == noteLine }
                }
            }
        }
        
        return ParsedRecipe(
            title: title,
            ingredients: ingredients,
            notes: notesLines.joined(separator: "\n"),
            servings: servings,
            cookingTimeMinutes: cookingTimeMinutes,
            calories: calories
        )
    }
    
    static func guessIngredients(from text: String) -> [Ingredient] {
        let lines = text
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        
        let units: [String] = [
            "g", "gramm", "kg",
            "ml", "milliliter", "l", "liter",
            "el", "esslöffel", "tl", "teelöffel",
            "stück", "prise", "prisen", "tasse", "scheibe", "scheiben",
            "packung", "päckchen", "bund", "schuss", "dose", "becher"
        ]
        
        var guessedIngredients: [Ingredient] = []
        
        for line in lines {
            let cleanLine = line.replacingOccurrences(of: #"^[\-\*\•]\s*"#, with: "", options: .regularExpression)
            let parts = cleanLine.split(separator: " ", maxSplits: 2, omittingEmptySubsequences: true)
            if parts.count >= 2 {
                let first = String(parts[0])
                let second = String(parts[1]).lowercased()
                
                if Double(first.replacingOccurrences(of: ",", with: ".")) != nil || ["½", "¼", "¾"].contains(first) || first.contains("/") {
                    let unit = units.contains(second) ? second : ""
                    let name = parts.count == 3 ? String(parts[2]) : (unit.isEmpty ? second : "")
                    guessedIngredients.append(Ingredient(quantity: first, unit: unit, name: name))
                    continue
                }
            }
            guessedIngredients.append(Ingredient(quantity: "", unit: "", name: cleanLine))
        }
        
        return guessedIngredients
    }
}

private extension NSTextCheckingResult {
    func string(from string: String, at index: Int) -> String? {
        guard index < numberOfRanges else { return nil }
        let range = range(at: index)
        guard range.location != NSNotFound,
              let swiftRange = Range(range, in: string) else { return nil }
        return String(string[swiftRange])
    }
}

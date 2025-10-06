import Foundation

class Aggregator {
    func aggregatedIngredients(from recipesWithMultiplier: [(recipe: Recipe, multiplier: Double)]) -> [Ingredient] {
        let allIngredients: [Ingredient] = recipesWithMultiplier.flatMap { pair in
            let (recipe, multiplier) = pair
            return recipe.ingredients.map { ing in
                if let qty = Double(ing.quantity.replacingOccurrences(of: ",", with: ".")) {
                    let scaledQty = qty * multiplier
                    return Ingredient(
                        quantity: String(format: "%.2f", scaledQty),
                        unit: ing.unit,
                        name: ing.name
                    )
                } else {
                    // nicht numerisch → unverändert übernehmen
                    return Ingredient(
                        quantity: ing.quantity,
                        unit: ing.unit,
                        name: ing.name
                    )
                }
            }
        }

        // Aggregation nur für numerische Mengen
        var temp: [String: (name: String, total: Double, unit: String)] = [:]
        var nonNumeric: [Ingredient] = []

        for ing in allIngredients {
            if let qty = Double(ing.quantity.replacingOccurrences(of: ",", with: ".")) {
                let nameKey = ing.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                let unitKey = ing.unit.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                let key = "\(nameKey)|\(unitKey)"

                if var existing = temp[key] {
                    existing.total += qty
                    temp[key] = existing
                } else {
                    temp[key] = (name: ing.name, total: qty, unit: ing.unit)
                }
            } else {
                nonNumeric.append(ing) // "Etwas", "Prise", "ca. ..." etc.
            }
        }

        var result: [Ingredient] = temp.values.map { item in
            let quantityString: String
            if item.total.truncatingRemainder(dividingBy: 1) == 0 {
                quantityString = String(Int(item.total))
            } else {
                quantityString = String(format: "%.2f", item.total)
            }

            return Ingredient(
                quantity: quantityString,
                unit: item.unit,
                name: item.name
            )
        }

        result.append(contentsOf: nonNumeric)
        result.sort { $0.name.lowercased() < $1.name.lowercased() }
        return result
    }
}

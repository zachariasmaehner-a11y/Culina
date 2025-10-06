import Foundation
import UniformTypeIdentifiers

struct RecipeSharePackage: Codable {
    let app: String
    let version: Int
    let exportedAt: Date
    let recipes: [Recipe]
}

enum RecipeShareManager {
    static let fileExtension = "wkrecipe"
    static let utiIdentifier = "app.weekpeak.recipe"

    static func export(recipes: [Recipe]) -> URL? {
        guard !recipes.isEmpty else { return nil }
        let pkg = RecipeSharePackage(app: "WeekPeak", version: 1, exportedAt: Date(), recipes: recipes)
        let filename = "WeekPeak_Recipes_\(Int(Date().timeIntervalSince1970)).\(fileExtension)"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(filename)

        do {
            let data = try JSONEncoder().encode(pkg)
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            print("⚠️ Export fehlgeschlagen: \(error)")
            return nil
        }
    }

    @discardableResult
    static func `import`(from url: URL, into store: RecipeStore) -> (imported: Int, skipped: Int) {
        do {
            let data = try Data(contentsOf: url)
            let decoded = try decodeFlexible(data: data)
            let sanitized = reassignIDs(decoded)
            var imported = 0
            for r in sanitized {
                store.add(recipe: r)
                imported += 1
            }
            return (imported, 0)
        } catch {
            print("⚠️ Import fehlgeschlagen: \(error)")
            return (0, 0)
        }
    }

    private static func decodeFlexible(data: Data) throws -> [Recipe] {
        let dec = JSONDecoder()
        if let pkg = try? dec.decode(RecipeSharePackage.self, from: data) {
            return pkg.recipes
        }
        if let arr = try? dec.decode([Recipe].self, from: data) {
            return arr
        }
        if let one = try? dec.decode(Recipe.self, from: data) {
            return [one]
        }
        throw NSError(domain: "WeekPeak", code: -1, userInfo: [NSLocalizedDescriptionKey: "Unbekanntes Rezeptformat"])
    }

    private static func reassignIDs(_ recipes: [Recipe]) -> [Recipe] {
        recipes.map { old in
            var r = old
            r.id = UUID()
            return r
        }
    }
}

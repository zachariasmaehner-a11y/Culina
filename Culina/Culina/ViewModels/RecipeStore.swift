import Foundation
import CloudKit
import SwiftUI

class RecipeStore: ObservableObject {
    @Published var recipes: [Recipe] = [] {
        didSet {
            if !iCloudSyncEnabled {
                save() // Nur lokal speichern, wenn iCloud aus ist
            }
        }
    }
    
    private let filename = "recipes.json"
    @AppStorage("iCloudSyncEnabled") private var iCloudSyncEnabled = false
    
    init() {
        load()
    }
    
    // MARK: - Laden
    func load() {
        if iCloudSyncEnabled {
            CloudKitManager.shared.fetchAll { result in
                switch result {
                case .success(let fetched):
                    DispatchQueue.main.async {
                        self.recipes = fetched
                    }
                case .failure(let error):
                    print("❌ Fehler beim Laden aus iCloud: \(error)")
                }
            }
        } else {
            if let loaded: [Recipe] = JSONManager.load(filename, as: [Recipe].self) {
                recipes = loaded
            } else {
                recipes = []
            }
        }
    }
    
    // MARK: - Hinzufügen
    func add(recipe: Recipe) {
        var newRecipe = recipe
        newRecipe.dateAdded = Date()
        
        if iCloudSyncEnabled {
            CloudKitManager.shared.save(newRecipe) { result in
                switch result {
                case .success(let saved):
                    DispatchQueue.main.async {
                        self.recipes.append(saved)
                    }
                case .failure(let error):
                    print("❌ Fehler beim Speichern in iCloud: \(error)")
                }
            }
        } else {
            recipes.append(newRecipe)
        }
    }
    
    // MARK: - Aktualisieren
    func update(recipe: Recipe) {
        guard let index = recipes.firstIndex(where: { $0.id == recipe.id }) else { return }
        recipes[index] = recipe
        
        if iCloudSyncEnabled {
            CloudKitManager.shared.save(recipe) { result in
                if case .failure(let error) = result {
                    print("❌ Fehler beim Update in iCloud: \(error)")
                }
            }
        }
    }
    
    // MARK: - Löschen
    func delete(recipe: Recipe) {
        recipes.removeAll { $0.id == recipe.id }
        
        if iCloudSyncEnabled {
            CloudKitManager.shared.delete(recipe) { result in
                if case .failure(let error) = result {
                    print("❌ Fehler beim Löschen in iCloud: \(error)")
                }
            }
        }
    }
    
    func delete(at offsets: IndexSet) {
        let toDelete = offsets.map { recipes[$0] }
        recipes.remove(atOffsets: offsets)
        
        if iCloudSyncEnabled {
            for r in toDelete {
                CloudKitManager.shared.delete(r) { _ in }
            }
        }
    }
    
    // MARK: - Persistenz (nur lokal)
    private func save() {
        JSONManager.save(recipes, to: filename)
    }
    
    // MARK: - Sync-Umschalten
    func enableCloudSync() {
        // lokale Rezepte einmalig hochladen
        if let local: [Recipe] = JSONManager.load(filename, as: [Recipe].self) {
            for r in local {
                CloudKitManager.shared.save(r) { _ in }
            }
        }
        load()
    }
    
    func disableCloudSync() {
        if let local: [Recipe] = JSONManager.load(filename, as: [Recipe].self) {
            self.recipes = local
        } else {
            self.recipes = []
        }
    }
}

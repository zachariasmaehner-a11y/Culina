//
//  CloudKitManager.swift
//  Culina
//
//  Created by Zacharias Paul Mähner on 01.10.25.
//
//
//  CloudKitManager.swift
//  Culina
//

import Foundation
import CloudKit
import UIKit

final class CloudKitManager {
    static let shared = CloudKitManager()
    private let container: CKContainer
    private let privateDB: CKDatabase

    private init() {
        container = CKContainer.default()
        privateDB = container.privateCloudDatabase
    }

    // MARK: - Save Recipe
    func save(_ recipe: Recipe, completion: @escaping (Result<Recipe, Error>) -> Void) {
        do {
            let record = try record(from: recipe)
            privateDB.save(record) { saved, error in
                DispatchQueue.main.async {
                    if let e = error {
                        completion(.failure(e))
                    } else if let saved = saved,
                              let restored = self.recipe(from: saved) {
                        completion(.success(restored))
                    }
                }
            }
        } catch {
            completion(.failure(error))
        }
    }

    // MARK: - Fetch All Recipes
    func fetchAll(completion: @escaping (Result<[Recipe], Error>) -> Void) {
        let query = CKQuery(recordType: "Recipe", predicate: NSPredicate(value: true))
        let op = CKQueryOperation(query: query)
        var results: [Recipe] = []

        op.recordFetchedBlock = { record in
            if let recipe = self.recipe(from: record) {
                results.append(recipe)
            }
        }

        op.queryCompletionBlock = { _, error in
            DispatchQueue.main.async {
                if let e = error {
                    completion(.failure(e))
                } else {
                    completion(.success(results))
                }
            }
        }

        privateDB.add(op)
    }

    // MARK: - Delete Recipe
    func delete(_ recipe: Recipe, completion: @escaping (Result<Void, Error>) -> Void) {
        let recordID = CKRecord.ID(recordName: recipe.id.uuidString)
        privateDB.delete(withRecordID: recordID) { _, error in
            DispatchQueue.main.async {
                if let e = error {
                    completion(.failure(e))
                } else {
                    completion(.success(()))
                }
            }
        }
    }

    // MARK: - Mapping Recipe -> CKRecord
    private func record(from recipe: Recipe) throws -> CKRecord {
        let recordID = CKRecord.ID(recordName: recipe.id.uuidString)
        let record = CKRecord(recordType: "Recipe", recordID: recordID)

        record["title"] = recipe.title as NSString
        record["category"] = recipe.category as NSString
        record["calories"] = recipe.calories as NSString
        record["notes"] = recipe.notes as NSString
        record["rating"] = recipe.rating as NSNumber
        record["servings"] = recipe.servings as NSNumber
        record["cookingTimeMinutes"] = recipe.cookingTimeMinutes as NSNumber
        record["dateAdded"] = recipe.dateAdded as NSDate

        // Ingredients als JSON
        let encoder = JSONEncoder()
        if let ingredientData = try? encoder.encode(recipe.ingredients) {
            record["ingredientsData"] = ingredientData as NSData
        }

        // Bild als Asset
        if let imageData = recipe.imageData {
            let tmpURL = FileManager.default.temporaryDirectory.appendingPathComponent("\(recipe.id).jpg")
            try imageData.write(to: tmpURL)
            record["image"] = CKAsset(fileURL: tmpURL)
        }

        return record
    }

    // MARK: - Mapping CKRecord -> Recipe
    private func recipe(from record: CKRecord) -> Recipe? {
        guard let title = record["title"] as? String,
              let category = record["category"] as? String else {
            return nil
        }

        let calories = record["calories"] as? String ?? ""
        let notes = record["notes"] as? String ?? ""
        let rating = record["rating"] as? Int ?? 0
        let servings = record["servings"] as? Int ?? 1
        let cookingTime = record["cookingTimeMinutes"] as? Int ?? 30
        let dateAdded = record["dateAdded"] as? Date ?? Date()

        // Zutaten zurückholen
        var ingredients: [Ingredient] = []
        if let data = record["ingredientsData"] as? Data {
            let decoder = JSONDecoder()
            if let decoded = try? decoder.decode([Ingredient].self, from: data) {
                ingredients = decoded
            }
        }

        // Bild zurückholen
        var imageData: Data?
        if let asset = record["image"] as? CKAsset,
           let url = asset.fileURL {
            imageData = try? Data(contentsOf: url)
        }

        return Recipe(
            id: UUID(uuidString: record.recordID.recordName) ?? UUID(),
            title: title,
            category: category,
            ingredients: ingredients,
            calories: calories,
            notes: notes,
            rating: rating,
            imageData: imageData,
            servings: servings,
            cookingTimeMinutes: cookingTime,
            dateAdded: dateAdded
        )
    }
}

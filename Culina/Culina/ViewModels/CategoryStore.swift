//
//  CategoryStore.swift
//  Week Peak
//
//  Created by Zacharias Mähner on 22.04.25.
//
// CategoryStore.swift
import Foundation

class CategoryStore: ObservableObject {
    @Published var categories: [String] = [] {
        didSet { save() }
    }
    private let filename = "categories.json"

    init() {
        load()
        // Falls leer, mit einer Default-Kategorie starten
        if categories.isEmpty {
            categories = ["Allgemein"]
        }
    }

    func add(_ category: String) {
        let trimmed = category.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !categories.contains(trimmed) else { return }
        categories.append(trimmed)
    }

    private func load() {
        if let loaded: [String] = JSONManager.load(filename, as: [String].self) {
            categories = loaded
        }
    }

    private func save() {
        JSONManager.save(categories, to: filename)
    }
}


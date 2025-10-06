//
//  Ingredient.swift
//  Week Peak
//

import Foundation

struct Ingredient: Identifiable, Codable, Hashable {
    var id = UUID()
    var quantity: String
    var unit: String
    var name: String

    init(id: UUID = UUID(), quantity: String = "", unit: String = "", name: String = "") {
        self.id = id
        self.quantity = quantity
        self.unit = unit
        self.name = name
    }
}

//
//  IngredientRowView.swift
//  Week Peak
//

import SwiftUI

struct IngredientRowView: View {
    @Binding var ingredient: Ingredient

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            TextField("Menge", text: $ingredient.quantity)
                .frame(width: 80)
            TextField("Einheit", text: $ingredient.unit)
                .frame(width: 80)
            TextField("Zutat", text: $ingredient.name)
        }
        .padding(.vertical, 4)
    }
}

struct IngredientRowView_Previews: PreviewProvider {
    @State static var sampleIngredient = Ingredient(quantity: "1", unit: "Stück", name: "Tomate")

    static var previews: some View {
        IngredientRowView(ingredient: $sampleIngredient)
    }
}

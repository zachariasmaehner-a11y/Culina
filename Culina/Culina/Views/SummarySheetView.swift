import SwiftUI

extension Double {
    var clean: String {
        self.truncatingRemainder(dividingBy: 1) == 0
            ? String(format: "%.0f", self)
            : String(format: "%.1f", self)
    }
}

struct SummarySheetView: View {
    let recipesWithMultiplier: [(recipe: Recipe, multiplier: Double)]
    let onSaveReminders: () -> Void

    @Environment(\.dismiss) private var dismiss

    private var items: [Ingredient] {
        Aggregator().aggregatedIngredients(from: recipesWithMultiplier)
    }

    var body: some View {
        NavigationView {
            VStack {
                List {
                    ForEach(items) { ing in
                        HStack {
                            // 🔧 Mengenanzeige: Zahl oder Freitext
                            if let value = Double(ing.quantity.replacingOccurrences(of: ",", with: ".")) {
                                Text(value.clean)
                                    .frame(width: 60, alignment: .trailing)
                            } else {
                                Text(ing.quantity)
                                    .frame(width: 60, alignment: .trailing)
                            }

                            Text(ing.unit)
                                .frame(width: 60, alignment: .leading)
                            Text(ing.name)
                        }
                    }
                }
                .listStyle(InsetGroupedListStyle())

                Button(action: onSaveReminders) {
                    HStack {
                        Image(systemName: "list.bullet")
                        Text("In Einkaufsliste speichern")
                            .fontWeight(.bold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.red)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                    .padding([.horizontal, .bottom])
                }
            }
            .navigationTitle("Einkaufsliste")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Schließen") { dismiss() }
                }
            }
        }
    }
}

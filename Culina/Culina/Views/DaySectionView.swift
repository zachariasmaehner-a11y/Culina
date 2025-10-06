import SwiftUI

// Damit wir Int in .sheet(item:) verwenden können
extension Int: Identifiable {
    public var id: Int { self }
}

struct DaySectionView: View {
    @EnvironmentObject var recipeStore: RecipeStore
    @EnvironmentObject var planStore: PlanStore

    let dayIndex: Int

    @State private var activePickerSlotIndex: Int? = nil

    private struct SlotEntry: Identifiable {
        let index: Int
        let slot: RecipeSlot
        var id: UUID { slot.id }
    }

    private var day: DayPlan? {
        guard planStore.weeklyPlan.days.indices.contains(dayIndex) else { return nil }
        return planStore.weeklyPlan.days[dayIndex]
    }

    private var dayTitle: String {
        guard let date = day?.date else { return "" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "de_DE")
        formatter.dateFormat = "EEEE, dd.MM."
        return formatter.string(from: date)
    }

    private var groupedSlots: [(mealType: MealType, slots: [SlotEntry])] {
        guard let day = day else { return [] }
        var result: [(MealType, [SlotEntry])] = []
        for meal in MealType.allCases {
            let matches = day.recipeSlots.enumerated().compactMap { (offset, element) -> SlotEntry? in
                element.mealType == meal ? SlotEntry(index: offset, slot: element) : nil
            }
            if !matches.isEmpty {
                result.append((meal, matches))
            }
        }
        return result
    }

    var body: some View {
        Group {
            if let _ = day {
                VStack(alignment: .leading, spacing: 16) {
                    // Header
                    HStack {
                        Text(dayTitle)
                            .font(.headline)

                        Spacer()

                        Picker("", selection: personsBinding(for: dayIndex)) {
                            ForEach(1..<11, id: \.self) { count in
                                Text("\(count)").tag(count)
                            }
                        }
                        .pickerStyle(.menu)
                        .font(.subheadline)
                    }

                    // Gruppierte Darstellung
                    ForEach(groupedSlots, id: \.mealType) { group in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(group.mealType.displayName)
                                .font(.subheadline)
                                .bold()
                                .foregroundColor(group.mealType.color)

                            ForEach(group.slots) { entry in
                                HStack(spacing: 8) {
                                    // Hauptfläche zum Rezept auswählen/ändern
                                    Button(action: {
                                        activePickerSlotIndex = entry.index
                                    }) {
                                        HStack {
                                            if let recipeID = entry.slot.recipeID,
                                               let recipe = recipeStore.recipes.first(where: { $0.id == recipeID }) {
                                                Text(recipe.title)
                                                    .foregroundColor(.primary)
                                                    .lineLimit(1)
                                            } else {
                                                Text("Rezept auswählen")
                                                    .foregroundColor(.gray)
                                            }
                                        }
                                        .padding()
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(entry.slot.mealType.color.opacity(0.2))
                                        .cornerRadius(10)
                                    }
                                    .buttonStyle(BorderlessButtonStyle())

                                    // MealType wechseln (nur wenn Rezept vorhanden)
                                    if entry.slot.recipeID != nil {
                                        Button(action: {
                                            cycleMealType(for: dayIndex, slotIndex: entry.index)
                                        }) {
                                            Image(systemName: "repeat")
                                                .padding(8)
                                                .background(Color(.systemGray5))
                                                .clipShape(Circle())
                                        }
                                        .buttonStyle(BorderlessButtonStyle())
                                    }

                                    // Löschen
                                    Button(action: {
                                        planStore.removeRecipe(at: entry.index, inDay: dayIndex)
                                    }) {
                                        Image(systemName: "trash")
                                            .foregroundColor(.red)
                                    }
                                    .buttonStyle(BorderlessButtonStyle())
                                }
                            }
                        }
                    }

                    // Rezept hinzufügen
                    Button(action: {
                        planStore.weeklyPlan.days[dayIndex].recipeSlots.append(RecipeSlot())
                        planStore.save()
                    }) {
                        HStack {
                            Image(systemName: "plus.circle")
                            Text("Rezept hinzufügen")
                        }
                        .foregroundColor(.orange)
                    }
                    .padding(.top, 6)
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(16)
                .padding(.horizontal)
                // 🔧 Sheet direkt an activePickerSlotIndex gebunden
                .sheet(item: $activePickerSlotIndex) { slotIndex in
                    MealPickerView(
                        store: recipeStore,
                        selectedMeal: recipeBinding(dayIndex: dayIndex, slotIndex: slotIndex),
                        showsInternalSheet: false
                    )
                }
            }
        }
    }

    // MARK: - Bindings

    private func recipeBinding(dayIndex: Int, slotIndex: Int) -> Binding<UUID?> {
        Binding<UUID?>(
            get: {
                guard planStore.weeklyPlan.days.indices.contains(dayIndex),
                      planStore.weeklyPlan.days[dayIndex].recipeSlots.indices.contains(slotIndex)
                else { return nil }
                return planStore.weeklyPlan.days[dayIndex].recipeSlots[slotIndex].recipeID
            },
            set: { newValue in
                guard planStore.weeklyPlan.days.indices.contains(dayIndex),
                      planStore.weeklyPlan.days[dayIndex].recipeSlots.indices.contains(slotIndex)
                else { return }
                planStore.weeklyPlan.days[dayIndex].recipeSlots[slotIndex].recipeID = newValue
                planStore.save()
            }
        )
    }

    private func personsBinding(for dayIndex: Int) -> Binding<Int> {
        Binding<Int>(
            get: {
                guard planStore.weeklyPlan.days.indices.contains(dayIndex) else { return 1 }
                return planStore.weeklyPlan.days[dayIndex].numberOfPersons
            },
            set: { newValue in
                guard planStore.weeklyPlan.days.indices.contains(dayIndex) else { return }
                planStore.weeklyPlan.days[dayIndex].numberOfPersons = newValue
                planStore.save()
            }
        )
    }

    // MARK: - MealType Zyklus
    private func cycleMealType(for dayIndex: Int, slotIndex: Int) {
        guard planStore.weeklyPlan.days.indices.contains(dayIndex),
              planStore.weeklyPlan.days[dayIndex].recipeSlots.indices.contains(slotIndex)
        else { return }

        var slot = planStore.weeklyPlan.days[dayIndex].recipeSlots[slotIndex]
        slot.mealType = slot.mealType.next
        planStore.weeklyPlan.days[dayIndex].recipeSlots[slotIndex] = slot
        planStore.save()
    }
}

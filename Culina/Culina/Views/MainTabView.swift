import SwiftUI

struct MainTabView: View {
    @EnvironmentObject private var recipeStore: RecipeStore
    @EnvironmentObject private var planStore: PlanStore
    @EnvironmentObject private var summaryStore: SummaryStore

    @State private var selectedTab = 0
    @State private var activeSheet: ActiveSheet?
    @State private var recognizedText = ""

    // 🔸 Import-Feedback
    @State private var showingImportAlert = false
    @State private var importMessage = ""

    enum ActiveSheet: Identifiable {
        case addOptions
        case scanner
        case scanPreview(ParsedRecipe)
        case editor(Recipe)
        case summary

        var id: String {
            switch self {
            case .addOptions: return "addOptions"
            case .scanner: return "scanner"
            case .scanPreview: return "scanPreview"
            case .editor: return "editor"
            case .summary: return "summary"
            }
        }
    }

    var body: some View {
        ZStack {
            TabView(selection: $selectedTab) {
                RecipeListView()
                    .environmentObject(recipeStore)
                    .tabItem { Label("Rezepte", systemImage: "book") }
                    .tag(0)

                NavigationStack {
                    WeeklyPlanView(onShowSummarySheet: { activeSheet = .summary })
                        .environmentObject(recipeStore)
                        .environmentObject(planStore)
                        .environmentObject(summaryStore)
                }
                .tabItem { Label("Wochenplan", systemImage: "calendar") }
                .tag(1)
            }

            // Floating Plus
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Button(action: { activeSheet = .addOptions }) {
                        Image(systemName: "plus")
                            .font(.system(size: 28, weight: .bold))
                            .frame(width: 60, height: 60)
                            .background(Color.orange)
                            .foregroundColor(.white)
                            .clipShape(Circle())
                            .shadow(radius: 5)
                    }
                    .padding(.bottom, 10)
                    Spacer()
                }
                .frame(height: 49)
            }
        }
        // Sheets
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .addOptions:
                addOptionsSheet

            case .scanner:
                CameraScanView(recognizedText: $recognizedText)
                    .onDisappear { handleRecognizedTextAfterScannerDismiss() }

            case .scanPreview(let parsed):
                ScanPreviewView(parsed: parsed) { finalRecipe in
                    recipeStore.add(recipe: finalRecipe)
                }

            case .editor(let recipe):
                RecipeEditorView(recipe: recipe)
                    .environmentObject(recipeStore)

            case .summary:
                summarySheetView
            }
        }
        // 🔸 WICHTIG: Import über URL (AirDrop/WhatsApp öffnen Datei in App)
        .onOpenURL { url in
            // Wir erwarten file:// URL für unsere .wkrecipe (oder json fallback)
            importFrom(url: url)
        }
        .alert("Import", isPresented: $showingImportAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(importMessage)
        }
    }

    // MARK: - Sheets

    private var addOptionsSheet: some View {
        VStack(spacing: 20) {
            Spacer(minLength: 12)
            Text("Rezept hinzufügen")
                .font(.title2)
                .bold()

            Button {
                activeSheet = nil
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    activeSheet = .scanner
                }
            } label: {
                Label("Scannen", systemImage: "camera")
                    .font(.title3)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.orange.opacity(0.2)))
                    .foregroundColor(.orange)
            }

            Button {
                activeSheet = nil
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    let newRecipe = Recipe(title: "", category: "Allgemein", ingredients: [])
                    activeSheet = .editor(newRecipe)
                }
            } label: {
                Label("Manuell", systemImage: "pencil")
                    .font(.title3)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.green.opacity(0.2)))
                    .foregroundColor(.green)
            }

            Spacer()
        }
        .padding()
        .presentationDetents([.fraction(0.3), .medium])
    }

    @ViewBuilder
    private var summarySheetView: some View {
        let recipesWithMultiplier: [(recipe: Recipe, multiplier: Double)] = planStore.weeklyPlan.days.flatMap { day in
            day.recipeSlots.compactMap { slot in
                guard let recipeID = slot.recipeID,
                      let recipe = recipeStore.recipes.first(where: { $0.id == recipeID }) else {
                    return nil
                }
                let multiplier = day.numberOfPersons > 0 && recipe.servings > 0
                    ? Double(day.numberOfPersons) / Double(recipe.servings)
                    : 1.0
                return (recipe, multiplier)
            }
        }

        SummarySheetView(
            recipesWithMultiplier: recipesWithMultiplier,
            onSaveReminders: {
                let aggregated = Aggregator().aggregatedIngredients(from: recipesWithMultiplier)
                summaryStore.items = aggregated
                ReminderManager.shared.addReminders(for: summaryStore.items) { _ in }
            }
        )
    }

    // MARK: - Scan Handling

    private func handleRecognizedTextAfterScannerDismiss() {
        let raw = recognizedText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !raw.isEmpty else {
            recognizedText = ""
            return
        }
        let parsed = RecipeTextParser.parseRecipeText(raw)
        recognizedText = ""
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            activeSheet = .scanPreview(parsed)
        }
    }

    // MARK: - Import Handling

    private func importFrom(url: URL) {
        // Optional: nur unsere Endung/JSON annehmen
        let lower = url.lastPathComponent.lowercased()
        guard lower.hasSuffix(".\(RecipeShareManager.fileExtension)") || lower.hasSuffix(".json") else {
            importMessage = "Dateityp wird nicht unterstützt."
            showingImportAlert = true
            return
        }

        let result = RecipeShareManager.import(from: url, into: recipeStore)
        importMessage = result.imported > 0
            ? "Import erfolgreich: \(result.imported) Rezept(e) hinzugefügt."
            : "Es konnten keine Rezepte importiert werden."
        showingImportAlert = true
    }
}

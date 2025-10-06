//
//  WeekPeakApp.swift
//  Week Peak
//
//  Created by Zacharias Mähner on 21.04.25.
//

import SwiftUI

@main
struct CulinaApp: App {
    @StateObject private var recipeStore   = RecipeStore()
    @StateObject private var planStore     = PlanStore()
    @StateObject private var summaryStore  = SummaryStore()
    @StateObject private var categoryStore = CategoryStore()

    @State private var importMessage: String = ""
    @State private var showImportAlert = false
    
    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environmentObject(recipeStore)
                .environmentObject(planStore)
                .environmentObject(summaryStore)
                .environmentObject(categoryStore)
                .task {
                    await setupNotifications()
                }
                // 👉 Import von AirDrop / WhatsApp / Mail / Dateien-App
                .onOpenURL { url in
                    importFrom(url: url)
                }
                .alert("Import", isPresented: $showImportAlert) {
                    Button("OK", role: .cancel) {}
                } message: {
                    Text(importMessage)
                }
        }
    }
    
    // MARK: - Notifications
    @MainActor
    private func setupNotifications() async {
        do {
            try await NotificationManager.shared.requestAuthorization()
            try await NotificationManager.shared.scheduleDailyOverview(
                planStore: planStore,
                recipeStore: recipeStore,
                overviewTime: 9 * 60
            )
            try await NotificationManager.shared.scheduleMealReminders(
                planStore: planStore,
                recipeStore: recipeStore,
                breakfastTime: 8 * 60,
                lunchTime: 12 * 60,
                dinnerTime: 18 * 60
            )
        } catch {
            print("⚠️ Notifications disabled: \(error)")
        }
    }

    // MARK: - Import Handling (flexibel: Paket / Array / Einzel)
    private func importFrom(url: URL) {
        let lower = url.lastPathComponent.lowercased()
        guard lower.hasSuffix(".wkrecipe") || lower.hasSuffix(".json") else {
            importMessage = "Dateityp wird nicht unterstützt."
            showImportAlert = true
            return
        }

        let result = RecipeShareManager.import(from: url, into: recipeStore)
        if result.imported > 0 {
            importMessage = "Import erfolgreich: \(result.imported) Rezept(e) hinzugefügt."
        } else {
            importMessage = "Es konnten keine Rezepte importiert werden."
        }
        showImportAlert = true
    }
}

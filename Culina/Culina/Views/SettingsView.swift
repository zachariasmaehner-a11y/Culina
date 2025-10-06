import SwiftUI

struct SettingsView: View {
    @AppStorage("notificationsEnabled") private var notificationsEnabled = true
    @AppStorage("dailyOverviewEnabled") private var dailyOverviewEnabled = true
    @AppStorage("mealRemindersEnabled") private var mealRemindersEnabled = true
    @AppStorage("notificationHour") private var notificationHour = 9
    @AppStorage("notificationMinute") private var notificationMinute = 0
    @AppStorage("breakfastTime") private var breakfastTime = defaultTime(hour: 8)
    @AppStorage("lunchTime") private var lunchTime = defaultTime(hour: 12)
    @AppStorage("dinnerTime") private var dinnerTime = defaultTime(hour: 18)

    @AppStorage("recipeSortMode") private var recipeSortMode = "Alphabet"
    @AppStorage("caloriesEnabled") private var caloriesEnabled = false
    
    // 🔸 NEU: Flag für iCloud Sync
    @AppStorage("iCloudSyncEnabled") private var iCloudSyncEnabled = false

    @Environment(\.dismiss) var dismiss
    @EnvironmentObject private var planStore: PlanStore
    @EnvironmentObject private var recipeStore: RecipeStore

    var body: some View {
        NavigationView {
            Form {
                // 1. Haupt-Benachrichtigungen
                Section(header: Text("Benachrichtigungen")) {
                    Toggle("Mitteilungen aktivieren", isOn: Binding(
                        get: { notificationsEnabled },
                        set: { value in
                            notificationsEnabled = value
                            if value {
                                Task { try? await NotificationManager.shared.requestAuthorization() }
                            } else {
                                UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
                            }
                        }
                    ))
                }

                // 2. Tagesübersicht (nur wenn Benachrichtigungen an)
                if notificationsEnabled {
                    Section(header: Text("Tagesübersicht")) {
                        Toggle("Tagesübersicht aktivieren", isOn: $dailyOverviewEnabled)

                        DatePicker("Uhrzeit", selection: Binding(
                            get: {
                                Calendar.current.date(from: DateComponents(hour: notificationHour, minute: notificationMinute)) ?? Date()
                            },
                            set: { date in
                                let comps = Calendar.current.dateComponents([.hour, .minute], from: date)
                                notificationHour = comps.hour ?? 9
                                notificationMinute = comps.minute ?? 0
                            }
                        ), displayedComponents: .hourAndMinute)
                    }
                }

                // 3. Mahlzeiten-Erinnerungen
                if notificationsEnabled {
                    Section(header: Text("Mahlzeiten-Erinnerungen")) {
                        Toggle("Erinnerungen aktivieren", isOn: $mealRemindersEnabled)

                        DatePicker("Frühstück", selection: Binding(
                            get: { Self.timeFrom(hourMinute: breakfastTime) },
                            set: { breakfastTime = Self.hourMinuteFrom(date: $0) }
                        ), displayedComponents: .hourAndMinute)
                        .disabled(!mealRemindersEnabled)

                        DatePicker("Mittagessen", selection: Binding(
                            get: { Self.timeFrom(hourMinute: lunchTime) },
                            set: { lunchTime = Self.hourMinuteFrom(date: $0) }
                        ), displayedComponents: .hourAndMinute)
                        .disabled(!mealRemindersEnabled)

                        DatePicker("Abendessen", selection: Binding(
                            get: { Self.timeFrom(hourMinute: dinnerTime) },
                            set: { dinnerTime = Self.hourMinuteFrom(date: $0) }
                        ), displayedComponents: .hourAndMinute)
                        .disabled(!mealRemindersEnabled)
                    }
                }

                // Sortierung Rezepte
                Section(header: Text("Sortierung Rezepte")) {
                    Picker("Sortierung", selection: $recipeSortMode) {
                        Text("Alphabetisch").tag("Alphabet")
                        Text("Zuletzt hinzugefügt").tag("LastAdded")
                        Text("Nach Kategorie").tag("Category")
                    }
                }
                
                // 🔸 NEU: iCloud-Sync steuern
                Section(header: Text("Speicherung Rezepte")) {
                    Toggle("iCloud", isOn: $iCloudSyncEnabled)
                        .onChange(of: iCloudSyncEnabled) { enabled in
                            if enabled {
                                recipeStore.enableCloudSync()
                            } else {
                                recipeStore.disableCloudSync()
                            }
                        }
                    // Diskrete Erklärung
                        Text("Wenn aktiviert, werden deine Rezepte verschlüsselt in deinem privaten iCloud-Account gespeichert und automatisch zwischen deinen Geräten synchronisiert.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(4)
                }
                
                // Erweiterte Optionen
                Section(header: Text("Erweiterte Optionen")) {
                    Toggle("Kalorien pro 100g anzeigen", isOn: $caloriesEnabled)
                }
            }
            .navigationTitle("Einstellungen")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fertig") {
                        updateNotifications()
                        dismiss()
                    }
                }
            }
        }
    }

    private func updateNotifications() {
        guard notificationsEnabled else { return }

        Task {
            if dailyOverviewEnabled {
                let overviewTime = notificationHour * 60 + notificationMinute
                try? await NotificationManager.shared.scheduleDailyOverview(
                    planStore: planStore,
                    recipeStore: recipeStore,
                    overviewTime: overviewTime
                )
            }

            if mealRemindersEnabled {
                let times = [breakfastTime, lunchTime, dinnerTime]
                print("Mahlzeiten-Erinnerungen setzen für \(times)")
            }
        }
    }

    static func defaultTime(hour: Int) -> Int { hour * 60 }
    static func timeFrom(hourMinute: Int) -> Date {
        let hour = hourMinute / 60
        let minute = hourMinute % 60
        return Calendar.current.date(from: DateComponents(hour: hour, minute: minute)) ?? Date()
    }
    static func hourMinuteFrom(date: Date) -> Int {
        let comps = Calendar.current.dateComponents([.hour, .minute], from: date)
        return (comps.hour ?? 0) * 60 + (comps.minute ?? 0)
    }
}

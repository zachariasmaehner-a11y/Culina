//
//  ReminderManager.swift
//  Week Peak
//
//  Created by Zacharias Mähner on 22.04.25.
//
// ReminderManager.swift
import Foundation
import EventKit

enum ReminderError: Error {
    case accessDenied
    case noSourceFound
}

class ReminderManager {
    static let shared = ReminderManager()
    private let eventStore = EKEventStore()
    private let calendarTitle = "Einkaufsliste"
    
    func addReminders(for ingredients: [Ingredient], completion: @escaping (Result<Void, Error>) -> Void) {
        eventStore.requestFullAccessToReminders { granted, error in
            DispatchQueue.main.async {
                if let error = error {
                    return completion(.failure(error))
                }
                guard granted else {
                    return completion(.failure(ReminderError.accessDenied))
                }
                
                // Kalender mit Titel "Einkaufsliste" suchen oder neu anlegen
                let calendars = self.eventStore.calendars(for: .reminder)
                let calendar: EKCalendar
                if let existing = calendars.first(where: { $0.title == self.calendarTitle }) {
                    calendar = existing
                } else {
                    guard let defaultSource = self.eventStore.defaultCalendarForNewReminders()?.source
                    else { return completion(.failure(ReminderError.noSourceFound)) }
                    let newCal = EKCalendar(for: .reminder, eventStore: self.eventStore)
                    newCal.title = self.calendarTitle
                    newCal.source = defaultSource
                    do {
                        try self.eventStore.saveCalendar(newCal, commit: true)
                        calendar = newCal
                    } catch {
                        return completion(.failure(error))
                    }
                }
                
                // Reminders anlegen
                for ing in ingredients {
                    let reminder = EKReminder(eventStore: self.eventStore)
                    reminder.title = "\(ing.quantity) \(ing.unit) \(ing.name)"
                    reminder.calendar = calendar
                    do {
                        try self.eventStore.save(reminder, commit: false)
                    } catch {
                        return completion(.failure(error))
                    }
                }
                
                // Commit aller Reminders in einem Schwung
                do {
                    try self.eventStore.commit()
                    completion(.success(()))
                } catch {
                    completion(.failure(error))
                }
            }
        }
    }
}

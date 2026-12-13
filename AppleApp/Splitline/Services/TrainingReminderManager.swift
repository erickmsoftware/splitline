import Foundation
import UserNotifications

@MainActor
final class TrainingReminderManager {
    private let center = UNUserNotificationCenter.current()
    private let cadenceWeekdays = [2, 4, 7] // Monday, Wednesday, Saturday

    func configureReminders(enabled: Bool, hour: Int, raceName: String) async -> Bool {
        cancelReminders()
        guard enabled else { return false }

        let granted: Bool
        do {
            granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
        guard granted else { return false }

        let clampedHour = max(5, min(21, hour))
        for weekday in cadenceWeekdays {
            let content = UNMutableNotificationContent()
            content.title = "Splitline · Hybrid Session"
            content.body = "Keep your weekly streak moving for \(raceName). Open Coach for today's station & pacing block."
            content.sound = .default

            var dateComponents = DateComponents()
            dateComponents.weekday = weekday
            dateComponents.hour = clampedHour
            dateComponents.minute = 0

            let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
            let request = UNNotificationRequest(
                identifier: "splitline.cadence.\(weekday)",
                content: content,
                trigger: trigger
            )
            try? await center.add(request)
        }
        return true
    }

    func cancelReminders() {
        let ids = cadenceWeekdays.map { "splitline.cadence.\($0)" }
        center.removePendingNotificationRequests(withIdentifiers: ids)
    }
}

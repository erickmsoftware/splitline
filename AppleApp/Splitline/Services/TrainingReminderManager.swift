import Foundation
import SplitlineCore
import UserNotifications

@MainActor
final class TrainingReminderManager {
    private let center = UNUserNotificationCenter.current()
    private let allWeekdays = [2, 3, 4, 5, 6, 7, 1]

    func configureReminders(
        enabled: Bool,
        hour: Int,
        raceName: String,
        weeklyTarget: Int = 3,
        trainingMode: TrainingMode = .racePrep
    ) async -> Bool {
        cancelReminders()
        guard enabled else { return false }

        let granted: Bool
        do {
            granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
        guard granted else { return false }

        let scheduleWeekdays: [Int] = switch max(2, min(7, weeklyTarget)) {
        case 2: [3, 7]
        case 3: [2, 4, 7]
        case 4: [2, 4, 6, 7]
        case 5: [2, 3, 4, 6, 7]
        case 6: [2, 3, 4, 5, 6, 7]
        default: allWeekdays
        }

        let clampedHour = max(5, min(21, hour))
        for weekday in scheduleWeekdays {
            let content = UNMutableNotificationContent()
            content.title = trainingMode == .hybridLongevity ? "Splitline · Daily Move & Fitness" : "Splitline · Hybrid Session"
            content.body = trainingMode == .hybridLongevity
                ? "Protect your weekly longevity target—tap to launch a 10-min Quick Win or today's steady flow."
                : "Keep your weekly streak moving for \(raceName). Open Coach for today's station & pacing block."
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
        let ids = allWeekdays.map { "splitline.cadence.\($0)" }
        center.removePendingNotificationRequests(withIdentifiers: ids)
    }
}

import Foundation
import UserNotifications

/// תזכורות מקומיות עם סולם הסלמה (פרק 12.1):
/// 1. תזכורת עדינה בזמן המשימה
/// 2. מבזק חדשות אחרי 20 דקות (בבוקר: 5 דקות)
/// 3. מבזק מיוחד אחרי 45 דקות (בבוקר: 10 דקות)
/// אין עונש ואין הורדת נקודות.
enum ReminderService {

    static func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    static func scheduleReminders(for assignment: Assignment) {
        guard let task = assignment.task, let time = assignment.scheduledAt, time > .now else { return }
        let center = UNUserNotificationCenter.current()
        let isMorning = task.dayPart == .morning
        let escalation: [(delay: TimeInterval, title: String, body: String)] = [
            (0, "יומי מזכיר 💛", Flashes.gentleReminder(taskTitle: task.title, minutes: task.estMinutes)),
            (isMorning ? 5 * 60 : 20 * 60, "מבזק מיומי 🎤", Flashes.newsFlash()),
            (isMorning ? 10 * 60 : 45 * 60, "מבזק מיוחד 🚨", Flashes.newsFlash()),
        ]

        for (index, step) in escalation.enumerated() {
            let fireDate = time.addingTimeInterval(step.delay)
            guard fireDate > .now else { continue }
            let content = UNMutableNotificationContent()
            content.title = step.title
            content.body = step.body
            content.sound = .default
            let components = Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute], from: fireDate)
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            let request = UNNotificationRequest(
                identifier: reminderId(assignment: assignment, index: index),
                content: content, trigger: trigger)
            center.add(request)
        }
    }

    /// ביטול תזכורות כשמשימה בוצעה — יומי לא מנדנד על מה שכבר נעשה
    static func cancelReminders(for assignment: Assignment) {
        let ids = (0..<3).map { reminderId(assignment: assignment, index: $0) }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ids)
    }

    private static func reminderId(assignment: Assignment, index: Int) -> String {
        "yomi-\(assignment.persistentModelID.hashValue)-\(index)"
    }
}

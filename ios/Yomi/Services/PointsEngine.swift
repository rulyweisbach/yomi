import Foundation
import SwiftData

/// נקודות, בונוסים ואישור יומי (פרקים 9.7, 9.8)
enum PointsEngine {

    /// יתרה מאושרת של ילד
    static func balance(for childName: String, context: ModelContext) -> Int {
        let entries = allEntries(for: childName, context: context)
        return entries.filter { $0.statusRaw == "approved" }.reduce(0) { $0 + $1.amount }
    }

    /// נקודות שממתינות לאישור הורה
    static func pending(for childName: String, context: ModelContext) -> Int {
        let entries = allEntries(for: childName, context: context)
        return entries.filter { $0.statusRaw == "pending" }.reduce(0) { $0 + $1.amount }
    }

    private static func allEntries(for childName: String, context: ModelContext) -> [PointsEntry] {
        let descriptor = FetchDescriptor<PointsEntry>(
            predicate: #Predicate { $0.childName == childName }
        )
        return (try? context.fetch(descriptor)) ?? []
    }

    /// כשהילד מסמן "בוצע": נקודה במצב ממתינה
    static func recordTaskDone(assignment: Assignment, context: ModelContext) {
        guard let task = assignment.task else { return }
        context.insert(PointsEntry(
            childName: assignment.childName,
            amount: task.points,
            reason: "task",
            detail: task.title
        ))
    }

    /// אישור הורה למשימה — הנקודה מאושרת
    static func approve(assignment: Assignment, context: ModelContext) {
        assignment.status = .approved
        assignment.approvedAt = .now
        guard let task = assignment.task else { return }
        let name = assignment.childName
        let title = task.title
        let descriptor = FetchDescriptor<PointsEntry>(
            predicate: #Predicate { $0.childName == name && $0.detail == title && $0.statusRaw == "pending" }
        )
        if let entry = (try? context.fetch(descriptor))?.first {
            entry.statusRaw = "approved"
        }
        try? context.save()
    }

    /// דחייה עדינה — לא מורידים נקודות שאושרו, אין קנסות
    static func reject(assignment: Assignment, note: String?, context: ModelContext) {
        assignment.status = .rejected
        assignment.parentNote = note
        guard let task = assignment.task else { return }
        let name = assignment.childName
        let title = task.title
        let descriptor = FetchDescriptor<PointsEntry>(
            predicate: #Predicate { $0.childName == name && $0.detail == title && $0.statusRaw == "pending" }
        )
        if let entry = (try? context.fetch(descriptor))?.first {
            entry.statusRaw = "rejected"
        }
        try? context.save()
    }

    /// מימוש הטבה: הנקודות יורדות אחרי אישור ההורה
    static func redeem(redemption: Redemption, context: ModelContext) {
        redemption.statusRaw = "approved"
        context.insert(PointsEntry(
            childName: redemption.childName,
            amount: -redemption.price,
            reason: "redeem",
            detail: redemption.rewardTitle,
            status: "approved"
        ))
        try? context.save()
    }

    /// אישור אוטומטי (פרק 9.8): מה שלא סומן כחריג מאושר למחרת ב-08:00
    static func runAutoApproval(context: ModelContext) {
        let settingsList = (try? context.fetch(FetchDescriptor<FamilySettings>())) ?? []
        guard let settings = settingsList.first, settings.autoApprove else { return }

        let calendar = Calendar.current
        let now = Date.now
        let doneRaw = AssignmentStatus.done.rawValue
        let descriptor = FetchDescriptor<Assignment>(
            predicate: #Predicate { $0.statusRaw == doneRaw }
        )
        let doneAssignments = (try? context.fetch(descriptor)) ?? []

        for assignment in doneAssignments {
            // סף האישור: היום שאחרי יום המשימה, בשעת האישור שההורה קבע
            guard let nextDay = calendar.date(byAdding: .day, value: 1, to: assignment.date),
                  let threshold = calendar.date(bySettingHour: settings.approvalHour,
                                                minute: 0, second: 0, of: nextDay)
            else { continue }
            if now >= threshold {
                approve(assignment: assignment, context: context)
            }
        }
    }

    /// בונוס יום מושלם: כל משימות החובה של היום בוצעו (פרק 9.7)
    static func checkDailyBonus(for childName: String, context: ModelContext) {
        let today = Calendar.current.startOfDay(for: .now)
        let descriptor = FetchDescriptor<Assignment>(
            predicate: #Predicate { $0.childName == childName && $0.date == today }
        )
        let todays = (try? context.fetch(descriptor)) ?? []
        let mandatory = todays.filter { $0.task?.kind == .mandatory }
        guard !mandatory.isEmpty,
              mandatory.allSatisfy({ $0.status == .done || $0.status == .approved })
        else { return }

        // לא לתת את הבונוס פעמיים
        let bonusDetail = "יום שלם של משימות חובה"
        let existing = allEntries(for: childName, context: context)
            .filter { $0.detail == bonusDetail && Calendar.current.isDateInToday($0.createdAt) }
        guard existing.isEmpty else { return }

        context.insert(PointsEntry(childName: childName, amount: 15,
                                   reason: "bonus", detail: bonusDetail))
        try? context.save()
    }
}

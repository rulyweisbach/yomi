import Foundation
import SwiftData

// MARK: - Enums (stored as raw strings for SwiftData simplicity)

enum DayPart: String, CaseIterable, Codable, Identifiable {
    case morning, afternoon, evening
    var id: String { rawValue }

    var title: String {
        switch self {
        case .morning: return "בוקר"
        case .afternoon: return "אחר הצהריים"
        case .evening: return "ערב"
        }
    }

    var symbol: String {
        switch self {
        case .morning: return "sunrise.fill"
        case .afternoon: return "sun.max.fill"
        case .evening: return "moon.stars.fill"
        }
    }

    static func current(for date: Date = .now) -> DayPart {
        let hour = Calendar.current.component(.hour, from: date)
        switch hour {
        case 5..<12: return .morning
        case 12..<18: return .afternoon
        default: return .evening
        }
    }
}

enum TaskCategory: String, CaseIterable, Codable, Identifiable {
    case home, hygiene, school, evening, health
    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return "מטלות בית"
        case .hygiene: return "היגיינה"
        case .school: return "בית ספר"
        case .evening: return "שינה וערב"
        case .health: return "אני והבריאות"
        }
    }

    var symbol: String {
        switch self {
        case .home: return "house.fill"
        case .hygiene: return "drop.fill"
        case .school: return "book.fill"
        case .evening: return "moon.zzz.fill"
        case .health: return "heart.fill"
        }
    }
}

enum TaskKind: String, Codable {
    case mandatory, menu

    var title: String {
        switch self {
        case .mandatory: return "חובה"
        case .menu: return "תפריט בחירה"
        }
    }
}

enum AssignmentStatus: String, Codable {
    case todo, done, approved, rejected, postponed

    var title: String {
        switch self {
        case .todo: return "ממתינה"
        case .done: return "בוצעה"
        case .approved: return "אושרה"
        case .rejected: return "לא אושרה"
        case .postponed: return "נדחתה"
        }
    }
}

enum RewardTier: String, CaseIterable, Codable, Identifiable {
    case small, permission, qualityTime, experience, big, mega
    var id: String { rawValue }

    var title: String {
        switch self {
        case .small: return "פינוק קטן"
        case .permission: return "הרשאה"
        case .qualityTime: return "זמן איכות"
        case .experience: return "חוויה"
        case .big: return "גדול"
        case .mega: return "מגה"
        }
    }

    var suggestedRange: ClosedRange<Int> {
        switch self {
        case .small: return 50...150
        case .permission: return 150...400
        case .qualityTime: return 300...600
        case .experience: return 800...1500
        case .big: return 1500...3000
        case .mega: return 3000...5000
        }
    }
}

enum ThemeWorld: String, CaseIterable, Codable, Identifiable {
    case soccer, beauty, gaming, animals
    var id: String { rawValue }

    var title: String {
        switch self {
        case .soccer: return "כדורגל"
        case .beauty: return "טיפוח ואופנה"
        case .gaming: return "גיימינג"
        case .animals: return "חיות"
        }
    }

    /// שם הנקודות לפי עולם התוכן (פרק 9.7)
    var pointsName: String {
        switch self {
        case .soccer: return "שערים"
        case .beauty: return "נצנצים"
        case .gaming: return "מטבעות"
        case .animals: return "כפות"
        }
    }

    var emoji: String {
        switch self {
        case .soccer: return "⚽️"
        case .beauty: return "✨"
        case .gaming: return "🎮"
        case .animals: return "🐾"
        }
    }
}

enum YomiStyle: String, CaseIterable, Codable, Identifiable {
    case excited, calm, minimal
    var id: String { rawValue }

    var title: String {
        switch self {
        case .excited: return "נלהב"
        case .calm: return "רגוע"
        case .minimal: return "מינימלי"
        }
    }
}

enum ReminderIntensity: String, CaseIterable, Codable, Identifiable {
    case gentle, normal, funny
    var id: String { rawValue }

    var title: String {
        switch self {
        case .gentle: return "עדין"
        case .normal: return "רגיל"
        case .funny: return "תעשו ממני צחוק"
        }
    }
}

/// סיבות "קשה לי" (פרק 9.3)
enum StuckReason: String, CaseIterable, Identifiable {
    case unclear, whereToStart, tooBig, noEnergy, busyDay, missingSomething, somethingBothering, other
    var id: String { rawValue }

    var title: String {
        switch self {
        case .unclear: return "לא בדיוק ברור לי מה צריך לעשות"
        case .whereToStart: return "אני לא יודע מאיפה להתחיל"
        case .tooBig: return "זה מרגיש גדול מדי"
        case .noEnergy: return "אין לי כוח עכשיו"
        case .busyDay: return "יש לי הרבה היום"
        case .missingSomething: return "חסר לי משהו"
        case .somethingBothering: return "משהו מפריע לי"
        case .other: return "משהו אחר"
        }
    }
}

// MARK: - SwiftData models

@Model
final class FamilySettings {
    // uuid קבוע: לכל משפחה יש רשומת הגדרות אחת, כך שכל המכשירים מתמזגים לאותה רשומה
    var uuid: String = "family-settings"
    var updatedAt: Date = Date.now
    var familyName: String
    var autoApprove: Bool
    var approvalHour: Int          // ברירת מחדל 08:00
    var understandingCheckEvery: Int // כל כמה הופעות לשאול שוב "ברור לך?"
    var allowCashConversion: Bool

    init(familyName: String = "המשפחה שלנו",
         autoApprove: Bool = true,
         approvalHour: Int = 8,
         understandingCheckEvery: Int = 7,
         allowCashConversion: Bool = false) {
        self.uuid = "family-settings"
        self.updatedAt = .now
        self.familyName = familyName
        self.autoApprove = autoApprove
        self.approvalHour = approvalHour
        self.understandingCheckEvery = understandingCheckEvery
        self.allowCashConversion = allowCashConversion
    }
}

@Model
final class Child {
    var uuid: String = UUID().uuidString
    var updatedAt: Date = Date.now
    @Attribute(.unique) var name: String
    var birthYear: Int
    var grade: String
    var worldRaw: String
    var yomiStyleRaw: String
    var reminderIntensityRaw: String
    var yomiColorHex: String
    var savedGoalRewardTitle: String?

    init(name: String, birthYear: Int, grade: String,
         world: ThemeWorld, yomiStyle: YomiStyle = .excited,
         reminderIntensity: ReminderIntensity = .normal,
         yomiColorHex: String = "FF8F5E") {
        self.uuid = UUID().uuidString
        self.updatedAt = .now
        self.name = name
        self.birthYear = birthYear
        self.grade = grade
        self.worldRaw = world.rawValue
        self.yomiStyleRaw = yomiStyle.rawValue
        self.reminderIntensityRaw = reminderIntensity.rawValue
        self.yomiColorHex = yomiColorHex
    }

    var world: ThemeWorld {
        get { ThemeWorld(rawValue: worldRaw) ?? .animals }
        set { worldRaw = newValue.rawValue }
    }
    var yomiStyle: YomiStyle {
        get { YomiStyle(rawValue: yomiStyleRaw) ?? .excited }
        set { yomiStyleRaw = newValue.rawValue }
    }
    var reminderIntensity: ReminderIntensity {
        get { ReminderIntensity(rawValue: reminderIntensityRaw) ?? .normal }
        set { reminderIntensityRaw = newValue.rawValue }
    }
}

@Model
final class TaskStep {
    var order: Int
    var text: String
    var estMinutes: Int

    init(order: Int, text: String, estMinutes: Int = 1) {
        self.order = order
        self.text = text
        self.estMinutes = estMinutes
    }
}

@Model
final class ChoreTask {
    var uuid: String = UUID().uuidString
    var updatedAt: Date = Date.now
    var title: String
    var categoryRaw: String
    var dayPartRaw: String
    var points: Int
    var estMinutes: Int
    var kindRaw: String
    var icon: String
    var assignedChildName: String?   // nil = כולם / תורנות
    var isRotation: Bool
    @Relationship(deleteRule: .cascade) var steps: [TaskStep]

    init(title: String, category: TaskCategory, dayPart: DayPart,
         points: Int, estMinutes: Int, kind: TaskKind = .mandatory,
         icon: String = "checkmark.circle.fill",
         assignedChildName: String? = nil, isRotation: Bool = false,
         steps: [TaskStep] = []) {
        self.uuid = UUID().uuidString
        self.updatedAt = .now
        self.title = title
        self.categoryRaw = category.rawValue
        self.dayPartRaw = dayPart.rawValue
        self.points = points
        self.estMinutes = estMinutes
        self.kindRaw = kind.rawValue
        self.icon = icon
        self.assignedChildName = assignedChildName
        self.isRotation = isRotation
        self.steps = steps
    }

    var category: TaskCategory {
        get { TaskCategory(rawValue: categoryRaw) ?? .home }
        set { categoryRaw = newValue.rawValue }
    }
    var dayPart: DayPart {
        get { DayPart(rawValue: dayPartRaw) ?? .afternoon }
        set { dayPartRaw = newValue.rawValue }
    }
    var kind: TaskKind {
        get { TaskKind(rawValue: kindRaw) ?? .mandatory }
        set { kindRaw = newValue.rawValue }
    }
    var sortedSteps: [TaskStep] { steps.sorted { $0.order < $1.order } }
}

@Model
final class Assignment {
    var uuid: String = UUID().uuidString
    var updatedAt: Date = Date.now
    var childName: String
    var date: Date                  // תחילת היום
    var scheduledAt: Date?
    var statusRaw: String
    var stepsDone: [Int]
    var doneAt: Date?
    var approvedAt: Date?
    var parentNote: String?
    var understandingChecked: Bool
    var task: ChoreTask?

    init(task: ChoreTask, childName: String, date: Date, scheduledAt: Date? = nil) {
        self.uuid = UUID().uuidString
        self.updatedAt = .now
        self.task = task
        self.childName = childName
        self.date = Calendar.current.startOfDay(for: date)
        self.scheduledAt = scheduledAt
        self.statusRaw = AssignmentStatus.todo.rawValue
        self.stepsDone = []
        self.understandingChecked = false
    }

    var status: AssignmentStatus {
        get { AssignmentStatus(rawValue: statusRaw) ?? .todo }
        set { statusRaw = newValue.rawValue }
    }
}

@Model
final class DifficultyReport {
    var uuid: String = UUID().uuidString
    var updatedAt: Date = Date.now
    var childName: String
    var taskTitle: String
    var kind: String        // understanding_check / stuck
    var reason: String
    var freeText: String?
    var needsParent: Bool
    var resolved: Bool
    var createdAt: Date

    init(childName: String, taskTitle: String, kind: String, reason: String,
         freeText: String? = nil, needsParent: Bool = false) {
        self.uuid = UUID().uuidString
        self.updatedAt = .now
        self.childName = childName
        self.taskTitle = taskTitle
        self.kind = kind
        self.reason = reason
        self.freeText = freeText
        self.needsParent = needsParent
        self.resolved = false
        self.createdAt = .now
    }
}

@Model
final class PointsEntry {
    var uuid: String = UUID().uuidString
    var updatedAt: Date = Date.now
    var childName: String
    var amount: Int
    var reason: String      // task / bonus / streak / redeem / manual
    var detail: String
    var statusRaw: String   // pending / approved / rejected
    var createdAt: Date

    init(childName: String, amount: Int, reason: String, detail: String, status: String = "pending") {
        self.uuid = UUID().uuidString
        self.updatedAt = .now
        self.childName = childName
        self.amount = amount
        self.reason = reason
        self.detail = detail
        self.statusRaw = status
        self.createdAt = .now
    }
}

@Model
final class RewardItem {
    var uuid: String = UUID().uuidString
    var updatedAt: Date = Date.now
    var title: String
    var emoji: String
    var price: Int
    var tierRaw: String
    var childName: String?          // nil = זמין לכולם
    var maxPerPeriod: Int?
    var periodDays: Int?            // 7 שבוע, 30 חודש, 90 רבעון
    var needsScheduling: Bool
    var weekendOnly: Bool
    var proposedByChild: Bool
    var approved: Bool

    init(title: String, emoji: String, price: Int, tier: RewardTier,
         childName: String? = nil, maxPerPeriod: Int? = nil, periodDays: Int? = nil,
         needsScheduling: Bool = false, weekendOnly: Bool = false,
         proposedByChild: Bool = false, approved: Bool = true) {
        self.uuid = UUID().uuidString
        self.updatedAt = .now
        self.title = title
        self.emoji = emoji
        self.price = price
        self.tierRaw = tier.rawValue
        self.childName = childName
        self.maxPerPeriod = maxPerPeriod
        self.periodDays = periodDays
        self.needsScheduling = needsScheduling
        self.weekendOnly = weekendOnly
        self.proposedByChild = proposedByChild
        self.approved = approved
    }

    var tier: RewardTier {
        get { RewardTier(rawValue: tierRaw) ?? .small }
        set { tierRaw = newValue.rawValue }
    }
}

@Model
final class Redemption {
    var uuid: String = UUID().uuidString
    var updatedAt: Date = Date.now
    var childName: String
    var rewardTitle: String
    var price: Int
    var requestedDate: Date?
    var statusRaw: String   // requested / approved / declined / done
    var parentNote: String?
    var createdAt: Date

    init(childName: String, rewardTitle: String, price: Int, requestedDate: Date? = nil) {
        self.uuid = UUID().uuidString
        self.updatedAt = .now
        self.childName = childName
        self.rewardTitle = rewardTitle
        self.price = price
        self.requestedDate = requestedDate
        self.statusRaw = "requested"
        self.createdAt = .now
    }
}

/// רשומת מחיקה ממתינה: נשמרת מקומית עד שהשרת יודע על המחיקה, כדי שהרשומה לא "תקום לתחייה" בסנכרון הבא
@Model
final class Tombstone {
    var uuid: String
    var entity: String
    var updatedAt: Date

    init(uuid: String, entity: String) {
        self.uuid = uuid
        self.entity = entity
        self.updatedAt = .now
    }
}

@Model
final class ChatMessage {
    var childName: String
    var isFromYomi: Bool
    var text: String
    var createdAt: Date

    init(childName: String, isFromYomi: Bool, text: String) {
        self.childName = childName
        self.isFromYomi = isFromYomi
        self.text = text
        self.createdAt = .now
    }
}

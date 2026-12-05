import Foundation
import SwiftData

// שכבת הסריאליזציה של הסנכרון: כל מודל הופך לרשומה אחידה
// {uuid, entity, updatedAt, deleted, payload} שהשרת שומר כמחרוזת אטומה.

struct SyncRecord: Codable {
    var uuid: String
    var entity: String
    var updatedAt: String   // ISO8601 UTC כולל שברירי שנייה — ההשוואה בשרת לקסיקוגרפית
    var deleted: Bool
    var payload: String
}

enum SyncEntity {
    static let settings = "settings"
    static let child = "child"
    static let task = "task"
    static let reward = "reward"
    static let assignment = "assignment"
    static let points = "points"
    static let redemption = "redemption"
    static let report = "report"
}

// MARK: - Payloads (מקודדים לתוך record.payload)

struct SettingsPayload: Codable {
    var familyName: String; var autoApprove: Bool; var approvalHour: Int
    var understandingCheckEvery: Int; var allowCashConversion: Bool
}

struct ChildPayload: Codable {
    var name: String; var birthYear: Int; var grade: String
    var world: String; var yomiStyle: String; var reminderIntensity: String
    var yomiColorHex: String; var savedGoalRewardTitle: String?
}

struct StepPayload: Codable { var order: Int; var text: String; var estMinutes: Int }

struct TaskPayload: Codable {
    var title: String; var category: String; var dayPart: String
    var points: Int; var estMinutes: Int; var kind: String; var icon: String
    var assignedChildName: String?; var isRotation: Bool; var steps: [StepPayload]
}

struct AssignmentPayload: Codable {
    var taskUuid: String?; var childName: String; var date: Date
    var scheduledAt: Date?; var status: String; var stepsDone: [Int]
    var doneAt: Date?; var approvedAt: Date?; var parentNote: String?
    var understandingChecked: Bool
}

struct ReportPayload: Codable {
    var childName: String; var taskTitle: String; var kind: String; var reason: String
    var freeText: String?; var needsParent: Bool; var resolved: Bool; var createdAt: Date
}

struct PointsPayload: Codable {
    var childName: String; var amount: Int; var reason: String
    var detail: String; var status: String; var createdAt: Date
}

struct RewardPayload: Codable {
    var title: String; var emoji: String; var price: Int; var tier: String
    var childName: String?; var maxPerPeriod: Int?; var periodDays: Int?
    var needsScheduling: Bool; var weekendOnly: Bool
    var proposedByChild: Bool; var approved: Bool
}

struct RedemptionPayload: Codable {
    var childName: String; var rewardTitle: String; var price: Int
    var requestedDate: Date?; var status: String; var parentNote: String?; var createdAt: Date
}

// MARK: - Serializer

@MainActor
enum SyncSerializer {

    static let isoFormatter: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    // מפתחות ממוינים כדי שאותו תוכן ייתן תמיד את אותה מחרוזת (זיהוי שינויים לפי hash)
    private static let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        e.outputFormatting = [.sortedKeys]
        return e
    }()

    private static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    private static func fetchAll<T: PersistentModel>(_ type: T.Type, _ context: ModelContext) -> [T] {
        (try? context.fetch(FetchDescriptor<T>())) ?? []
    }

    private static func encodePayload<T: Encodable>(_ payload: T) -> String {
        guard let data = try? encoder.encode(payload) else { return "{}" }
        return String(data: data, encoding: .utf8) ?? "{}"
    }

    private static func record(uuid: String, entity: String, updatedAt: Date, payload: String) -> SyncRecord {
        SyncRecord(uuid: uuid, entity: entity,
                   updatedAt: isoFormatter.string(from: updatedAt),
                   deleted: false, payload: payload)
    }

    // MARK: Gather — כל הרשומות המקומיות כרשומות סנכרון

    static func gatherRecords(context: ModelContext) -> [SyncRecord] {
        var records: [SyncRecord] = []

        for s in fetchAll(FamilySettings.self, context) {
            records.append(record(uuid: s.uuid, entity: SyncEntity.settings, updatedAt: s.updatedAt,
                payload: encodePayload(SettingsPayload(
                    familyName: s.familyName, autoApprove: s.autoApprove, approvalHour: s.approvalHour,
                    understandingCheckEvery: s.understandingCheckEvery, allowCashConversion: s.allowCashConversion))))
        }
        for c in fetchAll(Child.self, context) {
            records.append(record(uuid: c.uuid, entity: SyncEntity.child, updatedAt: c.updatedAt,
                payload: encodePayload(ChildPayload(
                    name: c.name, birthYear: c.birthYear, grade: c.grade, world: c.worldRaw,
                    yomiStyle: c.yomiStyleRaw, reminderIntensity: c.reminderIntensityRaw,
                    yomiColorHex: c.yomiColorHex, savedGoalRewardTitle: c.savedGoalRewardTitle))))
        }
        for t in fetchAll(ChoreTask.self, context) {
            records.append(record(uuid: t.uuid, entity: SyncEntity.task, updatedAt: t.updatedAt,
                payload: encodePayload(TaskPayload(
                    title: t.title, category: t.categoryRaw, dayPart: t.dayPartRaw,
                    points: t.points, estMinutes: t.estMinutes, kind: t.kindRaw, icon: t.icon,
                    assignedChildName: t.assignedChildName, isRotation: t.isRotation,
                    steps: t.sortedSteps.map { StepPayload(order: $0.order, text: $0.text, estMinutes: $0.estMinutes) }))))
        }
        for r in fetchAll(RewardItem.self, context) {
            records.append(record(uuid: r.uuid, entity: SyncEntity.reward, updatedAt: r.updatedAt,
                payload: encodePayload(RewardPayload(
                    title: r.title, emoji: r.emoji, price: r.price, tier: r.tierRaw,
                    childName: r.childName, maxPerPeriod: r.maxPerPeriod, periodDays: r.periodDays,
                    needsScheduling: r.needsScheduling, weekendOnly: r.weekendOnly,
                    proposedByChild: r.proposedByChild, approved: r.approved))))
        }
        for a in fetchAll(Assignment.self, context) {
            records.append(record(uuid: a.uuid, entity: SyncEntity.assignment, updatedAt: a.updatedAt,
                payload: encodePayload(AssignmentPayload(
                    taskUuid: a.task?.uuid, childName: a.childName, date: a.date,
                    scheduledAt: a.scheduledAt, status: a.statusRaw, stepsDone: a.stepsDone,
                    doneAt: a.doneAt, approvedAt: a.approvedAt, parentNote: a.parentNote,
                    understandingChecked: a.understandingChecked))))
        }
        for p in fetchAll(PointsEntry.self, context) {
            records.append(record(uuid: p.uuid, entity: SyncEntity.points, updatedAt: p.updatedAt,
                payload: encodePayload(PointsPayload(
                    childName: p.childName, amount: p.amount, reason: p.reason,
                    detail: p.detail, status: p.statusRaw, createdAt: p.createdAt))))
        }
        for r in fetchAll(Redemption.self, context) {
            records.append(record(uuid: r.uuid, entity: SyncEntity.redemption, updatedAt: r.updatedAt,
                payload: encodePayload(RedemptionPayload(
                    childName: r.childName, rewardTitle: r.rewardTitle, price: r.price,
                    requestedDate: r.requestedDate, status: r.statusRaw,
                    parentNote: r.parentNote, createdAt: r.createdAt))))
        }
        for d in fetchAll(DifficultyReport.self, context) {
            records.append(record(uuid: d.uuid, entity: SyncEntity.report, updatedAt: d.updatedAt,
                payload: encodePayload(ReportPayload(
                    childName: d.childName, taskTitle: d.taskTitle, kind: d.kind, reason: d.reason,
                    freeText: d.freeText, needsParent: d.needsParent, resolved: d.resolved,
                    createdAt: d.createdAt))))
        }
        for t in fetchAll(Tombstone.self, context) {
            records.append(SyncRecord(uuid: t.uuid, entity: t.entity,
                                      updatedAt: isoFormatter.string(from: t.updatedAt),
                                      deleted: true, payload: "{}"))
        }
        return records
    }

    // MARK: Apply — מיזוג רשומות מהשרת לתוך SwiftData

    static func apply(records: [SyncRecord], context: ModelContext) {
        // סדר קבוע: קטלוגים לפני רשומות שמפנות אליהם (assignment → task)
        let order = [SyncEntity.settings, SyncEntity.child, SyncEntity.task, SyncEntity.reward,
                     SyncEntity.assignment, SyncEntity.points, SyncEntity.redemption, SyncEntity.report]
        let live = records.filter { !$0.deleted }
        let dead = records.filter { $0.deleted }

        var tasksByUuid: [String: ChoreTask] = [:]
        for t in fetchAll(ChoreTask.self, context) { tasksByUuid[t.uuid] = t }

        for entity in order {
            for rec in live where rec.entity == entity {
                guard let remoteDate = isoFormatter.date(from: rec.updatedAt)
                        ?? ISO8601DateFormatter().date(from: rec.updatedAt),
                      let data = rec.payload.data(using: .utf8) else { continue }
                applyOne(rec, remoteDate: remoteDate, data: data,
                         tasksByUuid: &tasksByUuid, context: context)
            }
        }

        // מחיקות מהשרת — מסירים מקומית אם עדיין קיים
        for rec in dead { deleteLocal(uuid: rec.uuid, entity: rec.entity, context: context) }

        try? context.save()
    }

    private static func applyOne(_ rec: SyncRecord, remoteDate: Date, data: Data,
                                 tasksByUuid: inout [String: ChoreTask], context: ModelContext) {
        func newer(_ localDate: Date) -> Bool { remoteDate > localDate.addingTimeInterval(0.001) }

        switch rec.entity {
        case SyncEntity.settings:
            guard let p = try? decoder.decode(SettingsPayload.self, from: data) else { return }
            if let s = fetchAll(FamilySettings.self, context).first(where: { $0.uuid == rec.uuid }) {
                guard newer(s.updatedAt) else { return }
                s.familyName = p.familyName; s.autoApprove = p.autoApprove; s.approvalHour = p.approvalHour
                s.understandingCheckEvery = p.understandingCheckEvery; s.allowCashConversion = p.allowCashConversion
                s.updatedAt = remoteDate
            } else {
                let s = FamilySettings(familyName: p.familyName, autoApprove: p.autoApprove,
                                       approvalHour: p.approvalHour,
                                       understandingCheckEvery: p.understandingCheckEvery,
                                       allowCashConversion: p.allowCashConversion)
                s.uuid = rec.uuid; s.updatedAt = remoteDate
                context.insert(s)
            }

        case SyncEntity.child:
            guard let p = try? decoder.decode(ChildPayload.self, from: data) else { return }
            if let c = fetchAll(Child.self, context).first(where: { $0.uuid == rec.uuid }) {
                guard newer(c.updatedAt) else { return }
                c.name = p.name; c.birthYear = p.birthYear; c.grade = p.grade
                c.worldRaw = p.world; c.yomiStyleRaw = p.yomiStyle
                c.reminderIntensityRaw = p.reminderIntensity; c.yomiColorHex = p.yomiColorHex
                c.savedGoalRewardTitle = p.savedGoalRewardTitle
                c.updatedAt = remoteDate
            } else {
                let c = Child(name: p.name, birthYear: p.birthYear, grade: p.grade,
                              world: ThemeWorld(rawValue: p.world) ?? .animals,
                              yomiStyle: YomiStyle(rawValue: p.yomiStyle) ?? .excited,
                              reminderIntensity: ReminderIntensity(rawValue: p.reminderIntensity) ?? .normal,
                              yomiColorHex: p.yomiColorHex)
                c.savedGoalRewardTitle = p.savedGoalRewardTitle
                c.uuid = rec.uuid; c.updatedAt = remoteDate
                context.insert(c)
            }

        case SyncEntity.task:
            guard let p = try? decoder.decode(TaskPayload.self, from: data) else { return }
            let steps = { p.steps.map { TaskStep(order: $0.order, text: $0.text, estMinutes: $0.estMinutes) } }
            if let t = tasksByUuid[rec.uuid] {
                guard newer(t.updatedAt) else { return }
                t.title = p.title; t.categoryRaw = p.category; t.dayPartRaw = p.dayPart
                t.points = p.points; t.estMinutes = p.estMinutes; t.kindRaw = p.kind; t.icon = p.icon
                t.assignedChildName = p.assignedChildName; t.isRotation = p.isRotation
                for old in t.steps { context.delete(old) }
                t.steps = steps()
                t.updatedAt = remoteDate
            } else {
                let t = ChoreTask(title: p.title,
                                  category: TaskCategory(rawValue: p.category) ?? .home,
                                  dayPart: DayPart(rawValue: p.dayPart) ?? .afternoon,
                                  points: p.points, estMinutes: p.estMinutes,
                                  kind: TaskKind(rawValue: p.kind) ?? .mandatory,
                                  icon: p.icon, assignedChildName: p.assignedChildName,
                                  isRotation: p.isRotation, steps: steps())
                t.uuid = rec.uuid; t.updatedAt = remoteDate
                context.insert(t)
                tasksByUuid[rec.uuid] = t
            }

        case SyncEntity.reward:
            guard let p = try? decoder.decode(RewardPayload.self, from: data) else { return }
            if let r = fetchAll(RewardItem.self, context).first(where: { $0.uuid == rec.uuid }) {
                guard newer(r.updatedAt) else { return }
                r.title = p.title; r.emoji = p.emoji; r.price = p.price; r.tierRaw = p.tier
                r.childName = p.childName; r.maxPerPeriod = p.maxPerPeriod; r.periodDays = p.periodDays
                r.needsScheduling = p.needsScheduling; r.weekendOnly = p.weekendOnly
                r.proposedByChild = p.proposedByChild; r.approved = p.approved
                r.updatedAt = remoteDate
            } else {
                let r = RewardItem(title: p.title, emoji: p.emoji, price: p.price,
                                   tier: RewardTier(rawValue: p.tier) ?? .small,
                                   childName: p.childName, maxPerPeriod: p.maxPerPeriod,
                                   periodDays: p.periodDays, needsScheduling: p.needsScheduling,
                                   weekendOnly: p.weekendOnly, proposedByChild: p.proposedByChild,
                                   approved: p.approved)
                r.uuid = rec.uuid; r.updatedAt = remoteDate
                context.insert(r)
            }

        case SyncEntity.assignment:
            guard let p = try? decoder.decode(AssignmentPayload.self, from: data) else { return }
            let task = p.taskUuid.flatMap { tasksByUuid[$0] }
            if let a = fetchAll(Assignment.self, context).first(where: { $0.uuid == rec.uuid }) {
                guard newer(a.updatedAt) else { return }
                a.childName = p.childName; a.date = p.date; a.scheduledAt = p.scheduledAt
                a.statusRaw = p.status; a.stepsDone = p.stepsDone; a.doneAt = p.doneAt
                a.approvedAt = p.approvedAt; a.parentNote = p.parentNote
                a.understandingChecked = p.understandingChecked
                if a.task == nil { a.task = task }
                a.updatedAt = remoteDate
            } else if let task {
                let a = Assignment(task: task, childName: p.childName, date: p.date, scheduledAt: p.scheduledAt)
                a.statusRaw = p.status; a.stepsDone = p.stepsDone; a.doneAt = p.doneAt
                a.approvedAt = p.approvedAt; a.parentNote = p.parentNote
                a.understandingChecked = p.understandingChecked
                a.uuid = rec.uuid; a.updatedAt = remoteDate
                context.insert(a)
            }

        case SyncEntity.points:
            guard let p = try? decoder.decode(PointsPayload.self, from: data) else { return }
            if let e = fetchAll(PointsEntry.self, context).first(where: { $0.uuid == rec.uuid }) {
                guard newer(e.updatedAt) else { return }
                e.childName = p.childName; e.amount = p.amount; e.reason = p.reason
                e.detail = p.detail; e.statusRaw = p.status; e.createdAt = p.createdAt
                e.updatedAt = remoteDate
            } else {
                let e = PointsEntry(childName: p.childName, amount: p.amount,
                                    reason: p.reason, detail: p.detail, status: p.status)
                e.createdAt = p.createdAt
                e.uuid = rec.uuid; e.updatedAt = remoteDate
                context.insert(e)
            }

        case SyncEntity.redemption:
            guard let p = try? decoder.decode(RedemptionPayload.self, from: data) else { return }
            if let r = fetchAll(Redemption.self, context).first(where: { $0.uuid == rec.uuid }) {
                guard newer(r.updatedAt) else { return }
                r.childName = p.childName; r.rewardTitle = p.rewardTitle; r.price = p.price
                r.requestedDate = p.requestedDate; r.statusRaw = p.status
                r.parentNote = p.parentNote; r.createdAt = p.createdAt
                r.updatedAt = remoteDate
            } else {
                let r = Redemption(childName: p.childName, rewardTitle: p.rewardTitle,
                                   price: p.price, requestedDate: p.requestedDate)
                r.statusRaw = p.status; r.parentNote = p.parentNote; r.createdAt = p.createdAt
                r.uuid = rec.uuid; r.updatedAt = remoteDate
                context.insert(r)
            }

        case SyncEntity.report:
            guard let p = try? decoder.decode(ReportPayload.self, from: data) else { return }
            if let d = fetchAll(DifficultyReport.self, context).first(where: { $0.uuid == rec.uuid }) {
                guard newer(d.updatedAt) else { return }
                d.childName = p.childName; d.taskTitle = p.taskTitle; d.kind = p.kind
                d.reason = p.reason; d.freeText = p.freeText; d.needsParent = p.needsParent
                d.resolved = p.resolved; d.createdAt = p.createdAt
                d.updatedAt = remoteDate
            } else {
                let d = DifficultyReport(childName: p.childName, taskTitle: p.taskTitle,
                                         kind: p.kind, reason: p.reason, freeText: p.freeText,
                                         needsParent: p.needsParent)
                d.resolved = p.resolved; d.createdAt = p.createdAt
                d.uuid = rec.uuid; d.updatedAt = remoteDate
                context.insert(d)
            }

        default:
            break
        }
    }

    private static func deleteLocal(uuid: String, entity: String, context: ModelContext) {
        switch entity {
        case SyncEntity.task:
            if let m = fetchAll(ChoreTask.self, context).first(where: { $0.uuid == uuid }) { context.delete(m) }
        case SyncEntity.reward:
            if let m = fetchAll(RewardItem.self, context).first(where: { $0.uuid == uuid }) { context.delete(m) }
        case SyncEntity.assignment:
            if let m = fetchAll(Assignment.self, context).first(where: { $0.uuid == uuid }) { context.delete(m) }
        case SyncEntity.child:
            if let m = fetchAll(Child.self, context).first(where: { $0.uuid == uuid }) { context.delete(m) }
        case SyncEntity.redemption:
            if let m = fetchAll(Redemption.self, context).first(where: { $0.uuid == uuid }) { context.delete(m) }
        case SyncEntity.report:
            if let m = fetchAll(DifficultyReport.self, context).first(where: { $0.uuid == uuid }) { context.delete(m) }
        case SyncEntity.points:
            if let m = fetchAll(PointsEntry.self, context).first(where: { $0.uuid == uuid }) { context.delete(m) }
        default: break
        }
    }

    /// מוחק מודל מקומית ורושם tombstone כדי שהמחיקה תגיע לשאר המכשירים
    static func deleteAndTombstone<T: PersistentModel>(_ model: T, uuid: String, entity: String, context: ModelContext) {
        context.insert(Tombstone(uuid: uuid, entity: entity))
        context.delete(model)
        try? context.save()
    }
}

import Foundation
import SwiftData

/// נתוני הפיילוט הביתי: הילה (13) ונועם (10), קטלוג משימות ועולם הטבות (פרקים 3, 9.1, 9.9)
enum SeedData {

    static func seedIfNeeded(context: ModelContext) {
        let existing = (try? context.fetchCount(FetchDescriptor<Child>())) ?? 0
        guard existing == 0 else { return }

        context.insert(FamilySettings())

        let currentYear = Calendar.current.component(.year, from: .now)
        let hila = Child(name: "הילה", birthYear: currentYear - 13, grade: "ח'",
                         world: .beauty, yomiStyle: .calm)
        let noam = Child(name: "נועם", birthYear: currentYear - 10, grade: "ה'",
                         world: .soccer, yomiStyle: .excited)
        context.insert(hila)
        context.insert(noam)

        // --- קטלוג משימות (פרק 9.1) ---
        let tasks: [ChoreTask] = [
            // בוקר
            ChoreTask(title: "צחצוח שיניים בוקר", category: .hygiene, dayPart: .morning,
                      points: 5, estMinutes: 3, icon: "mouth.fill"),
            ChoreTask(title: "סידור המיטה", category: .home, dayPart: .morning,
                      points: 5, estMinutes: 3, icon: "bed.double.fill",
                      steps: [TaskStep(order: 1, text: "ליישר את הסדין"),
                              TaskStep(order: 2, text: "לקפל את השמיכה"),
                              TaskStep(order: 3, text: "לסדר את הכרית בראש המיטה")]),
            ChoreTask(title: "החלפת בגדים", category: .hygiene, dayPart: .morning,
                      points: 5, estMinutes: 5, icon: "tshirt.fill"),
            ChoreTask(title: "בדיקת תיק", category: .school, dayPart: .morning,
                      points: 5, estMinutes: 3, icon: "backpack.fill"),

            // אחר הצהריים
            ChoreTask(title: "הוצאת קופסאות ואוכל מהתיק", category: .home, dayPart: .afternoon,
                      points: 5, estMinutes: 2, icon: "takeoutbag.and.cup.and.straw.fill"),
            ChoreTask(title: "שיעורי בית", category: .school, dayPart: .afternoon,
                      points: 20, estMinutes: 45, icon: "pencil.and.list.clipboard"),
            ChoreTask(title: "פינוי מדיח", category: .home, dayPart: .afternoon,
                      points: 10, estMinutes: 5, icon: "dishwasher.fill", isRotation: true,
                      steps: [TaskStep(order: 1, text: "לפתוח ולתת לאדים לצאת"),
                              TaskStep(order: 2, text: "כוסות וכלים למדף שלהם"),
                              TaskStep(order: 3, text: "צלחות לארון"),
                              TaskStep(order: 4, text: "סכו\"ם למגירה")]),
            ChoreTask(title: "סידור הסלון", category: .home, dayPart: .afternoon,
                      points: 10, estMinutes: 10, kind: .menu, icon: "sofa.fill",
                      steps: [TaskStep(order: 1, text: "כריות לספה"),
                              TaskStep(order: 2, text: "שמיכה מקופלת לסלסלה"),
                              TaskStep(order: 3, text: "שלט על השולחן"),
                              TaskStep(order: 4, text: "כלים לכיור"),
                              TaskStep(order: 5, text: "צעצועים וחפצים לחדרים")]),
            ChoreTask(title: "שאיבת רצפה", category: .home, dayPart: .afternoon,
                      points: 10, estMinutes: 10, kind: .menu, icon: "fan.fill"),
            ChoreTask(title: "הוצאת זבל", category: .home, dayPart: .afternoon,
                      points: 5, estMinutes: 3, kind: .menu, icon: "trash.fill"),
            ChoreTask(title: "עריכת שולחן לארוחת ערב", category: .home, dayPart: .afternoon,
                      points: 5, estMinutes: 5, icon: "fork.knife", isRotation: true),
            ChoreTask(title: "שתיית מים", category: .health, dayPart: .afternoon,
                      points: 5, estMinutes: 1, icon: "waterbottle.fill"),
            ChoreTask(title: "זמן בחוץ", category: .health, dayPart: .afternoon,
                      points: 10, estMinutes: 30, kind: .menu, icon: "figure.run"),

            // ערב
            ChoreTask(title: "מקלחת בזמן", category: .hygiene, dayPart: .evening,
                      points: 10, estMinutes: 15, icon: "shower.fill"),
            ChoreTask(title: "צחצוח שיניים ערב", category: .hygiene, dayPart: .evening,
                      points: 5, estMinutes: 3, icon: "mouth.fill"),
            ChoreTask(title: "הכנת תיק למחר", category: .school, dayPart: .evening,
                      points: 10, estMinutes: 5, icon: "backpack.fill",
                      steps: [TaskStep(order: 1, text: "לבדוק מערכת של מחר"),
                              TaskStep(order: 2, text: "להכניס ספרים ומחברות"),
                              TaskStep(order: 3, text: "קופסת אוכל ובקבוק ליד התיק")]),
            ChoreTask(title: "הכנת בגדים למחר", category: .evening, dayPart: .evening,
                      points: 5, estMinutes: 3, icon: "tshirt"),
            ChoreTask(title: "טלפון לטעינה מחוץ לחדר", category: .evening, dayPart: .evening,
                      points: 10, estMinutes: 1, icon: "iphone.and.arrow.forward"),
        ]
        tasks.forEach { context.insert($0) }

        // --- עולם ההטבות (פרק 9.9 + ההטבות של הילה ונועם) ---
        let rewards: [RewardItem] = [
            // משותפות
            RewardItem(title: "לבחור את ארוחת הערב", emoji: "🍝", price: 80, tier: .small),
            RewardItem(title: "לבחור סרט משפחתי", emoji: "🎬", price: 100, tier: .small),
            RewardItem(title: "מושב קדמי לשבוע", emoji: "🚗", price: 120, tier: .small),
            RewardItem(title: "קינוח מיוחד", emoji: "🍨", price: 100, tier: .small),
            RewardItem(title: "ערב משחקי קופסה", emoji: "🎲", price: 350, tier: .qualityTime, needsScheduling: true),
            RewardItem(title: "דייט אחד על אחד עם הורה", emoji: "💛", price: 400, tier: .qualityTime, needsScheduling: true),
            RewardItem(title: "אפייה משותפת", emoji: "🧁", price: 300, tier: .qualityTime, needsScheduling: true),
            RewardItem(title: "חבר ישן אצלנו", emoji: "🛌", price: 900, tier: .experience, needsScheduling: true, weekendOnly: true),
            RewardItem(title: "באולינג", emoji: "🎳", price: 1000, tier: .experience, needsScheduling: true),
            RewardItem(title: "קולנוע", emoji: "🍿", price: 1000, tier: .experience, needsScheduling: true),

            // של הילה
            RewardItem(title: "שופינג בקניון", emoji: "🛍️", price: 2000, tier: .big,
                       childName: "הילה", maxPerPeriod: 1, periodDays: 30, needsScheduling: true),
            RewardItem(title: "כסף לחיסכון", emoji: "💰", price: 1800, tier: .big, childName: "הילה"),
            RewardItem(title: "מסעדה במקום ארוחה בבית", emoji: "🍽️", price: 1000, tier: .experience,
                       childName: "הילה", needsScheduling: true),
            RewardItem(title: "יום חופש מהלימודים", emoji: "🏖️", price: 4000, tier: .mega,
                       childName: "הילה", maxPerPeriod: 1, periodDays: 90, needsScheduling: true),

            // של נועם
            RewardItem(title: "לישון ב-22:30", emoji: "🌙", price: 200, tier: .permission,
                       childName: "נועם", maxPerPeriod: 1, periodDays: 7),
            RewardItem(title: "להירדם עם טלוויזיה", emoji: "📺", price: 250, tier: .permission,
                       childName: "נועם", maxPerPeriod: 1, periodDays: 7),
            RewardItem(title: "תוספת זמן מסך לשבוע", emoji: "⏰", price: 300, tier: .permission, childName: "נועם"),
            RewardItem(title: "כסף למשחק בטלפון", emoji: "🎮", price: 1600, tier: .big,
                       childName: "נועם", maxPerPeriod: 1, periodDays: 30),
            RewardItem(title: "יום לימודים מקוצר", emoji: "🕑", price: 2500, tier: .big,
                       childName: "נועם", maxPerPeriod: 1, periodDays: 90, needsScheduling: true),
            RewardItem(title: "יום חופש מהלימודים", emoji: "🏖️", price: 4000, tier: .mega,
                       childName: "נועם", maxPerPeriod: 1, periodDays: 90, needsScheduling: true),
        ]
        rewards.forEach { context.insert($0) }

        // משימות להיום לשני הילדים
        createTodayAssignments(context: context, children: [hila, noam], tasks: tasks)

        try? context.save()
    }

    /// יוצר משימות להיום: משימות חובה לכל ילד, ותורנויות לסירוגין
    static func createTodayAssignments(context: ModelContext, children: [Child], tasks: [ChoreTask]) {
        let today = Calendar.current.startOfDay(for: .now)
        let dayNumber = Calendar.current.ordinality(of: .day, in: .era, for: .now) ?? 0

        for task in tasks {
            if task.isRotation {
                // תורנות מתחלפת יומית (פרק 9.4)
                let assignee = children[dayNumber % children.count]
                context.insert(Assignment(task: task, childName: assignee.name, date: today,
                                          scheduledAt: defaultTime(for: task, on: today)))
            } else if task.kind == .mandatory {
                for child in children {
                    if let name = task.assignedChildName, name != child.name { continue }
                    context.insert(Assignment(task: task, childName: child.name, date: today,
                                              scheduledAt: defaultTime(for: task, on: today)))
                }
            }
            // משימות תפריט נשארות ב"מגש" — הילד גורר אותן ללו"ז בעצמו
        }
    }

    static func defaultTime(for task: ChoreTask, on day: Date) -> Date {
        let hour: Int
        switch task.dayPart {
        case .morning: hour = 7
        case .afternoon: hour = 16
        case .evening: hour = 19
        }
        return Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: day) ?? day
    }
}

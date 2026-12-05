import SwiftUI
import SwiftData

/// "קשה לי": הילד בוחר סיבה, וכל סיבה מקבלת עזרה מותאמת (פרק 9.3).
/// בחירת סיבה לעולם לא מורידה נקודות, ולעולם לא נשלחת להורה כ"תלונה".
struct StuckSheet: View {
    @Bindable var assignment: Assignment
    let child: Child
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var selectedReason: StuckReason?
    @State private var freeText = ""

    var body: some View {
        NavigationStack {
            Group {
                if let reason = selectedReason {
                    helpView(for: reason)
                } else {
                    reasonList
                }
            }
            .navigationTitle("מה קורה עם זה?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("סגירה") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private var reasonList: some View {
        List {
            Section {
                ForEach(StuckReason.allCases) { reason in
                    Button {
                        selectedReason = reason
                        record(reason)
                    } label: {
                        Text(reason.title)
                            .font(.yomiBody())
                            .foregroundStyle(Color.yomiInk)
                    }
                }
            } header: {
                VStack(spacing: 8) {
                    YomiCharacterView(mood: .encouraging, glow: 0.4, size: 70)
                    Text("זה בסדר גמור. מה מתאים?")
                        .font(.yomiBold(16))
                }
                .frame(maxWidth: .infinity)
                .textCase(nil)
            }
        }
    }

    @ViewBuilder
    private func helpView(for reason: StuckReason) -> some View {
        let task = assignment.task
        ScrollView {
            VStack(spacing: 16) {
                YomiCharacterView(mood: .encouraging, glow: 0.5, size: 80)

                switch reason {
                case .unclear:
                    // מציג את השלבים ואת תמונת היעד, ומציע לשאול הורה
                    helpText("בוא נראה יחד את השלבים — ואם עדיין לא ברור, שואלים את אמא או אבא. זו בדיוק הסיבה שאני פה!")
                    if let steps = task?.sortedSteps, !steps.isEmpty {
                        stepsPreview(steps)
                    }
                    Button("לשאול את אמא או אבא 💬") {
                        sendParentRequest("לא ברור מה צריך לעשות ב\(task?.title ?? "משימה")")
                    }
                    .buttonStyle(PillButtonStyle())

                case .whereToStart:
                    // רק הצעד הראשון
                    helpText("רק את זה, ואז נראה:")
                    if let first = task?.sortedSteps.first {
                        Text("👈 \(first.text)")
                            .font(.yomiTitle(20))
                            .padding()
                            .frame(maxWidth: .infinity)
                            .softCard()
                    } else {
                        Text("👈 פשוט להתחיל, דקה אחת בלבד")
                            .font(.yomiTitle(20))
                    }
                    doneButton

                case .tooBig:
                    helpText("מפרקים לצעדים זעירים. רק 5 דקות — ומי יודע, אולי זה כל מה שצריך:")
                    if let steps = task?.sortedSteps, !steps.isEmpty {
                        stepsPreview(steps)
                    }
                    doneButton

                case .noEnergy:
                    helpText("קורה לכולם. נדחה לשעה שנוחה לך?")
                    postponeButtons

                case .busyDay:
                    helpText("יום עמוס! אפשר להעביר משימה למחר או לסדר מחדש את הלו\"ז.")
                    Button("להעביר למחר 📅") {
                        postpone(byDays: 1)
                    }
                    .buttonStyle(PillButtonStyle(color: .yomiSky))

                case .missingSomething:
                    helpText("מה חסר? נשלח להורה בקשה ספציפית:")
                    TextField("למשל: נגמר סבון הכלים", text: $freeText)
                        .textFieldStyle(.roundedBorder)
                        .padding(.horizontal)
                    Button("לשלוח להורה 📨") {
                        sendParentRequest("חסר לי: \(freeText.isEmpty ? "משהו בשביל " + (task?.title ?? "") : freeText)")
                    }
                    .buttonStyle(PillButtonStyle())
                    .disabled(freeText.isEmpty)

                case .somethingBothering:
                    helpText("אני פה איתך 💛 רוצה לדבר עם אמא או אבא? אני יכול לבקש בשבילך, בלי פרטים.")
                    Button("כן, תבקש שיחה 💬") {
                        sendParentRequest("מבקש/ת לדבר איתכם על משהו")
                    }
                    .buttonStyle(PillButtonStyle(color: .yomiCheeks))

                case .other:
                    helpText("ספר לי מה קורה:")
                    TextField("כתיבה חופשית...", text: $freeText, axis: .vertical)
                        .textFieldStyle(.roundedBorder)
                        .lineLimit(3...6)
                        .padding(.horizontal)
                    Button("לשלוח ליומי") {
                        record(reason, freeText: freeText)
                        dismiss()
                    }
                    .buttonStyle(PillButtonStyle())
                    .disabled(freeText.isEmpty)
                }

                Text(Flashes.encouragement())
                    .font(.yomiBody(14))
                    .foregroundStyle(.secondary)
            }
            .padding()
        }
    }

    private func helpText(_ text: String) -> some View {
        Text(text)
            .font(.yomiBody(17))
            .multilineTextAlignment(.center)
            .padding(.horizontal)
    }

    private func stepsPreview(_ steps: [TaskStep]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(steps, id: \.order) { step in
                HStack {
                    Text("\(step.order).")
                        .font(.yomiBold(15))
                        .foregroundStyle(Color.yomiPrimary)
                    Text(step.text).font(.yomiBody(15))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .softCard()
    }

    private var doneButton: some View {
        Button("סבבה, אני על זה 💪") { dismiss() }
            .buttonStyle(PillButtonStyle(color: .yomiMint))
    }

    private var postponeButtons: some View {
        HStack(spacing: 10) {
            ForEach([1, 2, 3], id: \.self) { hours in
                Button("בעוד \(hours) שע'") {
                    postpone(byHours: hours)
                }
                .buttonStyle(PillButtonStyle(color: .yomiSky))
            }
        }
    }

    private func postpone(byHours hours: Int = 0, byDays days: Int = 0) {
        ReminderService.cancelReminders(for: assignment)
        let base = assignment.scheduledAt ?? .now
        var newTime = Calendar.current.date(byAdding: .hour, value: hours, to: base) ?? base
        if days > 0 {
            newTime = Calendar.current.date(byAdding: .day, value: days, to: base) ?? base
            assignment.date = Calendar.current.startOfDay(for: newTime)
        }
        assignment.scheduledAt = newTime
        assignment.status = .postponed
        try? context.save()
        ReminderService.scheduleReminders(for: assignment)
        dismiss()
    }

    private func sendParentRequest(_ text: String) {
        record(selectedReason ?? .other, freeText: text, needsParent: true)
        dismiss()
    }

    private func record(_ reason: StuckReason, freeText: String? = nil, needsParent: Bool = false) {
        context.insert(DifficultyReport(
            childName: child.name,
            taskTitle: assignment.task?.title ?? "",
            kind: "stuck",
            reason: reason.rawValue,
            freeText: freeText,
            needsParent: needsParent))
        try? context.save()
    }
}

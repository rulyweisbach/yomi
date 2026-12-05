import SwiftUI
import SwiftData

/// לוח הזמנים: ציר זמן של כל היום בשלושה גושים + מגש משימות (פרקים 7.1, 9.5)
struct ScheduleView: View {
    let child: Child
    @Environment(\.modelContext) private var context
    @Query private var assignments: [Assignment]
    @Query private var tasks: [ChoreTask]

    @State private var pickingTimeFor: Assignment?

    private var todayAssignments: [Assignment] {
        assignments.filter { $0.childName == child.name && Calendar.current.isDateInToday($0.date) }
    }

    /// מגש: משימות תפריט שעוד לא שובצו להיום
    private var trayTasks: [ChoreTask] {
        let assignedTaskTitles = Set(todayAssignments.compactMap { $0.task?.title })
        return tasks.filter { task in
            task.kind == .menu &&
            !assignedTaskTitles.contains(task.title) &&
            (task.assignedChildName == nil || task.assignedChildName == child.name)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(DayPart.allCases) { part in
                    Section {
                        let items = todayAssignments
                            .filter { $0.task?.dayPart == part }
                            .sorted { ($0.scheduledAt ?? .distantFuture) < ($1.scheduledAt ?? .distantFuture) }
                        if items.isEmpty {
                            Text("אין משימות")
                                .font(.yomiBody(14))
                                .foregroundStyle(.tertiary)
                        }
                        ForEach(items) { assignment in
                            if let task = assignment.task {
                                NavigationLink {
                                    TaskCardView(assignment: assignment, child: child)
                                } label: {
                                    ScheduleRow(assignment: assignment, task: task)
                                }
                                .swipeActions(edge: .trailing) {
                                    Button("שעה אחרת") { pickingTimeFor = assignment }
                                        .tint(.yomiSky)
                                }
                            }
                        }
                    } header: {
                        Label(part.title, systemImage: part.symbol)
                            .font(.yomiBold(15))
                    }
                }

                // מגש המשימות — "בחר 2 מתוך 5 מטלות בית היום"
                if !trayTasks.isEmpty {
                    Section {
                        ForEach(trayTasks) { task in
                            HStack {
                                Image(systemName: task.icon)
                                    .foregroundStyle(task.category.color)
                                    .frame(width: 30)
                                VStack(alignment: .leading) {
                                    Text(task.title).font(.yomiBody())
                                    Text("\(task.points) נק' · ~\(task.estMinutes) דק'")
                                        .font(.yomiBody(13))
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Button("לשבץ") {
                                    let assignment = Assignment(
                                        task: task, childName: child.name, date: .now,
                                        scheduledAt: SeedData.defaultTime(for: task, on: Calendar.current.startOfDay(for: .now)))
                                    context.insert(assignment)
                                    try? context.save()
                                    ReminderService.scheduleReminders(for: assignment)
                                }
                                .buttonStyle(.bordered)
                                .tint(.yomiPrimary)
                            }
                        }
                    } header: {
                        Label("מגש המשימות — בחר מה מתאים לך היום", systemImage: "tray.fill")
                            .font(.yomiBold(15))
                    }
                }
            }
            .navigationTitle("לוח הזמנים")
            .sheet(item: $pickingTimeFor) { assignment in
                TimePickerSheet(assignment: assignment)
                    .presentationDetents([.height(320)])
            }
        }
    }
}

struct ScheduleRow: View {
    let assignment: Assignment
    let task: ChoreTask

    var body: some View {
        HStack(spacing: 12) {
            if let at = assignment.scheduledAt {
                Text(at, style: .time)
                    .font(.yomiBold(15))
                    .foregroundStyle(task.category.color)
                    .frame(width: 52)
            }
            Image(systemName: task.icon)
                .foregroundStyle(task.category.color)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(task.title)
                    .font(.yomiBody())
                    .strikethrough(assignment.status == .done || assignment.status == .approved)
                if assignment.status == .postponed {
                    Text("נדחתה — בלי לחץ 💛")
                        .font(.yomiBody(12))
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            statusIcon
        }
    }

    @ViewBuilder
    private var statusIcon: some View {
        switch assignment.status {
        case .done:
            Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.yomiMint)
        case .approved:
            Image(systemName: "checkmark.seal.fill").foregroundStyle(Color.yomiGlow)
        case .rejected:
            Image(systemName: "arrow.counterclockwise.circle").foregroundStyle(.secondary)
        default:
            EmptyView()
        }
    }
}

/// גרסת v1 של שיבוץ: בחירת שעה (גרירה מלאה בציר זמן — בגרסה הבאה)
struct TimePickerSheet: View {
    @Bindable var assignment: Assignment
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var time: Date = .now

    var body: some View {
        VStack(spacing: 16) {
            Text("לאיזו שעה נעביר?")
                .font(.yomiTitle(20))
            DatePicker("שעה", selection: $time, displayedComponents: .hourAndMinute)
                .datePickerStyle(.wheel)
                .labelsHidden()
            Button("שיבוץ 👍") {
                ReminderService.cancelReminders(for: assignment)
                let day = Calendar.current.startOfDay(for: assignment.date)
                let components = Calendar.current.dateComponents([.hour, .minute], from: time)
                assignment.scheduledAt = Calendar.current.date(
                    bySettingHour: components.hour ?? 16,
                    minute: components.minute ?? 0, second: 0, of: day)
                assignment.status = .todo
                try? context.save()
                ReminderService.scheduleReminders(for: assignment)
                dismiss()
            }
            .buttonStyle(PillButtonStyle())
        }
        .padding()
        .onAppear { time = assignment.scheduledAt ?? .now }
    }
}

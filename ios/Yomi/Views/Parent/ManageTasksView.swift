import SwiftUI
import SwiftData

/// ניהול משימות: קטלוג לפי קטגוריה, שלבים, חובה מול תפריט (פרקים 7.2, 9.1, 9.2)
struct ManageTasksView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \ChoreTask.title) private var tasks: [ChoreTask]
    @State private var editingTask: ChoreTask?
    @State private var showNewTask = false

    var body: some View {
        NavigationStack {
            List {
                ForEach(TaskCategory.allCases) { category in
                    let categoryTasks = tasks.filter { $0.category == category }
                    if !categoryTasks.isEmpty {
                        Section {
                            ForEach(categoryTasks) { task in
                                Button {
                                    editingTask = task
                                } label: {
                                    HStack {
                                        Image(systemName: task.icon)
                                            .foregroundStyle(task.category.color)
                                            .frame(width: 28)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(task.title)
                                                .font(.yomiBody())
                                                .foregroundStyle(Color.primary)
                                            HStack(spacing: 6) {
                                                Text(task.dayPart.title)
                                                Text("·")
                                                Text(task.kind.title)
                                                if task.isRotation { Text("· תורנות") }
                                                if !task.steps.isEmpty { Text("· \(task.steps.count) שלבים") }
                                            }
                                            .font(.yomiBody(12))
                                            .foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        Text("\(task.points) נק'")
                                            .font(.yomiBold(14))
                                            .foregroundStyle(Color.yomiGlow)
                                    }
                                }
                            }
                            .onDelete { indexSet in
                                for index in indexSet {
                                    let task = categoryTasks[index]
                                    SyncSerializer.deleteAndTombstone(task, uuid: task.uuid,
                                                                      entity: SyncEntity.task, context: context)
                                }
                                SyncEngine.shared.requestSync(context: context)
                            }
                        } header: {
                            Label(category.title, systemImage: category.symbol)
                                .foregroundStyle(category.color)
                                .font(.yomiBold(14))
                        }
                    }
                }
            }
            .navigationTitle("ניהול משימות")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showNewTask = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                    }
                }
            }
            .sheet(item: $editingTask) { task in
                TaskEditorView(task: task)
            }
            .sheet(isPresented: $showNewTask) {
                TaskEditorView(task: nil)
            }
        }
    }
}

/// עריכת משימה: כל ערך ניתן לשינוי (עקרון "ההורה תמיד יכול להגדיר בעצמו")
struct TaskEditorView: View {
    let task: ChoreTask?
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var category: TaskCategory = .home
    @State private var dayPart: DayPart = .afternoon
    @State private var points = 10
    @State private var estMinutes = 10
    @State private var kind: TaskKind = .mandatory
    @State private var isRotation = false
    @State private var stepTexts: [String] = []
    @State private var newStep = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("המשימה") {
                    TextField("שם המשימה", text: $title)
                    Picker("קטגוריה", selection: $category) {
                        ForEach(TaskCategory.allCases) { category in
                            Text(category.title).tag(category)
                        }
                    }
                    Picker("חלק היום", selection: $dayPart) {
                        ForEach(DayPart.allCases) { part in
                            Text(part.title).tag(part)
                        }
                    }
                }

                Section("ניקוד וזמן") {
                    Stepper("ניקוד: \(points)", value: $points, in: 5...100, step: 5)
                    Stepper("זמן משוער: \(estMinutes) דק'", value: $estMinutes, in: 1...120, step: 5)
                    Picker("סוג", selection: $kind) {
                        Text("חובה").tag(TaskKind.mandatory)
                        Text("תפריט בחירה").tag(TaskKind.menu)
                    }
                    .pickerStyle(.segmented)
                    Toggle("תורנות מתחלפת בין הילדים", isOn: $isRotation)
                }

                Section("שלבים — ככה עושים את זה (פרק 9.2)") {
                    ForEach(stepTexts.indices, id: \.self) { index in
                        HStack {
                            Text("\(index + 1).")
                                .foregroundStyle(Color.yomiPrimary)
                            Text(stepTexts[index])
                        }
                    }
                    .onDelete { stepTexts.remove(atOffsets: $0) }
                    HStack {
                        TextField("שלב חדש...", text: $newStep)
                        Button("הוספה") {
                            guard !newStep.isEmpty else { return }
                            stepTexts.append(newStep)
                            newStep = ""
                        }
                        .disabled(newStep.isEmpty)
                    }
                }
            }
            .navigationTitle(task == nil ? "משימה חדשה" : "עריכת משימה")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("שמירה") { save() }
                        .disabled(title.isEmpty)
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("ביטול") { dismiss() }
                }
            }
            .onAppear { load() }
        }
    }

    private func load() {
        guard let task else { return }
        title = task.title
        category = task.category
        dayPart = task.dayPart
        points = task.points
        estMinutes = task.estMinutes
        kind = task.kind
        isRotation = task.isRotation
        stepTexts = task.sortedSteps.map(\.text)
    }

    private func save() {
        let steps = stepTexts.enumerated().map { TaskStep(order: $0.offset + 1, text: $0.element) }
        if let task {
            task.title = title
            task.category = category
            task.dayPart = dayPart
            task.points = points
            task.estMinutes = estMinutes
            task.kind = kind
            task.isRotation = isRotation
            task.steps = steps
        } else {
            context.insert(ChoreTask(
                title: title, category: category, dayPart: dayPart,
                points: points, estMinutes: estMinutes, kind: kind,
                isRotation: isRotation, steps: steps))
        }
        try? context.save()
        dismiss()
    }
}

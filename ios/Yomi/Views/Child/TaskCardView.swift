import SwiftUI
import SwiftData

/// כרטיס משימה: שלבים, טיימר, "בוצע", "ברור לי?" ו"קשה לי" (פרקים 7.1, 9.2, 9.3)
struct TaskCardView: View {
    @Bindable var assignment: Assignment
    let child: Child
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var showUnderstandingCheck = false
    @State private var showStuckSheet = false
    @State private var showCelebration = false
    @State private var timerRemaining: Int?
    @State private var timer: Timer?

    private var task: ChoreTask? { assignment.task }

    var body: some View {
        ScrollView {
            if let task {
                VStack(spacing: 18) {
                    // כותרת
                    Image(systemName: task.icon)
                        .font(.system(size: 44))
                        .foregroundStyle(.white)
                        .frame(width: 88, height: 88)
                        .background(Circle().fill(task.category.color))
                    Text(task.title)
                        .font(.yomiTitle(24))
                    HStack(spacing: 16) {
                        Label("\(task.points) \(child.world.pointsName)", systemImage: "sparkles")
                        Label("~\(task.estMinutes) דק'", systemImage: "clock")
                        Label(task.category.title, systemImage: task.category.symbol)
                    }
                    .font(.yomiBody(14))
                    .foregroundStyle(.secondary)

                    // תמונת יעד — "ככה זה אמור להיראות" (פרק 9.6)
                    VStack(spacing: 8) {
                        HStack {
                            Text("ככה זה אמור להיראות")
                                .font(.yomiBold())
                            Spacer()
                        }
                        RoundedRectangle(cornerRadius: 16)
                            .fill(task.category.color.opacity(0.15))
                            .frame(height: 120)
                            .overlay {
                                VStack(spacing: 6) {
                                    Image(systemName: "camera.fill")
                                        .font(.system(size: 28))
                                        .foregroundStyle(task.category.color)
                                    Text("ההורה עוד לא צילם תמונת יעד")
                                        .font(.yomiBody(13))
                                        .foregroundStyle(.secondary)
                                }
                            }
                    }
                    .softCard()

                    // השלבים (פרק 9.2) — רשימת סימון עם חגיגה קטנה
                    if !task.steps.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("צעד אחר צעד")
                                .font(.yomiBold())
                            ForEach(task.sortedSteps, id: \.order) { step in
                                let isDone = assignment.stepsDone.contains(step.order)
                                Button {
                                    withAnimation(.spring(duration: 0.3)) {
                                        if isDone {
                                            assignment.stepsDone.removeAll { $0 == step.order }
                                        } else {
                                            assignment.stepsDone.append(step.order)
                                        }
                                        try? context.save()
                                    }
                                } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                                            .font(.system(size: 24))
                                            .foregroundStyle(isDone ? Color.yomiMint : .secondary)
                                        Text(step.text)
                                            .font(.yomiBody())
                                            .strikethrough(isDone)
                                            .foregroundStyle(isDone ? .secondary : Color.yomiInk)
                                        Spacer()
                                        if isDone { Text("🎉").font(.yomiBody(14)) }
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .softCard()
                    }

                    // טיימר חזותי (פרק 9.6)
                    VStack(spacing: 10) {
                        if let remaining = timerRemaining {
                            Text(String(format: "%d:%02d", remaining / 60, remaining % 60))
                                .font(.system(size: 40, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(Color.yomiPrimary)
                            ProgressView(value: 1 - Double(remaining) / Double(task.estMinutes * 60))
                                .tint(.yomiGlow)
                            Button("לעצור") { stopTimer() }
                                .font(.yomiBody(14))
                        } else {
                            Button {
                                startTimer(minutes: task.estMinutes)
                            } label: {
                                Label("להפעיל טיימר של \(task.estMinutes) דקות", systemImage: "hourglass")
                            }
                            .buttonStyle(PillButtonStyle(color: .yomiSky))
                        }
                    }
                    .softCard()

                    // פעולות
                    if assignment.status == .todo || assignment.status == .postponed || assignment.status == .rejected {
                        VStack(spacing: 12) {
                            Button {
                                markDone()
                            } label: {
                                Label("בוצע!", systemImage: "checkmark.circle.fill")
                                    .frame(maxWidth: .infinity)
                                    .font(.yomiBold(20))
                            }
                            .buttonStyle(PillButtonStyle(color: .yomiMint))

                            Button {
                                showStuckSheet = true
                            } label: {
                                Label("קשה לי", systemImage: "hand.raised.fill")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(PillButtonStyle(color: Color(.systemGray5), textColor: .yomiInk))
                        }
                    } else {
                        VStack(spacing: 8) {
                            YomiCharacterView(mood: .celebrating, glow: 1.0, size: 90)
                            Text(assignment.status == .approved ? "אושר! הנקודות אצלך 🌟" : "מחכה לאישור הורה — הנקודות בדרך!")
                                .font(.yomiBold())
                                .foregroundStyle(Color.yomiMint)
                        }
                    }
                }
                .padding()
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .background(Color(.systemGroupedBackground))
        .onAppear {
            // וידוא הבנה בפעם הראשונה (פרק 9.3)
            if !assignment.understandingChecked && assignment.status == .todo {
                showUnderstandingCheck = true
            }
        }
        .onDisappear { stopTimer() }
        .confirmationDialog("ברור לך מה צריך לעשות?", isPresented: $showUnderstandingCheck, titleVisibility: .visible) {
            Button("כן, ברור 👍") { recordUnderstanding("clear") }
            Button("בערך") { recordUnderstanding("partially") }
            Button("לא בדיוק") { recordUnderstanding("unclear") }
        } message: {
            Text("יומי שואל כי חשוב לו שתצליח 💛")
        }
        .sheet(isPresented: $showStuckSheet) {
            StuckSheet(assignment: assignment, child: child)
        }
        .overlay {
            if showCelebration {
                CelebrationOverlay(text: Flashes.celebration(world: child.world))
            }
        }
    }

    private func recordUnderstanding(_ answer: String) {
        assignment.understandingChecked = true
        if answer != "clear", let task {
            context.insert(DifficultyReport(
                childName: child.name, taskTitle: task.title,
                kind: "understanding_check", reason: answer))
        }
        try? context.save()
    }

    private func markDone() {
        assignment.status = .done
        assignment.doneAt = .now
        PointsEngine.recordTaskDone(assignment: assignment, context: context)
        PointsEngine.checkDailyBonus(for: child.name, context: context)
        try? context.save()
        SyncEngine.shared.requestSync(context: context)
        ReminderService.cancelReminders(for: assignment)
        stopTimer()
        withAnimation { showCelebration = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
            withAnimation { showCelebration = false }
        }
    }

    private func startTimer(minutes: Int) {
        timerRemaining = minutes * 60
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            Task { @MainActor in
                if let remaining = timerRemaining, remaining > 0 {
                    timerRemaining = remaining - 1
                } else {
                    stopTimer()
                }
            }
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
        timerRemaining = nil
    }
}

/// קונפטי בצבעי הזוהר (פרק 12.3) — פשוט ושמח
struct CelebrationOverlay: View {
    let text: String
    @State private var animate = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.25).ignoresSafeArea()
            VStack(spacing: 16) {
                ForEach(0..<1) { _ in
                    Text("🎉✨🎊")
                        .font(.system(size: 54))
                        .scaleEffect(animate ? 1.15 : 0.8)
                }
                Text(text)
                    .font(.yomiTitle(22))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
        }
        .onAppear {
            withAnimation(.spring(duration: 0.5).repeatForever(autoreverses: true)) {
                animate = true
            }
        }
        .transition(.opacity)
    }
}

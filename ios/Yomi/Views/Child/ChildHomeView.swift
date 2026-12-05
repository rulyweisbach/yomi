import SwiftUI
import SwiftData

/// מסך הבית של הילד: "היום שלי" (פרק 7.1)
struct ChildHomeView: View {
    let child: Child
    @Binding var activeProfile: String
    @Environment(\.modelContext) private var context
    @Query private var assignments: [Assignment]
    @Query private var pointsEntries: [PointsEntry]

    private var todayAssignments: [Assignment] {
        assignments
            .filter { $0.childName == child.name && Calendar.current.isDateInToday($0.date) }
            .sorted { ($0.scheduledAt ?? .distantFuture) < ($1.scheduledAt ?? .distantFuture) }
    }

    private var progress: Double {
        let total = todayAssignments.count
        guard total > 0 else { return 0 }
        let done = todayAssignments.filter { $0.status == .done || $0.status == .approved }.count
        return Double(done) / Double(total)
    }

    private var nextAssignment: Assignment? {
        todayAssignments.first { $0.status == .todo }
    }

    private var balance: Int {
        pointsEntries
            .filter { $0.childName == child.name && $0.statusRaw == "approved" }
            .reduce(0) { $0 + $1.amount }
    }

    private var pendingPoints: Int {
        pointsEntries
            .filter { $0.childName == child.name && $0.statusRaw == "pending" }
            .reduce(0) { $0 + $1.amount }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    // יומי ומשפט פתיחה לפי חלק היום
                    YomiCharacterView(
                        mood: progress >= 1 ? .bigCelebration :
                              DayPart.current() == .evening ? .sleepy : .happyToSee,
                        glow: 0.2 + 0.8 * progress
                    )
                    Text(Flashes.greeting(for: DayPart.current(), name: child.name))
                        .font(.yomiBold(19))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)

                    // מד התקדמות יומי — הזוהר של יומי
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("ההתקדמות שלי היום")
                                .font(.yomiBold())
                            Spacer()
                            Text("\(Int(progress * 100))%")
                                .font(.yomiBold())
                                .foregroundStyle(Color.yomiPrimary)
                        }
                        ProgressView(value: progress)
                            .tint(.yomiGlow)
                            .scaleEffect(y: 2.5)
                    }
                    .softCard()

                    // יתרת נקודות
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("ה\(child.world.pointsName) שלי")
                                .font(.yomiBody(15))
                                .foregroundStyle(.secondary)
                            Text("\(balance) \(child.world.emoji)")
                                .font(.yomiTitle(30))
                                .foregroundStyle(Color.yomiPrimary)
                            if pendingPoints > 0 {
                                Text("עוד \(pendingPoints) ממתינים לאישור")
                                    .font(.yomiBody(13))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        Image(systemName: "sparkles")
                            .font(.system(size: 36))
                            .foregroundStyle(Color.yomiGlow)
                    }
                    .softCard()

                    // המשימה הבאה
                    if let next = nextAssignment, let task = next.task {
                        NavigationLink {
                            TaskCardView(assignment: next, child: child)
                        } label: {
                            HStack(spacing: 14) {
                                Image(systemName: task.icon)
                                    .font(.system(size: 26))
                                    .foregroundStyle(.white)
                                    .frame(width: 54, height: 54)
                                    .background(Circle().fill(task.category.color))
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("המשימה הבאה")
                                        .font(.yomiBody(13))
                                        .foregroundStyle(.secondary)
                                    Text(task.title)
                                        .font(.yomiBold(18))
                                        .foregroundStyle(Color.yomiInk)
                                    if let at = next.scheduledAt {
                                        Text(at, style: .time)
                                            .font(.yomiBody(14))
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                Spacer()
                                Image(systemName: "chevron.backward")
                                    .foregroundStyle(.secondary)
                            }
                            .softCard()
                        }
                        .buttonStyle(.plain)
                    } else if progress >= 1 && !todayAssignments.isEmpty {
                        VStack(spacing: 8) {
                            Text("🎉 סיימת הכול להיום! 🎉")
                                .font(.yomiTitle(22))
                            Text(Flashes.celebration(world: child.world))
                                .font(.yomiBody())
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .softCard()
                    }
                }
                .padding()
            }
            .navigationTitle("היום שלי")
            .background(Color(.systemGroupedBackground))
        }
    }
}

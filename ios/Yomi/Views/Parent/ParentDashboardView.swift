import SwiftUI
import SwiftData

/// לוח הבקרה של ההורה: כרטיס לכל ילד — מה בוצע, מה נשאר, בקשות ממתינות, דיווחי "קשה לי" (פרק 7.2)
struct ParentDashboardView: View {
    @Binding var activeProfile: String
    @Query private var children: [Child]
    @Query private var assignments: [Assignment]
    @Query private var reports: [DifficultyReport]
    @Query private var redemptions: [Redemption]
    @Environment(\.modelContext) private var context

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    ForEach(children) { child in
                        ChildStatusCard(child: child,
                                        assignments: todayAssignments(for: child.name),
                                        reports: openReports(for: child.name))
                    }

                    // בקשות מימוש ממתינות
                    let pendingRedemptions = redemptions.filter { $0.statusRaw == "requested" }
                    if !pendingRedemptions.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("בקשות מימוש 🎁")
                                .font(.yomiBold(18))
                            ForEach(pendingRedemptions) { redemption in
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("\(redemption.childName): \(redemption.rewardTitle)")
                                            .font(.yomiBody())
                                        Text("\(redemption.price) נקודות")
                                            .font(.yomiBody(13))
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Button("אישור") {
                                        PointsEngine.redeem(redemption: redemption, context: context)
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .tint(.yomiMint)
                                    Button("דחייה") {
                                        redemption.statusRaw = "declined"
                                        try? context.save()
                                    }
                                    .buttonStyle(.bordered)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .softCard()
                    }

                    // דיווחים שדורשים הורה
                    let parentRequests = reports.filter { $0.needsParent && !$0.resolved }
                    if !parentRequests.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("הילדים מבקשים 💬")
                                .font(.yomiBold(18))
                            ForEach(parentRequests) { report in
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("\(report.childName) · \(report.taskTitle)")
                                            .font(.yomiBold(15))
                                        Text(report.freeText ?? report.reason)
                                            .font(.yomiBody(14))
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Button("טופל ✓") {
                                        report.resolved = true
                                        try? context.save()
                                    }
                                    .buttonStyle(.bordered)
                                    .tint(.yomiMint)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .softCard()
                    }
                }
                .padding()
            }
            .navigationTitle("לוח בקרה")
            .background(Color(.systemGroupedBackground))
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("החלפת משתמש") { activeProfile = "" }
                        .font(.yomiBody(14))
                }
            }
        }
    }

    private func todayAssignments(for childName: String) -> [Assignment] {
        assignments.filter { $0.childName == childName && Calendar.current.isDateInToday($0.date) }
    }

    private func openReports(for childName: String) -> [DifficultyReport] {
        reports.filter {
            $0.childName == childName && !$0.resolved &&
            Calendar.current.dateComponents([.day], from: $0.createdAt, to: .now).day ?? 0 < 7
        }
    }
}

struct ChildStatusCard: View {
    let child: Child
    let assignments: [Assignment]
    let reports: [DifficultyReport]

    private var doneCount: Int {
        assignments.filter { $0.status == .done || $0.status == .approved }.count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("\(child.name) \(child.world.emoji)")
                    .font(.yomiTitle(20))
                Spacer()
                Text("\(doneCount)/\(assignments.count) בוצעו")
                    .font(.yomiBold(15))
                    .foregroundStyle(doneCount == assignments.count && !assignments.isEmpty
                                     ? Color.yomiMint : Color.yomiPrimary)
            }
            if !assignments.isEmpty {
                ProgressView(value: Double(doneCount), total: Double(assignments.count))
                    .tint(.yomiGlow)
            }

            // מה נשאר
            let remaining = assignments.filter { $0.status == .todo || $0.status == .postponed }
            if !remaining.isEmpty {
                Text("נשאר: " + remaining.compactMap { $0.task?.title }.joined(separator: ", "))
                    .font(.yomiBody(14))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            // סיכום "קשה לי" השבוע (פרק 9.3)
            if !reports.isEmpty {
                let understandingIssues = reports.filter { $0.reason == "unclear" || $0.kind == "understanding_check" }
                if !understandingIssues.isEmpty {
                    Label("השבוע סומן \(understandingIssues.count) פעמים \"לא ברור לי\" — אולי כדאי להוסיף שלבים",
                          systemImage: "lightbulb.fill")
                        .font(.yomiBody(13))
                        .foregroundStyle(Color.yomiGrape)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .softCard()
    }
}

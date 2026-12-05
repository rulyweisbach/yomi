import SwiftUI
import SwiftData

/// אישור יומי: "אשר הכול" או סימון חריגים (פרקים 7.2, 9.8)
/// קריטריון קבלה: אישור יום שלם לשני ילדים — פחות מ-30 שניות.
struct ApprovalView: View {
    @Environment(\.modelContext) private var context
    @Query private var assignments: [Assignment]
    @Query private var settingsList: [FamilySettings]

    @State private var rejecting: Assignment?
    @State private var rejectNote = ""

    private var pendingApproval: [Assignment] {
        assignments
            .filter { $0.status == .done }
            .sorted { $0.childName < $1.childName }
    }

    var body: some View {
        NavigationStack {
            List {
                if pendingApproval.isEmpty {
                    ContentUnavailableView(
                        "אין משימות לאישור",
                        systemImage: "checkmark.seal.fill",
                        description: Text(autoApproveText)
                    )
                } else {
                    Section {
                        Button {
                            for assignment in pendingApproval {
                                PointsEngine.approve(assignment: assignment, context: context)
                            }
                            SyncEngine.shared.requestSync(context: context)
                        } label: {
                            Label("אשר הכול (\(pendingApproval.count))", systemImage: "checkmark.seal.fill")
                                .font(.yomiBold(18))
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(PillButtonStyle(color: .yomiMint))
                        .listRowBackground(Color.clear)
                    }

                    ForEach(groupedChildren, id: \.self) { childName in
                        Section(childName) {
                            ForEach(pendingApproval.filter { $0.childName == childName }) { assignment in
                                HStack {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(assignment.task?.title ?? "")
                                            .font(.yomiBody())
                                        if let doneAt = assignment.doneAt {
                                            Text("בוצע ב-") + Text(doneAt, style: .time)
                                        }
                                    }
                                    .font(.yomiBody(13))
                                    Spacer()
                                    Text("+\(assignment.task?.points ?? 0)")
                                        .font(.yomiBold())
                                        .foregroundStyle(Color.yomiGlow)
                                    Button {
                                        PointsEngine.approve(assignment: assignment, context: context)
                                        SyncEngine.shared.requestSync(context: context)
                                    } label: {
                                        Image(systemName: "checkmark.circle.fill")
                                            .font(.system(size: 26))
                                            .foregroundStyle(Color.yomiMint)
                                    }
                                    .buttonStyle(.plain)
                                    Button {
                                        rejecting = assignment
                                    } label: {
                                        Image(systemName: "xmark.circle")
                                            .font(.system(size: 24))
                                            .foregroundStyle(.secondary)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("אישור יומי")
            .alert("סימון חריג", isPresented: Binding(
                get: { rejecting != nil },
                set: { if !$0 { rejecting = nil } }
            )) {
                TextField("הערה עדינה (לא חובה)", text: $rejectNote)
                Button("סימון כחריג") {
                    if let assignment = rejecting {
                        PointsEngine.reject(assignment: assignment,
                                            note: rejectNote.isEmpty ? nil : rejectNote,
                                            context: context)
                        SyncEngine.shared.requestSync(context: context)
                    }
                    rejecting = nil
                    rejectNote = ""
                }
                Button("ביטול", role: .cancel) { rejecting = nil }
            } message: {
                Text("בלי קנסות — המשימה פשוט חוזרת לרשימה")
            }
        }
    }

    private var groupedChildren: [String] {
        Array(Set(pendingApproval.map(\.childName))).sorted()
    }

    private var autoApproveText: String {
        guard let settings = settingsList.first, settings.autoApprove else {
            return "משימות שיסומנו \"בוצע\" יחכו לאישור שלך"
        }
        return "מה שלא יסומן כחריג יאושר אוטומטית מחר ב-\(String(format: "%02d:00", settings.approvalHour))"
    }
}

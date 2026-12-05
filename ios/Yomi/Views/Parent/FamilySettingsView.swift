import SwiftUI
import SwiftData

/// הגדרות משפחה: אישור, ניקוד, שגרות (פרק 7.2 — גרסת v1)
struct FamilySettingsView: View {
    @Environment(\.modelContext) private var context
    @Query private var settingsList: [FamilySettings]
    @Query private var children: [Child]

    var body: some View {
        NavigationStack {
            Form {
                if let settings = settingsList.first {
                    @Bindable var settings = settings

                    Section("שם המשפחה") {
                        TextField("שם", text: $settings.familyName)
                    }

                    Section("אישור יומי (פרק 9.8)") {
                        Toggle("אישור אוטומטי", isOn: $settings.autoApprove)
                        if settings.autoApprove {
                            Picker("שעת אישור", selection: $settings.approvalHour) {
                                ForEach(6..<12, id: \.self) { hour in
                                    Text(String(format: "%02d:00", hour)).tag(hour)
                                }
                            }
                            Text("מה שלא יסומן כחריג יאושר אוטומטית למחרת, כדי שהילדים לא יחכו לנקודות")
                                .font(.yomiBody(13))
                                .foregroundStyle(.secondary)
                        }
                    }

                    Section("\"ברור לך מה צריך לעשות?\" (פרק 9.3)") {
                        Picker("לשאול שוב כל", selection: $settings.understandingCheckEvery) {
                            Text("3 הופעות").tag(3)
                            Text("7 הופעות").tag(7)
                            Text("14 הופעות").tag(14)
                            Text("רק בפעם הראשונה").tag(9999)
                        }
                    }

                    Section("המרה לכסף כיס") {
                        Toggle("לאפשר המרת נקודות לכסף", isOn: $settings.allowCashConversion)
                        Text("האפליקציה רק מתעדת — שאלה פתוחה באפיון (פרק 17)")
                            .font(.yomiBody(13))
                            .foregroundStyle(.secondary)
                    }
                }

                Section("הילדים") {
                    ForEach(children) { child in
                        HStack {
                            Text("\(child.name) \(child.world.emoji)")
                            Spacer()
                            Text("כיתה \(child.grade)")
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                SyncSection()

                Section("פרטיות (פרק 14)") {
                    Text("הנתונים נשמרים על המכשיר ומסתנכרנים דרך שרת משפחתי פרטי ב-AWS. איסוף מינימלי: שם פרטי, שנת לידה וכיתה בלבד.")
                        .font(.yomiBody(13))
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("הגדרות משפחה")
            .onDisappear {
                try? context.save()
                SyncEngine.shared.requestSync(context: context)
            }
        }
    }
}

/// סנכרון משפחתי: קוד ההזמנה למכשירים חדשים, סנכרון ידני, או חיבור ראשוני
private struct SyncSection: View {
    @Environment(\.modelContext) private var context
    @State private var busy = false

    var body: some View {
        let engine = SyncEngine.shared
        Section("סנכרון משפחתי") {
            if engine.isConnected {
                if let code = engine.inviteCode {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("קוד הזמנה למכשיר חדש")
                            .font(.yomiBody(13))
                            .foregroundStyle(.secondary)
                        Text(code)
                            .font(.system(.title, design: .monospaced).bold())
                            .textSelection(.enabled)
                        Text("במכשיר החדש בוחרים \"יש לי קוד הזמנה\" ומקלידים אותו")
                            .font(.yomiBody(13))
                            .foregroundStyle(.secondary)
                    }
                }
                Button {
                    Task { await engine.syncNow(context: context) }
                } label: {
                    HStack {
                        Label("סנכרן עכשיו", systemImage: "arrow.triangle.2.circlepath")
                        Spacer()
                        if engine.isSyncing {
                            ProgressView()
                        } else if let at = engine.lastSyncAt {
                            Text(at.formatted(date: .omitted, time: .shortened))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                if let error = engine.lastError {
                    Text(error).font(.yomiBody(13)).foregroundStyle(.red)
                }
            } else {
                Text("המכשיר הזה עוד לא מחובר למשפחה בשרת")
                    .font(.yomiBody(13))
                    .foregroundStyle(.secondary)
                Button {
                    busy = true
                    Task {
                        try? await engine.createFamily(named: "המשפחה שלנו")
                        await engine.syncNow(context: context)
                        busy = false
                    }
                } label: {
                    if busy { ProgressView() }
                    else { Label("חיבור המשפחה לסנכרון", systemImage: "icloud.and.arrow.up") }
                }
                .disabled(busy)
                if let error = engine.lastError {
                    Text(error).font(.yomiBody(13)).foregroundStyle(.red)
                }
            }
        }
    }
}

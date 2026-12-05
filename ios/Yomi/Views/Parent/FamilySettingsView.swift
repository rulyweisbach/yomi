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

                Section("פרטיות (פרק 14)") {
                    Text("כל הנתונים נשמרים כרגע על המכשיר בלבד. סנכרון בין מכשירים דרך שרת AWS — בשלב הבא.")
                        .font(.yomiBody(13))
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("הגדרות משפחה")
            .onDisappear { try? context.save() }
        }
    }
}

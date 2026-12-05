import SwiftUI
import SwiftData

/// הפרופיל שלי: עולם תוכן, הסגנון של יומי, עוצמת תזכורות (פרקים 7.1, 8.2)
struct ChildProfileView: View {
    @Bindable var child: Child
    @Binding var activeProfile: String
    @Environment(\.modelContext) private var context

    private let yomiColors: [(name: String, hex: String)] = [
        ("משמשי", "FF8F5E"), ("שמיים", "3E9FE8"), ("ענב", "8466EA"),
        ("מנטה", "1FA884"), ("ורוד", "FF9DB5"),
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Spacer()
                        YomiCharacterView(mood: .happyToSee, glow: 0.5, size: 100,
                                          bodyColor: Color(hex: child.yomiColorHex))
                        Spacer()
                    }
                    .listRowBackground(Color.clear)
                }

                Section("עולם התוכן שלי") {
                    Picker("עולם", selection: Binding(
                        get: { child.world },
                        set: { child.world = $0; try? context.save() }
                    )) {
                        ForEach(ThemeWorld.allCases) { world in
                            Text("\(world.emoji) \(world.title)").tag(world)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }

                Section("הצבע של יומי") {
                    HStack(spacing: 14) {
                        ForEach(yomiColors, id: \.hex) { option in
                            Button {
                                child.yomiColorHex = option.hex
                                try? context.save()
                            } label: {
                                Circle()
                                    .fill(Color(hex: option.hex))
                                    .frame(width: 40, height: 40)
                                    .overlay {
                                        if child.yomiColorHex == option.hex {
                                            Image(systemName: "checkmark")
                                                .foregroundStyle(.white)
                                                .font(.system(size: 16, weight: .bold))
                                        }
                                    }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("הסגנון של יומי") {
                    Picker("סגנון", selection: Binding(
                        get: { child.yomiStyle },
                        set: { child.yomiStyle = $0; try? context.save() }
                    )) {
                        ForEach(YomiStyle.allCases) { style in
                            Text(style.title).tag(style)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("עוצמת התזכורות") {
                    Picker("עוצמה", selection: Binding(
                        get: { child.reminderIntensity },
                        set: { child.reminderIntensity = $0; try? context.save() }
                    )) {
                        ForEach(ReminderIntensity.allCases) { intensity in
                            Text(intensity.title).tag(intensity)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }

                Section {
                    Button("החלפת משתמש") {
                        activeProfile = ""
                    }
                    .foregroundStyle(Color.yomiInk)
                }
            }
            .navigationTitle("הפרופיל שלי")
        }
    }
}

import SwiftUI
import SwiftData

/// בחירת פרופיל: בפיילוט לכל ילד iPhone משלו, אז המסך הזה מדמה "מי מחובר".
struct RootView: View {
    @AppStorage("activeProfile") private var activeProfile: String = ""
    @AppStorage("onboarded") private var onboarded = false
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Query private var children: [Child]

    var body: some View {
        Group {
            if !onboarded {
                OnboardingView()
            } else if activeProfile.isEmpty {
                ProfilePicker(activeProfile: $activeProfile)
            } else if activeProfile == "parent" {
                ParentMainView(activeProfile: $activeProfile)
            } else if let child = children.first(where: { $0.name == activeProfile }) {
                ChildMainView(child: child, activeProfile: $activeProfile)
            } else {
                ProfilePicker(activeProfile: $activeProfile)
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { SyncEngine.shared.requestSync(context: context) }
        }
    }
}

struct ProfilePicker: View {
    @Binding var activeProfile: String
    @Query private var children: [Child]

    var body: some View {
        VStack(spacing: 28) {
            Spacer()
            YomiCharacterView(mood: .happyToSee, glow: 0.5)
            Text("היי! אני יומי 👋")
                .font(.yomiTitle())
            Text("אני פה כדי שהיום שלך יהיה בשליטה שלך")
                .font(.yomiBody())
                .foregroundStyle(.secondary)

            VStack(spacing: 14) {
                ForEach(children) { child in
                    Button {
                        activeProfile = child.name
                        ReminderService.requestPermission()
                    } label: {
                        Label("\(child.name) \(child.world.emoji)", systemImage: "person.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PillButtonStyle())
                }
                Button {
                    activeProfile = "parent"
                } label: {
                    Label("אני הורה", systemImage: "person.2.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(PillButtonStyle(color: .yomiInk))
            }
            .padding(.horizontal, 40)
            Spacer()
        }
    }
}

struct ChildMainView: View {
    let child: Child
    @Binding var activeProfile: String

    var body: some View {
        TabView {
            ChildHomeView(child: child, activeProfile: $activeProfile)
                .tabItem { Label("היום שלי", systemImage: "house.fill") }
            ScheduleView(child: child)
                .tabItem { Label("לוח זמנים", systemImage: "calendar") }
            RewardsView(child: child)
                .tabItem { Label("הטבות", systemImage: "gift.fill") }
            YomiChatView(child: child)
                .tabItem { Label("יומי", systemImage: "bubble.left.and.bubble.right.fill") }
            ChildProfileView(child: child, activeProfile: $activeProfile)
                .tabItem { Label("הפרופיל שלי", systemImage: "person.crop.circle") }
        }
    }
}

struct ParentMainView: View {
    @Binding var activeProfile: String

    var body: some View {
        TabView {
            ParentDashboardView(activeProfile: $activeProfile)
                .tabItem { Label("לוח בקרה", systemImage: "rectangle.grid.2x2.fill") }
            ApprovalView()
                .tabItem { Label("אישור יומי", systemImage: "checkmark.seal.fill") }
            ManageTasksView()
                .tabItem { Label("משימות", systemImage: "list.bullet.rectangle.fill") }
            ManageRewardsView()
                .tabItem { Label("הטבות", systemImage: "gift.fill") }
            FamilySettingsView()
                .tabItem { Label("הגדרות", systemImage: "gearshape.fill") }
        }
    }
}

import SwiftUI
import SwiftData

@main
struct YomiApp: App {
    let container: ModelContainer

    init() {
        do {
            container = try ModelContainer(for:
                FamilySettings.self, Child.self, ChoreTask.self, TaskStep.self,
                Assignment.self, DifficultyReport.self, PointsEntry.self,
                RewardItem.self, Redemption.self, ChatMessage.self, Tombstone.self
            )
            // הזריעה עברה למסך ההתחלה (OnboardingView): מכשיר שמצטרף עם קוד
            // מושך את נתוני המשפחה מהשרת במקום לזרוע עותק משלו
            PointsEngine.runAutoApproval(context: container.mainContext)
        } catch {
            fatalError("Failed to create model container: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, Locale(identifier: "he_IL"))
                .tint(.yomiPrimary)
        }
        .modelContainer(container)
    }
}

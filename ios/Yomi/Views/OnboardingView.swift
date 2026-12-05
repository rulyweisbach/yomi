import SwiftUI
import SwiftData

/// המסך הראשון במכשיר חדש: מכשיר ראשון במשפחה מקים אותה (וזורע את נתוני
/// הפיילוט), שאר המכשירים מצטרפים עם קוד הזמנה ומושכים הכול מהשרת —
/// בלי זריעה, כדי שלא ייווצרו כפילויות.
struct OnboardingView: View {
    @Environment(\.modelContext) private var context
    @AppStorage("onboarded") private var onboarded = false

    @State private var showJoin = false
    @State private var code = ""
    @State private var isParentDevice = false
    @State private var busy = false
    @State private var errorText: String?

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            YomiCharacterView(mood: .happyToSee, glow: 0.6)
            Text("היי! אני יומי 👋")
                .font(.yomiTitle())
            Text("מתחברים פעם אחת — וכל המשפחה רואה את אותו היום")
                .font(.yomiBody())
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            if let errorText {
                Text(errorText)
                    .font(.yomiBody(14))
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }

            VStack(spacing: 14) {
                Button {
                    startNewFamily()
                } label: {
                    Label("משפחה חדשה (המכשיר הראשון)", systemImage: "house.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(PillButtonStyle())

                Button {
                    showJoin = true
                } label: {
                    Label("יש לי קוד הזמנה", systemImage: "qrcode")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(PillButtonStyle(color: .yomiSky))

                Button("להמשיך בלי סנכרון בינתיים") {
                    SeedData.seedIfNeeded(context: context)
                    onboarded = true
                }
                .font(.yomiBody(14))
                .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 40)
            .disabled(busy)
            .overlay { if busy { ProgressView() } }
            Spacer()
        }
        .sheet(isPresented: $showJoin) {
            JoinSheet(code: $code, isParentDevice: $isParentDevice, busy: $busy,
                      errorText: $errorText, onJoin: join)
                .presentationDetents([.medium])
        }
    }

    private func startNewFamily() {
        busy = true
        errorText = nil
        SeedData.seedIfNeeded(context: context)
        Task {
            do {
                try await SyncEngine.shared.createFamily(named: "המשפחה שלנו")
                await SyncEngine.shared.syncNow(context: context)
            } catch {
                // אפשר להתחיל לשחק גם בלי רשת — מתחברים אחר כך מהגדרות ההורה
                errorText = "לא הצלחתי להתחבר לשרת — אפשר להתחבר אחר כך מהגדרות ההורה"
            }
            busy = false
            onboarded = true
        }
    }

    private func join() {
        busy = true
        errorText = nil
        Task {
            do {
                try await SyncEngine.shared.join(code: code.uppercased().trimmingCharacters(in: .whitespaces),
                                                 role: isParentDevice ? "parent" : "child",
                                                 memberName: nil)
                await SyncEngine.shared.syncNow(context: context)
                showJoin = false
                onboarded = true
            } catch {
                errorText = error.localizedDescription
            }
            busy = false
        }
    }
}

private struct JoinSheet: View {
    @Binding var code: String
    @Binding var isParentDevice: Bool
    @Binding var busy: Bool
    @Binding var errorText: String?
    let onJoin: () -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section("קוד ההזמנה מופיע אצל ההורה בהגדרות המשפחה") {
                    TextField("למשל: ABC234", text: $code)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .font(.system(.title2, design: .monospaced))
                        .multilineTextAlignment(.center)
                }
                Section {
                    Toggle("זה מכשיר של הורה", isOn: $isParentDevice)
                }
                if let errorText {
                    Text(errorText).foregroundStyle(.red).font(.yomiBody(14))
                }
                Button {
                    onJoin()
                } label: {
                    if busy { ProgressView().frame(maxWidth: .infinity) }
                    else { Text("הצטרפות").frame(maxWidth: .infinity) }
                }
                .disabled(code.trimmingCharacters(in: .whitespaces).count != 6 || busy)
            }
            .navigationTitle("הצטרפות למשפחה")
            .navigationBarTitleDisplayMode(.inline)
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

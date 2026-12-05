import SwiftUI
import SwiftData

/// צ'אט עם יומי (פרק 11). בשלב זה: תשובות מהמאגר המוכן, תמיד עם הצעות לבחירה.
/// חיבור ל-Claude API דרך שרת AWS — בשלב הבא. מוגבל ל-20 הודעות ביום (פרק 11.2).
struct YomiChatView: View {
    let child: Child
    @Environment(\.modelContext) private var context
    @Query(sort: \ChatMessage.createdAt) private var allMessages: [ChatMessage]
    @State private var draft = ""

    private var messages: [ChatMessage] {
        allMessages.filter { $0.childName == child.name }
    }

    private var todayCount: Int {
        messages.filter { !$0.isFromYomi && Calendar.current.isDateInToday($0.createdAt) }.count
    }

    private let quickOptions = ["תפרק לי משימה 🧩", "מה הכי דחוף? ⏰", "סתם בא לי לדבר 💬"]

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(spacing: 12) {
                            if messages.isEmpty {
                                VStack(spacing: 12) {
                                    YomiCharacterView(mood: .happyToSee, glow: 0.4, size: 90)
                                    Text("היי \(child.name)! על מה נדבר?")
                                        .font(.yomiBold(18))
                                }
                                .padding(.top, 40)
                            }
                            ForEach(messages) { message in
                                ChatBubble(message: message)
                                    .id(message.persistentModelID)
                            }
                        }
                        .padding()
                    }
                    .onChange(of: messages.count) {
                        if let last = messages.last {
                            withAnimation { proxy.scrollTo(last.persistentModelID) }
                        }
                    }
                }

                // תמיד מציע אפשרויות לבחירה (עקרונות החוויה)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(quickOptions, id: \.self) { option in
                            Button(option) { send(option) }
                                .font(.yomiBody(14))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(Capsule().fill(Color.yomiPrimary.opacity(0.12)))
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical, 6)

                HStack(spacing: 10) {
                    TextField("כתבו ליומי...", text: $draft)
                        .textFieldStyle(.roundedBorder)
                        .disabled(todayCount >= 20)
                    Button {
                        send(draft)
                    } label: {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 32))
                            .foregroundStyle(draft.isEmpty ? .gray : Color.yomiPrimary)
                    }
                    .disabled(draft.isEmpty || todayCount >= 20)
                }
                .padding()

                if todayCount >= 20 {
                    Text("יומי הלך לנוח להיום 😴 נתראה מחר!")
                        .font(.yomiBody(13))
                        .foregroundStyle(.secondary)
                        .padding(.bottom, 8)
                }
            }
            .navigationTitle("יומי")
        }
    }

    private func send(_ text: String) {
        guard !text.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        context.insert(ChatMessage(childName: child.name, isFromYomi: false, text: text))
        let reply = reply(to: text)
        draft = ""
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
            context.insert(ChatMessage(childName: child.name, isFromYomi: true, text: reply))
            try? context.save()
        }
        try? context.save()
    }

    private func reply(to text: String) -> String {
        if text.contains("תפרק") {
            return "סגור! תפתח את המשימה בלוח הזמנים ותראה אותה צעד אחר צעד. ואם אין שלבים — תגיד להורה שיוסיף, או שנמציא יחד 🧩"
        }
        if text.contains("דחוף") {
            return "בוא נציץ בלוח הזמנים! המשימה הקרובה ביותר מחכה לך שם. אחריה — הכול ירגיש קל יותר ⏰"
        }
        return Flashes.cannedChatReply(to: text, name: child.name)
    }
}

struct ChatBubble: View {
    let message: ChatMessage

    var body: some View {
        HStack {
            if !message.isFromYomi { Spacer(minLength: 50) }
            Text(message.text)
                .font(.yomiBody())
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(message.isFromYomi
                              ? Color(.secondarySystemGroupedBackground)
                              : Color.yomiPrimary.opacity(0.9))
                )
                .foregroundStyle(message.isFromYomi ? Color.primary : .white)
            if message.isFromYomi { Spacer(minLength: 50) }
        }
    }
}

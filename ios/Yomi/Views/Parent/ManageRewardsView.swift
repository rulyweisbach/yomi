import SwiftUI
import SwiftData

/// ניהול הטבות: קטלוג, מחירים, מגבלות, הצעות של הילדים (פרקים 7.2, 9.9)
struct ManageRewardsView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \RewardItem.price) private var rewards: [RewardItem]
    @Query private var children: [Child]
    @State private var editingReward: RewardItem?
    @State private var showNew = false

    private var proposals: [RewardItem] {
        rewards.filter { $0.proposedByChild && !$0.approved }
    }

    var body: some View {
        NavigationStack {
            List {
                // הצעות של הילדים
                if !proposals.isEmpty {
                    Section("הצעות מהילדים 💡") {
                        ForEach(proposals) { reward in
                            HStack {
                                Text("\(reward.childName ?? ""): \(reward.title)")
                                    .font(.yomiBody())
                                Spacer()
                                Button("לקבוע מחיר") { editingReward = reward }
                                    .buttonStyle(.borderedProminent)
                                    .tint(.yomiPrimary)
                            }
                        }
                    }
                }

                ForEach(RewardTier.allCases) { tier in
                    let tierRewards = rewards.filter { $0.tier == tier && $0.approved }
                    if !tierRewards.isEmpty {
                        Section(tier.title) {
                            ForEach(tierRewards) { reward in
                                Button {
                                    editingReward = reward
                                } label: {
                                    HStack {
                                        Text(reward.emoji)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(reward.title)
                                                .font(.yomiBody())
                                                .foregroundStyle(Color.primary)
                                            if let childName = reward.childName {
                                                Text("של \(childName)")
                                                    .font(.yomiBody(12))
                                                    .foregroundStyle(.secondary)
                                            }
                                        }
                                        Spacer()
                                        Text("\(reward.price)")
                                            .font(.yomiBold())
                                            .foregroundStyle(Color.yomiGlow)
                                    }
                                }
                            }
                            .onDelete { indexSet in
                                for index in indexSet {
                                    let reward = tierRewards[index]
                                    SyncSerializer.deleteAndTombstone(reward, uuid: reward.uuid,
                                                                      entity: SyncEntity.reward, context: context)
                                }
                                SyncEngine.shared.requestSync(context: context)
                            }
                        }
                    }
                }
            }
            .navigationTitle("ניהול הטבות")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showNew = true } label: { Image(systemName: "plus.circle.fill") }
                }
            }
            .sheet(item: $editingReward) { reward in
                RewardEditorView(reward: reward, children: children)
            }
            .sheet(isPresented: $showNew) {
                RewardEditorView(reward: nil, children: children)
            }
        }
    }
}

struct RewardEditorView: View {
    let reward: RewardItem?
    let children: [Child]
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var emoji = "🎁"
    @State private var price = 100
    @State private var tier: RewardTier = .small
    @State private var childName: String?
    @State private var needsScheduling = false
    @State private var weekendOnly = false
    @State private var maxPerPeriod: Int?
    @State private var periodDays: Int?

    var body: some View {
        NavigationStack {
            Form {
                Section("ההטבה") {
                    TextField("שם ההטבה", text: $title)
                    TextField("אימוג'י", text: $emoji)
                    Picker("דרגה", selection: $tier) {
                        ForEach(RewardTier.allCases) { tier in
                            Text("\(tier.title) (\(tier.suggestedRange.lowerBound)–\(tier.suggestedRange.upperBound))").tag(tier)
                        }
                    }
                    Stepper("מחיר: \(price) נקודות", value: $price, in: 10...6000, step: 10)
                }

                Section("למי") {
                    Picker("ילד", selection: $childName) {
                        Text("כולם").tag(String?.none)
                        ForEach(children) { child in
                            Text(child.name).tag(String?.some(child.name))
                        }
                    }
                }

                Section("מגבלות (פרק 9.9)") {
                    Toggle("צריך לתאם מועד", isOn: $needsScheduling)
                    Toggle("רק בסופ\"ש", isOn: $weekendOnly)
                    Picker("תדירות מקסימלית", selection: $periodDays) {
                        Text("בלי מגבלה").tag(Int?.none)
                        Text("פעם בשבוע").tag(Int?.some(7))
                        Text("פעם בחודש").tag(Int?.some(30))
                        Text("פעם ברבעון").tag(Int?.some(90))
                    }
                }
            }
            .navigationTitle(reward == nil ? "הטבה חדשה" : "עריכת הטבה")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("שמירה") { save() }
                        .disabled(title.isEmpty)
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("ביטול") { dismiss() }
                }
            }
            .onAppear { load() }
        }
    }

    private func load() {
        guard let reward else { return }
        title = reward.title
        emoji = reward.emoji
        price = max(reward.price, 10)
        tier = reward.tier
        childName = reward.childName
        needsScheduling = reward.needsScheduling
        weekendOnly = reward.weekendOnly
        periodDays = reward.periodDays
    }

    private func save() {
        if let reward {
            reward.title = title
            reward.emoji = emoji
            reward.price = price
            reward.tier = tier
            reward.childName = childName
            reward.needsScheduling = needsScheduling
            reward.weekendOnly = weekendOnly
            reward.periodDays = periodDays
            reward.maxPerPeriod = periodDays == nil ? nil : 1
            reward.approved = true
        } else {
            context.insert(RewardItem(
                title: title, emoji: emoji, price: price, tier: tier,
                childName: childName, maxPerPeriod: periodDays == nil ? nil : 1,
                periodDays: periodDays, needsScheduling: needsScheduling,
                weekendOnly: weekendOnly))
        }
        try? context.save()
        dismiss()
    }
}

import SwiftUI
import SwiftData

/// עולם ההטבות: קטלוג בדרגות, יעד שמור, מימוש (פרק 9.9)
struct RewardsView: View {
    let child: Child
    @Environment(\.modelContext) private var context
    @Query private var rewards: [RewardItem]
    @Query private var pointsEntries: [PointsEntry]
    @Query private var redemptions: [Redemption]

    @State private var proposalText = ""
    @State private var showProposal = false

    private var myRewards: [RewardItem] {
        rewards.filter { ($0.childName == nil || $0.childName == child.name) && $0.approved }
    }

    private var balance: Int {
        pointsEntries
            .filter { $0.childName == child.name && $0.statusRaw == "approved" }
            .reduce(0) { $0 + $1.amount }
    }

    private var savedGoal: RewardItem? {
        guard let title = child.savedGoalRewardTitle else { return nil }
        return myRewards.first { $0.title == title }
    }

    var body: some View {
        NavigationStack {
            List {
                // יעד שמור עם מד התקדמות
                if let goal = savedGoal {
                    Section("היעד שלי 🎯") {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("\(goal.emoji) \(goal.title)")
                                    .font(.yomiBold(18))
                                Spacer()
                                Text("\(min(balance, goal.price))/\(goal.price)")
                                    .font(.yomiBold(15))
                                    .foregroundStyle(Color.yomiPrimary)
                            }
                            ProgressView(value: Double(min(balance, goal.price)), total: Double(goal.price))
                                .tint(.yomiGlow)
                            if balance >= goal.price {
                                Text("יש לך מספיק! אפשר לממש 🎉")
                                    .font(.yomiBody(14))
                                    .foregroundStyle(Color.yomiMint)
                            } else {
                                Text("עוד \(goal.price - balance) \(child.world.pointsName) וזה שלך!")
                                    .font(.yomiBody(14))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                // בקשות ממתינות
                let myPending = redemptions.filter { $0.childName == child.name && $0.statusRaw == "requested" }
                if !myPending.isEmpty {
                    Section("ממתין לאישור הורה ⏳") {
                        ForEach(myPending) { redemption in
                            Text("\(redemption.rewardTitle) · \(redemption.price) נק'")
                                .font(.yomiBody())
                        }
                    }
                }

                // הקטלוג לפי דרגות
                ForEach(RewardTier.allCases) { tier in
                    let tierRewards = myRewards.filter { $0.tier == tier }
                    if !tierRewards.isEmpty {
                        Section("\(tier.title) · \(tier.suggestedRange.lowerBound)–\(tier.suggestedRange.upperBound)") {
                            ForEach(tierRewards) { reward in
                                RewardRow(reward: reward, balance: balance, child: child,
                                          isGoal: child.savedGoalRewardTitle == reward.title)
                            }
                        }
                    }
                }
            }
            .navigationTitle("עולם ההטבות")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    HStack {
                        Text("\(balance) \(child.world.emoji)")
                            .font(.yomiBold())
                            .foregroundStyle(Color.yomiPrimary)
                    }
                }
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showProposal = true
                    } label: {
                        Label("להציע הטבה", systemImage: "plus.bubble")
                    }
                }
            }
            .alert("הצעת הטבה חדשה", isPresented: $showProposal) {
                TextField("מה ההטבה שהיית רוצה?", text: $proposalText)
                Button("לשלוח להורה") {
                    let proposal = RewardItem(title: proposalText, emoji: "💡", price: 0,
                                              tier: .small, childName: child.name,
                                              proposedByChild: true, approved: false)
                    context.insert(proposal)
                    try? context.save()
                    proposalText = ""
                }
                Button("ביטול", role: .cancel) {}
            } message: {
                Text("ההורה יקבע מחיר ויאשר")
            }
        }
    }
}

struct RewardRow: View {
    let reward: RewardItem
    let balance: Int
    let child: Child
    let isGoal: Bool
    @Environment(\.modelContext) private var context
    @State private var confirmRedeem = false

    private var canAfford: Bool { balance >= reward.price }

    var body: some View {
        HStack(spacing: 12) {
            Text(reward.emoji).font(.system(size: 28))
            VStack(alignment: .leading, spacing: 3) {
                Text(reward.title).font(.yomiBody())
                HStack(spacing: 8) {
                    Text("\(reward.price) \(child.world.pointsName)")
                        .font(.yomiBold(14))
                        .foregroundStyle(canAfford ? Color.yomiMint : .secondary)
                    if reward.weekendOnly {
                        Text("סופ\"ש בלבד").font(.yomiBody(12)).foregroundStyle(.secondary)
                    }
                    if let max = reward.maxPerPeriod, let days = reward.periodDays {
                        Text("עד \(max) ב-\(periodName(days))").font(.yomiBody(12)).foregroundStyle(.secondary)
                    }
                }
            }
            Spacer()
            Menu {
                Button(isGoal ? "להסיר מהיעד" : "לשמור כיעד 🎯") {
                    child.savedGoalRewardTitle = isGoal ? nil : reward.title
                    try? context.save()
                }
                if canAfford {
                    Button("אני רוצה לממש! 🎉") { confirmRedeem = true }
                }
            } label: {
                Image(systemName: "ellipsis.circle")
                    .foregroundStyle(Color.yomiPrimary)
            }
        }
        .alert("לממש את \(reward.title)?", isPresented: $confirmRedeem) {
            Button("כן! 🎉") {
                context.insert(Redemption(childName: child.name,
                                          rewardTitle: reward.title,
                                          price: reward.price))
                try? context.save()
            }
            Button("עוד לא", role: .cancel) {}
        } message: {
            Text(reward.needsScheduling
                 ? "ההורה יאשר ותתאמו יחד מועד"
                 : "ההורה יאשר והנקודות יירדו")
        }
    }

    private func periodName(_ days: Int) -> String {
        switch days {
        case 7: return "שבוע"
        case 30: return "חודש"
        case 90: return "רבעון"
        default: return "\(days) ימים"
        }
    }
}

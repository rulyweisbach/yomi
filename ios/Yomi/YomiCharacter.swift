import SwiftUI

/// מצבי הרגש של יומי (טבלה 5.3 באפיון)
enum YomiMood {
    case goodMorning, happyToSee, celebrating, bigCelebration
    case reporter, asking, thinking, encouraging, sleepy

    var accessory: String? {
        switch self {
        case .goodMorning: return "☀️"
        case .reporter: return "🎤"
        case .asking: return "❓"
        case .thinking: return "💭"
        case .sleepy: return "🌙"
        case .bigCelebration: return "🎆"
        default: return nil
        }
    }
}

/// יומי: יצור רך ועגלגל כמו ענן קטן, עם עיניים גדולות, לחיים ורודות וידיים קטנטנות.
/// זוהר שמתחזק עם ההתקדמות ביום (פרק 5.1).
struct YomiCharacterView: View {
    var mood: YomiMood = .happyToSee
    /// 0...1 — כמה מהיום הושלם; קובע את עוצמת הזוהר
    var glow: Double = 0.3
    var size: CGFloat = 140
    var bodyColor: Color = .yomiPrimary

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var breathe = false

    var body: some View {
        ZStack {
            // זוהר
            Circle()
                .fill(Color.yomiGlow.opacity(0.25 + 0.55 * glow))
                .frame(width: size * 1.45, height: size * 1.45)
                .blur(radius: size * 0.18)

            // גוף — ענן רך
            Ellipse()
                .fill(
                    LinearGradient(
                        colors: [bodyColor.opacity(0.95), bodyColor.opacity(0.75)],
                        startPoint: .top, endPoint: .bottom
                    )
                )
                .frame(width: size, height: size * 0.92)
                .scaleEffect(breathe && !reduceMotion ? 1.03 : 1.0)

            // ידיים קטנטנות
            HStack(spacing: size * 0.98) {
                Circle().fill(bodyColor).frame(width: size * 0.18)
                Circle().fill(bodyColor).frame(width: size * 0.18)
            }
            .offset(y: size * 0.12)

            // פנים
            VStack(spacing: size * 0.05) {
                HStack(spacing: size * 0.18) {
                    eye
                    eye
                }
                mouth
            }
            .offset(y: -size * 0.02)

            // לחיים ורודות
            HStack(spacing: size * 0.52) {
                Circle().fill(Color.yomiCheeks.opacity(0.7)).frame(width: size * 0.13)
                Circle().fill(Color.yomiCheeks.opacity(0.7)).frame(width: size * 0.13)
            }
            .offset(y: size * 0.1)

            if let accessory = mood.accessory {
                Text(accessory)
                    .font(.system(size: size * 0.28))
                    .offset(x: size * 0.42, y: -size * 0.42)
            }
        }
        .frame(width: size * 1.5, height: size * 1.5)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) {
                breathe = true
            }
        }
        .accessibilityLabel("יומי")
    }

    private var eye: some View {
        ZStack {
            Circle()
                .fill(Color.yomiInk)
                .frame(width: size * (mood == .sleepy || mood == .goodMorning ? 0.1 : 0.13),
                       height: size * (mood == .sleepy || mood == .goodMorning ? 0.06 : 0.13))
            if mood != .sleepy && mood != .goodMorning {
                Circle()
                    .fill(.white)
                    .frame(width: size * 0.045)
                    .offset(x: -size * 0.025, y: -size * 0.025)
            }
        }
    }

    @ViewBuilder
    private var mouth: some View {
        switch mood {
        case .celebrating, .bigCelebration, .happyToSee:
            Capsule()
                .fill(Color.yomiInk)
                .frame(width: size * 0.16, height: size * 0.09)
        case .asking, .thinking:
            Circle()
                .fill(Color.yomiInk)
                .frame(width: size * 0.07)
        default:
            Capsule()
                .fill(Color.yomiInk)
                .frame(width: size * 0.12, height: size * 0.035)
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        YomiCharacterView(mood: .happyToSee, glow: 0.2)
        YomiCharacterView(mood: .celebrating, glow: 0.9, bodyColor: .yomiSky)
    }
}

import SwiftUI

// ערכת הצבעים של יומי (פרק 6 באפיון)
extension Color {
    init(hex: String) {
        var value: UInt64 = 0
        Scanner(string: hex.replacingOccurrences(of: "#", with: "")).scanHexInt64(&value)
        self.init(
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }

    static let yomiPrimary = Color(hex: "FF8F5E")   // יומי · ראשי — מטלות בית, כפתורים
    static let yomiGlow = Color(hex: "FFD25E")      // זוהר — נקודות, התקדמות, חגיגה
    static let yomiSky = Color(hex: "3E9FE8")       // שמיים — היגיינה
    static let yomiGrape = Color(hex: "8466EA")     // ענב — בית ספר ולימודים
    static let yomiNight = Color(hex: "3D4A8A")     // לילה — שינה וערב
    static let yomiMint = Color(hex: "1FA884")      // מנטה — אני והבריאות, "בוצע"
    static let yomiCheeks = Color(hex: "FF9DB5")    // לחיים — חיבה, עידוד
    static let yomiInk = Color(hex: "1E2340")       // דיו — טקסט
    static let yomiNightBg = Color(hex: "131628")   // רקע מצב כהה
}

extension TaskCategory {
    var color: Color {
        switch self {
        case .home: return .yomiPrimary
        case .hygiene: return .yomiSky
        case .school: return .yomiGrape
        case .evening: return .yomiNight
        case .health: return .yomiMint
        }
    }
}

// טיפוגרפיה: פונט מערכת מעוגל (קרוב ברוחו ל-Varela Round; החלפה לפונט המדויק בהמשך)
extension Font {
    static func yomiTitle(_ size: CGFloat = 28) -> Font {
        .system(size: size, weight: .bold, design: .rounded)
    }
    static func yomiBody(_ size: CGFloat = 17) -> Font {
        .system(size: size, weight: .regular, design: .rounded)
    }
    static func yomiBold(_ size: CGFloat = 17) -> Font {
        .system(size: size, weight: .semibold, design: .rounded)
    }
}

// כפתור בצורת גלולה (פרק 6)
struct PillButtonStyle: ButtonStyle {
    var color: Color = .yomiPrimary
    var textColor: Color = .white

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.yomiBold())
            .padding(.horizontal, 22)
            .padding(.vertical, 12)
            .background(Capsule().fill(color))
            .foregroundStyle(textColor)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(duration: 0.2), value: configuration.isPressed)
    }
}

// כרטיס "רך" עם פינות מעוגלות גדולות
struct SoftCard: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Color(.secondarySystemGroupedBackground))
                    .shadow(color: .black.opacity(0.06), radius: 8, y: 3)
            )
    }
}

extension View {
    func softCard() -> some View { modifier(SoftCard()) }
}

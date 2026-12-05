import Foundation
import SwiftData
import CryptoKit

/// מנוע הסנכרון המשפחתי.
///
/// המודל: כל מכשיר שולח את *כל* הרשומות שלו, השרת ממזג לפי "המעדכן האחרון
/// מנצח" (updatedAt), ומחזיר את הסט הממוזג המלא. זיהוי שינויים מקומיים נעשה
/// לפי hash של התוכן מול הסנכרון הקודם — רשומה שהשתנתה מקבלת updatedAt חדש
/// רגע לפני הדחיפה, כך שאין צורך לגעת ב-updatedAt בכל מסך בנפרד.
///
/// רמת פיילוט: הטוקן נשמר ב-UserDefaults והרשאות לפי משפחה בלבד (כל בן
/// משפחה קורא/כותב הכול). שדרוג ל-Cognito + Keychain — בשלב הבא.
@MainActor
@Observable
final class SyncEngine {
    static let shared = SyncEngine()

    /// כתובת ה-API — stack ‏yomi-api בחשבון ה-AWS (il-central-1)
    static let apiURL = URL(string: "https://bjvc2xc8y2.execute-api.il-central-1.amazonaws.com")!

    var isSyncing = false
    var lastSyncAt: Date?
    var lastError: String?

    private let defaults = UserDefaults.standard

    var token: String? {
        get { defaults.string(forKey: "sync.token") }
        set { defaults.set(newValue, forKey: "sync.token") }
    }
    var familyId: String? {
        get { defaults.string(forKey: "sync.familyId") }
        set { defaults.set(newValue, forKey: "sync.familyId") }
    }
    var inviteCode: String? {
        get { defaults.string(forKey: "sync.inviteCode") }
        set { defaults.set(newValue, forKey: "sync.inviteCode") }
    }
    var isConnected: Bool { token != nil }

    private var snapshot: [String: String] {
        get { (defaults.dictionary(forKey: "sync.snapshot") as? [String: String]) ?? [:] }
        set { defaults.set(newValue, forKey: "sync.snapshot") }
    }

    // MARK: - API

    struct CreateFamilyResponse: Codable { var familyId: String; var token: String; var inviteCode: String; var familyName: String }
    struct JoinResponse: Codable { var familyId: String; var token: String; var familyName: String }
    struct FamilyInfoResponse: Codable { var familyId: String; var familyName: String; var inviteCode: String }
    private struct SyncRequest: Codable { var records: [SyncRecord] }
    private struct SyncResponse: Codable { var records: [SyncRecord] }

    enum SyncError: LocalizedError {
        case http(Int)
        case badInvite
        var errorDescription: String? {
            switch self {
            case .badInvite: return "קוד ההזמנה לא נמצא — כדאי לבדוק אותו שוב"
            case .http(let code): return "השרת החזיר שגיאה (\(code))"
            }
        }
    }

    private func request<T: Decodable>(_ path: String, method: String = "POST",
                                       body: Encodable? = nil, authed: Bool = false) async throws -> T {
        var req = URLRequest(url: Self.apiURL.appendingPathComponent(path))
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "content-type")
        if authed, let token { req.setValue("Bearer \(token)", forHTTPHeaderField: "authorization") }
        if let body { req.httpBody = try JSONEncoder().encode(body) }
        let (data, response) = try await URLSession.shared.data(for: req)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else {
            throw status == 404 ? SyncError.badInvite : SyncError.http(status)
        }
        return try JSONDecoder().decode(T.self, from: data)
    }

    /// יצירת משפחה חדשה בשרת — המכשיר הראשון של המשפחה
    func createFamily(named name: String) async throws {
        struct Body: Codable { var familyName: String }
        let res: CreateFamilyResponse = try await request("families", body: Body(familyName: name))
        familyId = res.familyId
        token = res.token
        inviteCode = res.inviteCode
        lastError = nil
    }

    /// הצטרפות עם קוד הזמנה — שאר המכשירים
    func join(code: String, role: String, memberName: String?) async throws {
        struct Body: Codable { var inviteCode: String; var role: String; var memberName: String? }
        let res: JoinResponse = try await request("join",
            body: Body(inviteCode: code, role: role, memberName: memberName))
        familyId = res.familyId
        token = res.token
        lastError = nil
        // קוד ההזמנה מוצג גם אצל מי שהצטרף (למשל כדי לצרף מכשיר נוסף)
        if let info: FamilyInfoResponse = try? await request("family", method: "GET", authed: true) {
            inviteCode = info.inviteCode
        }
    }

    // MARK: - Sync

    /// סנכרון ברקע בלי לחסום את ה-UI; בטוח לקרוא מכל מקום אחרי פעולה חשובה
    func requestSync(context: ModelContext) {
        guard isConnected, !isSyncing else { return }
        Task { await syncNow(context: context) }
    }

    /// דחיפת כל הרשומות, מיזוג בשרת, החלת התוצאה מקומית
    func syncNow(context: ModelContext) async {
        guard isConnected, !isSyncing else { return }
        isSyncing = true
        defer { isSyncing = false }

        // 1. איסוף + העלאת updatedAt לרשומות שהשתנו מאז הסנכרון הקודם
        bumpChangedRecords(context: context)
        let records = SyncSerializer.gatherRecords(context: context)

        // 2. שרת
        do {
            let res: SyncResponse = try await request("sync", body: SyncRequest(records: records), authed: true)
            // 3. החלת המיזוג מקומית
            SyncSerializer.apply(records: res.records, context: context)
            // 4. צילום מצב חדש לזיהוי השינויים הבאים
            var snap: [String: String] = [:]
            for r in SyncSerializer.gatherRecords(context: context) where !r.deleted {
                snap[r.uuid] = Self.hash(r.payload)
            }
            snapshot = snap
            lastSyncAt = .now
            lastError = nil
        } catch {
            lastError = error.localizedDescription
        }
    }

    /// רשומה שתוכנה שונה מהצילום האחרון → קיבלה עדכון מקומי שעוד לא סונכרן.
    /// מרימים לה updatedAt לעכשיו כדי שתנצח במיזוג "המעדכן האחרון מנצח".
    private func bumpChangedRecords(context: ModelContext) {
        let snap = snapshot
        guard !snap.isEmpty else { return }
        let now = Date.now
        for r in SyncSerializer.gatherRecords(context: context) where !r.deleted {
            guard let old = snap[r.uuid], old != Self.hash(r.payload) else { continue }
            bumpUpdatedAt(uuid: r.uuid, entity: r.entity, to: now, context: context)
        }
        try? context.save()
    }

    private func bumpUpdatedAt(uuid: String, entity: String, to date: Date, context: ModelContext) {
        func find<T: PersistentModel>(_ type: T.Type) -> [T] {
            (try? context.fetch(FetchDescriptor<T>())) ?? []
        }
        switch entity {
        case SyncEntity.settings: find(FamilySettings.self).first { $0.uuid == uuid }?.updatedAt = date
        case SyncEntity.child: find(Child.self).first { $0.uuid == uuid }?.updatedAt = date
        case SyncEntity.task: find(ChoreTask.self).first { $0.uuid == uuid }?.updatedAt = date
        case SyncEntity.reward: find(RewardItem.self).first { $0.uuid == uuid }?.updatedAt = date
        case SyncEntity.assignment: find(Assignment.self).first { $0.uuid == uuid }?.updatedAt = date
        case SyncEntity.points: find(PointsEntry.self).first { $0.uuid == uuid }?.updatedAt = date
        case SyncEntity.redemption: find(Redemption.self).first { $0.uuid == uuid }?.updatedAt = date
        case SyncEntity.report: find(DifficultyReport.self).first { $0.uuid == uuid }?.updatedAt = date
        default: break
        }
    }

    private static func hash(_ s: String) -> String {
        SHA256.hash(data: Data(s.utf8)).map { String(format: "%02x", $0) }.joined()
    }
}

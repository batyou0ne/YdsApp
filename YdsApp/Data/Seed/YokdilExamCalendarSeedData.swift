import Foundation

/// e-YÖKDİL oturum takvimi (yerel tohum veri).
/// Kaynak: ÖSYM 2026 takvimi ve 2027 için hazırlık sitelerinde yayımlanan tarihler.
/// NOT: 2027 tarihleri ÖSYM'nin resmî takviminden doğrulanmalı; uzak senkron geldiğinde bu liste ezilir.
public enum YokdilExamCalendarSeedData {
    public static let sessions: [YokdilExamSession] = [
        session("e-yokdil-2026-1", .socialSciences, "e-YÖKDİL 2026/1 İngilizce – Sosyal Bilimler", 2026, 5, 16),
        session("e-yokdil-2026-2", .healthSciences, "e-YÖKDİL 2026/2 İngilizce – Sağlık Bilimleri", 2026, 5, 17),
        session("e-yokdil-2026-3", .naturalSciences, "e-YÖKDİL 2026/3 İngilizce – Fen Bilimleri", 2026, 6, 6),
        session("e-yokdil-2027-1", .socialSciences, "e-YÖKDİL 2027/1 İngilizce – Sosyal Bilimler", 2027, 5, 29),
        session("e-yokdil-2027-2", .healthSciences, "e-YÖKDİL 2027/2 İngilizce – Sağlık Bilimleri", 2027, 5, 30),
        session("e-yokdil-2027-3", .naturalSciences, "e-YÖKDİL 2027/3 İngilizce – Fen Bilimleri", 2027, 6, 5)
    ]

    private static func session(
        _ id: String, _ track: AcademicTrack, _ title: String, _ year: Int, _ month: Int, _ day: Int
    ) -> YokdilExamSession {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Istanbul") ?? .current
        let date = calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 13, minute: 45)) ?? Date()
        return YokdilExamSession(id: id, track: track, titleTr: title, examDate: date, isElectronic: true)
    }
}

/// Tohum veriden okuyan varsayılan takvim deposu
public actor DefaultExamCalendarRepository: ExamCalendarRepository {
    private let sessions: [YokdilExamSession]

    public init(sessions: [YokdilExamSession] = YokdilExamCalendarSeedData.sessions) {
        self.sessions = sessions
    }

    public func getUpcomingSessions() async -> [YokdilExamSession] {
        sessions
    }
}

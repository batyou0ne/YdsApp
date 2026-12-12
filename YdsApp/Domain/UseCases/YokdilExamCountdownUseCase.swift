import Foundation

/// Kullanıcının alanına göre en yakın YÖKDİL / e-YÖKDİL oturumunu ve kalan gün sayısını bulur.
public struct YokdilExamCountdownUseCase: Sendable {
    public struct Countdown: Equatable, Sendable {
        public let session: YokdilExamSession
        public let daysRemaining: Int

        /// Hedef puana kadar günlük kazanılması gereken puan (0.00 – 100.00 ölçeğinde)
        public func requiredDailyGain(currentScore: Double, targetScore: Double) -> Double {
            let gap = max(0.0, targetScore - currentScore)
            guard daysRemaining > 0 else { return gap }
            return (gap / Double(daysRemaining) * 100).rounded() / 100
        }
    }

    private let calendar: Calendar

    public init(calendar: Calendar = Calendar(identifier: .gregorian)) {
        var cal = calendar
        cal.timeZone = TimeZone(identifier: "Europe/Istanbul") ?? .current
        self.calendar = cal
    }

    /// - Returns: Alanla eşleşen en yakın gelecek oturum; yoksa herhangi bir alandaki en yakın oturum; o da yoksa nil.
    public func execute(sessions: [YokdilExamSession], track: AcademicTrack, now: Date) -> Countdown? {
        let today = calendar.startOfDay(for: now)
        let upcoming = sessions
            .filter { calendar.startOfDay(for: $0.examDate) >= today }
            .sorted { $0.examDate < $1.examDate }
        guard let session = upcoming.first(where: { $0.track == track }) ?? upcoming.first else {
            return nil
        }
        let days = calendar.dateComponents([.day], from: today, to: calendar.startOfDay(for: session.examDate)).day ?? 0
        return Countdown(session: session, daysRemaining: max(0, days))
    }
}

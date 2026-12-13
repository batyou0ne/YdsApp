import Foundation

/// Günlük hatırlatma metnini puan açığından üretir (rakiplerdeki "streak/hatırlatma" kalıbı, puan diliyle)
public struct StudyReminderPolicy: Sendable {
    public static let defaultHour = 20

    public init() {}

    public func content(for profile: UserStudyProfile) -> StudyReminderContent {
        let gap = max(0, profile.targetScore - profile.currentEstimatedScore)
        let body: String
        if gap <= 0 {
            body = String(format: "Hedefin üstündesin (%.2f). 15 dakikalık plan puanını korur", profile.currentEstimatedScore)
        } else if profile.daysRemainingUntilExam > 0 {
            body = String(format: "Hedefe %.2f puan, sınava %d gün kaldı. Bugünkü plan 15 dakika", gap, profile.daysRemainingUntilExam)
        } else {
            body = String(format: "Hedefe %.2f puan kaldı. Bugünkü plan 15 dakika", gap)
        }
        return StudyReminderContent(titleTr: "Bugünkü YÖKDİL planın hazır", bodyTr: body)
    }
}

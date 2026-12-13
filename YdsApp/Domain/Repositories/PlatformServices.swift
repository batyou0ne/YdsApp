import Foundation

/// Kelime ve örnek cümleyi sesli okuyan platform servisi (iOS: AVSpeechSynthesizer, Android: TextToSpeech)
public protocol PronunciationSpeaking: Sendable {
    func speak(_ text: String) async
}

/// Günlük çalışma hatırlatmasını planlayan platform servisi (iOS: UNUserNotificationCenter, Android: WorkManager)
public protocol StudyReminderScheduling: Sendable {
    func isDailyReminderEnabled() async -> Bool
    /// İzin ister, verilirse her gün `hour`:00'da hatırlatma kurar. İzin yoksa false döner.
    func enableDailyReminder(hour: Int, content: StudyReminderContent) async -> Bool
    func disableDailyReminder() async
}

public struct StudyReminderContent: Equatable, Sendable {
    public let titleTr: String
    public let bodyTr: String

    public init(titleTr: String, bodyTr: String) {
        self.titleTr = titleTr
        self.bodyTr = bodyTr
    }
}

/// Testler ve önizlemeler için sessiz uygulama
public struct NoopPronunciationSpeaker: PronunciationSpeaking {
    public init() {}
    public func speak(_ text: String) async {}
}

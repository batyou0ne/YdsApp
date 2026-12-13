import AVFoundation
import Foundation
import UserNotifications

/// AVSpeechSynthesizer adaptörü. KURAL: AVFoundation bu dosyanın dışına sızmaz.
public final class SystemPronunciationSpeaker: PronunciationSpeaking, @unchecked Sendable {
    private let synthesizer = AVSpeechSynthesizer()

    public init() {}

    public func speak(_ text: String) async {
        await MainActor.run {
            if synthesizer.isSpeaking { synthesizer.stopSpeaking(at: .immediate) }
            let utterance = AVSpeechUtterance(string: text)
            utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
            utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.9
            synthesizer.speak(utterance)
        }
    }
}

/// UNUserNotificationCenter adaptörü. Tercih UserDefaults'ta tutulur; Domain yalnızca protokolü görür.
public final class LocalStudyReminderScheduler: StudyReminderScheduling, @unchecked Sendable {
    private static let identifier = "yds.app.daily_study.reminder"
    private static let enabledKey = "yds.app.daily_study.reminder.enabled"
    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func isDailyReminderEnabled() async -> Bool {
        defaults.bool(forKey: Self.enabledKey)
    }

    public func enableDailyReminder(hour: Int, content: StudyReminderContent) async -> Bool {
        let center = UNUserNotificationCenter.current()
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        guard granted else {
            defaults.set(false, forKey: Self.enabledKey)
            return false
        }
        let notification = UNMutableNotificationContent()
        notification.title = content.titleTr
        notification.body = content.bodyTr
        notification.sound = .default
        var components = DateComponents()
        components.hour = hour
        components.minute = 0
        let request = UNNotificationRequest(
            identifier: Self.identifier,
            content: notification,
            trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        )
        center.removePendingNotificationRequests(withIdentifiers: [Self.identifier])
        try? await center.add(request)
        defaults.set(true, forKey: Self.enabledKey)
        return true
    }

    public func disableDailyReminder() async {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [Self.identifier])
        defaults.set(false, forKey: Self.enabledKey)
    }
}

/// Test için bellek içi uygulama
public final class InMemoryStudyReminderScheduler: StudyReminderScheduling, @unchecked Sendable {
    public private(set) var enabled = false
    public private(set) var lastContent: StudyReminderContent?
    private let grantsPermission: Bool

    public init(grantsPermission: Bool = true) {
        self.grantsPermission = grantsPermission
    }

    public func isDailyReminderEnabled() async -> Bool { enabled }

    public func enableDailyReminder(hour: Int, content: StudyReminderContent) async -> Bool {
        guard grantsPermission else { return false }
        enabled = true
        lastContent = content
        return true
    }

    public func disableDailyReminder() async { enabled = false }
}

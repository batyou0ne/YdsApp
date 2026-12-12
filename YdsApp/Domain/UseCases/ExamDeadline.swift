import Foundation

/// Süreli sınavlarda kalan süreyi bitiş anına (deadline) göre hesaplar.
/// Saniye saymak yerine bitiş anını tutmak, uygulama arka plana alındığında süreyi dondurmaz:
/// gerçek sınavdaki gibi saat işlemeye devam eder.
public enum ExamDeadline {
    public static func deadline(startingAt start: Date, durationSeconds: Int) -> Date {
        start.addingTimeInterval(TimeInterval(max(0, durationSeconds)))
    }

    public static func remainingSeconds(until deadline: Date, now: Date) -> Int {
        max(0, Int(deadline.timeIntervalSince(now).rounded(.up)))
    }
}

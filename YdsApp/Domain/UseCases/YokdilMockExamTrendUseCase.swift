import Foundation

/// Deneme kayıtlarından puan trendini deterministik olarak hesaplar.
public struct YokdilMockExamTrendUseCase: Sendable {
    public static let rollingWindow = 3
    public static let sparklineWindow = 8

    public init() {}

    public func execute(records: [YokdilMockExamRecord]) -> YokdilMockExamTrend? {
        let sorted = records.sorted { $0.completedAt < $1.completedAt }
        guard let latest = sorted.last else { return nil }

        let previous = sorted.count >= 2 ? sorted[sorted.count - 2] : nil
        let window = sorted.suffix(Self.rollingWindow)
        let rolling = window.map(\.projectedScore).reduce(0, +) / Double(window.count)

        var weakCounts: [String: Int] = [:]
        for record in window {
            if let id = record.weakestSectionId { weakCounts[id, default: 0] += 1 }
        }
        // En sık görülen; eşitlikte en son denemedeki zayıf bölüm kazanır.
        let recurringWeak = weakCounts.max { lhs, rhs in
            if lhs.value != rhs.value { return lhs.value < rhs.value }
            return lhs.key != latest.weakestSectionId && rhs.key == latest.weakestSectionId
        }?.key

        return YokdilMockExamTrend(
            attemptCount: sorted.count,
            latestScore: latest.projectedScore,
            bestScore: sorted.map(\.projectedScore).max() ?? latest.projectedScore,
            deltaFromPrevious: previous.map { round2(latest.projectedScore - $0.projectedScore) },
            rollingAverage: round2(rolling),
            recurringWeakSectionId: recurringWeak,
            recentScores: sorted.suffix(Self.sparklineWindow).map(\.projectedScore)
        )
    }

    private func round2(_ value: Double) -> Double {
        (value * 100).rounded() / 100
    }
}

import XCTest
@testable import YdsCore

final class YokdilMockExamTrendTests: XCTestCase {
    private let useCase = YokdilMockExamTrendUseCase()

    private func record(_ score: Double, at seconds: TimeInterval, weak: String? = nil) -> YokdilMockExamRecord {
        YokdilMockExamRecord(
            completedAt: Date(timeIntervalSince1970: seconds), format: .quarter, track: .healthSciences,
            projectedScore: score, targetScore: 55, correctCount: 0, wrongCount: 0, blankCount: 0,
            elapsedSeconds: 0, weakestSectionId: weak, sectionPoints: [:]
        )
    }

    func testEmptyHistoryHasNoTrend() {
        XCTAssertNil(useCase.execute(records: []))
    }

    func testSingleAttemptHasNoDelta() {
        let trend = useCase.execute(records: [record(47.5, at: 1)])
        XCTAssertEqual(trend?.attemptCount, 1)
        XCTAssertNil(trend?.deltaFromPrevious)
        XCTAssertNil(trend?.deltaTextTr)
        XCTAssertEqual(trend?.rollingAverage, 47.5)
    }

    func testTrendSortsChronologicallyAndComputesStats() {
        // Kayıtlar karışık sırada gelse bile kronolojik değerlendirilmeli
        let trend = useCase.execute(records: [
            record(55, at: 30, weak: "reading"),
            record(40, at: 10, weak: "gap-fill"),
            record(50, at: 20, weak: "reading"),
            record(52.5, at: 40, weak: "cloze"),
        ])!
        XCTAssertEqual(trend.attemptCount, 4)
        XCTAssertEqual(trend.latestScore, 52.5)
        XCTAssertEqual(trend.bestScore, 55)
        XCTAssertEqual(trend.deltaFromPrevious, -2.5)
        XCTAssertEqual(trend.deltaTextTr, "−2.50 puan")
        XCTAssertEqual(trend.rollingAverage, 52.5) // (50 + 55 + 52.5) / 3
        XCTAssertEqual(trend.recurringWeakSectionId, "reading")
        XCTAssertEqual(trend.recentScores, [40, 50, 55, 52.5])
    }

    func testRecurringWeakTieBreaksToLatestAttempt() {
        let trend = useCase.execute(records: [
            record(40, at: 1, weak: "reading"),
            record(45, at: 2, weak: "cloze"),
        ])!
        XCTAssertEqual(trend.recurringWeakSectionId, "cloze")
        XCTAssertEqual(trend.deltaTextTr, "+5.00 puan")
    }

    func testSparklineKeepsLastEightAttempts() {
        let records = (0..<12).map { record(Double($0) * 5, at: TimeInterval($0)) }
        let trend = useCase.execute(records: records)!
        XCTAssertEqual(trend.recentScores.count, 8)
        XCTAssertEqual(trend.recentScores.first, 20)
        XCTAssertEqual(trend.recentScores.last, 55)
    }

    func testRecordFromResultCapturesSectionPoints() {
        let section = YokdilSectionResult(
            sectionId: "reading", titleTr: "Okuma", totalQuestions: 4, correctCount: 2, wrongCount: 1,
            blankCount: 1, examMaxPoints: 18.75, projectedPoints: 9.38
        )
        let result = YokdilMockExamResult(
            format: .quarter, totalQuestions: 4, correctCount: 2, wrongCount: 1, blankCount: 1,
            elapsedSeconds: 600, projectedScore: 50, targetScore: 55, sectionResults: [section],
            expectedBlankGuessGain: 1.0, weakestSectionId: "reading", recommendationTr: ""
        )
        let rec = YokdilMockExamRecord(result: result, track: .socialSciences, completedAt: Date(timeIntervalSince1970: 5))
        XCTAssertEqual(rec.sectionPoints["reading"], 9.38)
        XCTAssertEqual(rec.track, .socialSciences)
        XCTAssertEqual(rec.projectedScore, 50)
    }
}

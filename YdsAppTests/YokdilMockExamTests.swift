import XCTest
@testable import YdsCore

final class YokdilMockExamTests: XCTestCase {
    private let pool = SprintQuestionSeedData.allQuestions
    private let build = BuildYokdilMockExamUseCase()
    private let evaluate = EvaluateYokdilMockExamUseCase()

    func testSectionCountsSumToFormatSize() {
        for format in YokdilMockExamFormat.allCases {
            let counts = format.sectionQuestionCounts
            XCTAssertEqual(counts.values.reduce(0, +), format.questionCount, format.rawValue)
            XCTAssertTrue(counts.values.allSatisfy { $0 >= 1 }, "\(format.rawValue) bölüm atlıyor")
        }
        XCTAssertEqual(YokdilMockExamFormat.full.sectionQuestionCounts["reading"], 15)
        XCTAssertEqual(YokdilMockExamFormat.quarter.durationMinutes, 45)
    }

    func testQuarterExamIsCompleteAndFollowsRealSectionOrder() {
        let paper = build.execute(pool: pool, format: .quarter, track: .healthSciences)
        XCTAssertTrue(paper.isComplete, "Eksik: \(paper.missingQuestionCount)")
        XCTAssertEqual(paper.items.count, 20)
        XCTAssertEqual(paper.items.map(\.number), Array(1...20))
        XCTAssertEqual(Set(paper.items.map(\.question.id)).count, 20, "Tekrarlayan soru")

        let sectionOrder = YokdilExamBlueprint.sections.map(\.id)
        let indices = paper.items.map { sectionOrder.firstIndex(of: $0.sectionId)! }
        XCTAssertEqual(indices, indices.sorted(), "Bölüm sırası bozuk")
        XCTAssertFalse(paper.items.contains { $0.question.category == .dialogueAndRestatement })
    }

    func testTrackPreferenceAndTranslationDirection() {
        let paper = build.execute(pool: pool, format: .quarter, track: .socialSciences)
        let reading = paper.items.filter { $0.sectionId == "reading" }
        // Alan metni önce gelir; alanın metni bitince diğer alanlardan tamamlanır
        XCTAssertEqual(reading.first?.question.track, .socialSciences)
        let socialReadingCount = pool.filter { $0.category == .readingComprehension && $0.track == .socialSciences }.count
        XCTAssertTrue(reading.prefix(socialReadingCount).allSatisfy { $0.question.track == .socialSciences })

        let trEn = paper.items.filter { $0.sectionId == "translation-tr-en" }
        XCTAssertFalse(trEn.isEmpty)
        XCTAssertTrue(trEn.allSatisfy { $0.question.translationDirection == .turkishToEnglish })
        let enTr = paper.items.filter { $0.sectionId == "translation-en-tr" }
        XCTAssertTrue(enTr.allSatisfy { $0.question.translationDirection == .englishToTurkish })
    }

    func testReadingQuestionsOfSamePassageStayTogether() {
        let paper = build.execute(pool: pool, format: .half, track: .naturalSciences)
        let keys = paper.items.filter { $0.sectionId == "reading" }.compactMap { $0.question.readingPassageKey }
        var seen: [String] = []
        for key in keys where seen.last != key {
            XCTAssertFalse(seen.contains(key), "Metin grubu bölünmüş: \(key)")
            seen.append(key)
        }
    }

    func testFullExamReportsMissingWhenPoolIsSmall() {
        let paper = build.execute(pool: pool, format: .full, track: .healthSciences)
        XCTAssertEqual(paper.items.count + paper.missingQuestionCount, 80)
        XCTAssertEqual(paper.durationSeconds, paper.items.count * 135)
    }

    func testAllCorrectGives100AndBlankGuessGainIsZero() {
        let paper = build.execute(pool: pool, format: .quarter, track: .healthSciences)
        let answers = Dictionary(uniqueKeysWithValues: paper.items.map { ($0.question.id, $0.question.correctOptionId) })
        let result = evaluate.execute(paper: paper, answers: answers, elapsedSeconds: 1200, targetScore: 55)
        XCTAssertEqual(result.projectedScore, 100.0, accuracy: 0.001)
        XCTAssertEqual(result.correctCount, 20)
        XCTAssertEqual(result.expectedBlankGuessGain, 0)
        XCTAssertTrue(result.isTargetReached)
        XCTAssertEqual(result.projectedCorrectOutOf80, 80)
    }

    func testBlanksAreReportedAsLostExpectedPoints() {
        let paper = build.execute(pool: pool, format: .quarter, track: .healthSciences)
        // İlk 10 doğru, kalan 10 boş
        var answers: [String: String] = [:]
        for item in paper.items.prefix(10) {
            answers[item.question.id] = item.question.correctOptionId
        }
        let result = evaluate.execute(paper: paper, answers: answers, elapsedSeconds: 2000, targetScore: 65)
        XCTAssertEqual(result.blankCount, 10)
        XCTAssertEqual(result.wrongCount, 0)
        // 10 boş × (100/20) puan × 1/5 = 10.00 puan
        XCTAssertEqual(result.expectedBlankGuessGain, 10.0, accuracy: 0.001)
        XCTAssertFalse(result.isTargetReached)
        XCTAssertTrue(result.recommendationTr.contains("boş"))
        XCTAssertTrue(result.recommendationTr.contains("52/80"))
        XCTAssertNotNil(result.weakestSectionId)
        XCTAssertGreaterThan(result.projectedScore, 0)
        XCTAssertLessThan(result.projectedScore, 100)
    }

    func testWrongAnswersDoNotCancelCorrectOnes() {
        let paper = build.execute(pool: pool, format: .quarter, track: .naturalSciences)
        var allCorrect: [String: String] = [:]
        var correctPlusWrong: [String: String] = [:]
        for (index, item) in paper.items.enumerated() {
            if index < 10 {
                allCorrect[item.question.id] = item.question.correctOptionId
                correctPlusWrong[item.question.id] = item.question.correctOptionId
            } else {
                let wrong = item.question.options.first { $0.id != item.question.correctOptionId }!.id
                correctPlusWrong[item.question.id] = wrong
            }
        }
        let blankResult = evaluate.execute(paper: paper, answers: allCorrect, elapsedSeconds: 0, targetScore: 55)
        let wrongResult = evaluate.execute(paper: paper, answers: correctPlusWrong, elapsedSeconds: 0, targetScore: 55)
        XCTAssertEqual(blankResult.projectedScore, wrongResult.projectedScore, accuracy: 0.001)
    }

    func testEntitlementGatesLongerExamsForFreeUsers() {
        let entitlement = CheckEntitlementUseCase()
        XCTAssertTrue(entitlement.canStartMockExam(format: .quarter, tier: .free))
        XCTAssertFalse(entitlement.canStartMockExam(format: .half, tier: .free))
        XCTAssertFalse(entitlement.canStartMockExam(format: .full, tier: .free))
        XCTAssertTrue(entitlement.canStartMockExam(format: .full, tier: .proAnnual))
    }
}

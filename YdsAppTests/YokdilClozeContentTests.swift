import XCTest
@testable import YdsCore

final class YokdilClozeContentTests: XCTestCase {
    func testEveryNewQuestionIsPedagogicallyComplete() {
        for q in YokdilClozeSeedData.allQuestions {
            XCTAssertEqual(q.options.count, 5, q.id)
            XCTAssertTrue(q.options.contains { $0.id == q.correctOptionId }, q.id)
            for option in q.options {
                let f = option.distractorCoachFeedback
                XCTAssertFalse(f.praiseTextTr.isEmpty, q.id)
                XCTAssertFalse(f.trapReasonTr.isEmpty, q.id)
                XCTAssertFalse(f.winningRuleTr.isEmpty, q.id)
                XCTAssertFalse(f.grammarRuleTag.isEmpty, q.id)
            }
            for clue in q.highlightedClues {
                XCTAssertTrue(q.stemText.contains(clue.matchedSubstring), "\(q.id): '\(clue.matchedSubstring)'")
            }
        }
    }

    func testIdsAreUniqueAcrossWholePool() {
        let ids = SprintQuestionSeedData.allQuestions.map(\.id)
        XCTAssertEqual(ids.count, Set(ids).count)
    }

    func testEachFieldHasAFiveBlankClozePassage() {
        for track in AcademicTrack.yokdilTracks {
            let cloze = YokdilClozeSeedData.allQuestions.filter { $0.track == track && $0.category == .clozeTest }
            XCTAssertEqual(cloze.count, 5, track.rawValue)
            XCTAssertEqual(Set(cloze.compactMap(\.readingPassageKey)).count, 1, track.rawValue)
            for (index, q) in cloze.enumerated() {
                XCTAssertTrue(q.stemText.hasSuffix("blank (\(index + 1))."), q.id)
            }
        }
    }

    func testClozeQuestionsPlayInClozeSprintMode() {
        let cloze = YokdilClozeSeedData.allQuestions
        XCTAssertTrue(cloze.allSatisfy { $0.sprintMode == .clozeAndDialogueSprint })
    }

    func testFullMockExamKeepsClozePassageTogetherInBlankOrder() {
        let paper = BuildYokdilMockExamUseCase().execute(
            pool: SprintQuestionSeedData.allQuestions, format: .full, track: .socialSciences
        )
        let clozeItems = paper.items.filter { $0.sectionId == "cloze" }
        XCTAssertEqual(clozeItems.count, 10)
        // İlk 5 boşluk Sosyal metninden, sırayla
        let firstFive = clozeItems.prefix(5).map(\.question.id)
        XCTAssertEqual(firstFive, (1...5).map { "yk-cz-sos-\($0)" })
    }

    func testStandaloneClozeHasNoPassageKey() {
        let legacy = SprintQuestionSeedData.allQuestions.filter {
            $0.category == .clozeTest && !$0.id.hasPrefix("yk-cz-")
        }
        XCTAssertFalse(legacy.isEmpty)
        XCTAssertTrue(legacy.allSatisfy { $0.readingPassageKey == nil })
    }
}

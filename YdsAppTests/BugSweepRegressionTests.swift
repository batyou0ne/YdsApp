import XCTest
@testable import YdsCore

final class BugSweepRegressionTests: XCTestCase {
    func testDeadlineRemainingRoundsUpAndNeverNegative() {
        let start = Date(timeIntervalSince1970: 0)
        let deadline = ExamDeadline.deadline(startingAt: start, durationSeconds: 60)
        XCTAssertEqual(ExamDeadline.remainingSeconds(until: deadline, now: start), 60)
        XCTAssertEqual(ExamDeadline.remainingSeconds(until: deadline, now: start.addingTimeInterval(0.4)), 60)
        XCTAssertEqual(ExamDeadline.remainingSeconds(until: deadline, now: start.addingTimeInterval(59.5)), 1)
        XCTAssertEqual(ExamDeadline.remainingSeconds(until: deadline, now: start.addingTimeInterval(500)), 0)
    }

    func testVocabMergeKeepsProgressAndAddsNewSeedCards() {
        let seed = Vocab3DSeedData.allCards
        XCTAssertGreaterThan(seed.count, 2)
        let learned = seed[0]
        let progressed = Vocab3DCard(
            id: learned.id, headword: "OLD CONTENT", partOfSpeech: learned.partOfSpeech, track: learned.track,
            academicMeaningTr: learned.academicMeaningTr, mandatoryPreposition: learned.mandatoryPreposition,
            ydsTwins: learned.ydsTwins, meaningDistractorsTr: learned.meaningDistractorsTr,
            prepositionDistractors: learned.prepositionDistractors, twinDistractors: learned.twinDistractors,
            examExampleSentenceEn: learned.examExampleSentenceEn, examExampleSentenceTr: learned.examExampleSentenceTr,
            examTipTr: learned.examTipTr,
            masteryProgress: VocabMasteryProgress(isMeaningMastered: true, isPrepositionMastered: true, isSynonymMastered: true)
        )
        // Eski sürümde yalnızca ilk kart kayıtlıydı; artık seed'de olmayan bir kart da var
        let merged = DefaultVocabularyRepository.merge(seed: seed, stored: [progressed])
        XCTAssertEqual(merged.count, seed.count)
        XCTAssertEqual(merged[0].headword, learned.headword, "İçerik güncel seed'den gelmeli")
        XCTAssertTrue(merged[0].isFullyLearned, "İlerleme korunmalı")
        XCTAssertFalse(merged[1].isFullyLearned)
    }

    func testSkippedMistakeItemIsFlagged() {
        let item = MistakeVaultItem(
            id: "x", questionId: "q", stemPreview: "", selectedWrongOptionId: "", selectedWrongOptionText: "Boş bırakıldı",
            correctOptionId: "A", correctOptionText: "in", category: .clozeTest, track: .healthSciences,
            grammarRuleTag: "T", grammarRuleTitleTr: "", praiseTextTr: "", trapReasonTr: "", winningRuleTr: "",
            failedCount: 1, masteredInReviewCount: 0, isResolved: false, lastMistakeDate: Date()
        )
        XCTAssertTrue(item.isSkipped)
    }

    func testMistakeVaultDefaultStateHasNoFakeItems() {
        XCTAssertTrue(MistakeVaultViewState().allMistakes.isEmpty)
    }
}

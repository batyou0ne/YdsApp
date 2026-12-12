import XCTest
@testable import YdsCore

final class YokdilFormatTests: XCTestCase {

    // MARK: Blueprint & kategori ağırlıkları

    func testYokdilCategoryWeightsSumTo80QuestionsAnd100Points() {
        let total = QuestionCategory.allCases.reduce(0) { $0 + $1.examQuestionCount }
        XCTAssertEqual(total, 80)
        let points = QuestionCategory.allCases.reduce(0.0) { $0 + $1.maxScorePoints }
        XCTAssertEqual(points, 100.0, accuracy: 0.0001)
    }

    func testDialogueIsNotPartOfYokdil() {
        XCTAssertFalse(QuestionCategory.dialogueAndRestatement.isInYokdil)
        XCTAssertFalse(QuestionCategory.yokdilCategories.contains(.dialogueAndRestatement))
        XCTAssertEqual(Set(QuestionCategory.yokdilCategories), Set(QuestionCategory.allCases.filter(\.isInYokdil)))
    }

    func testBlueprintSectionsAreContiguousAndMatchCategoryWeights() {
        var expectedNext = 1
        var perCategory: [QuestionCategory: Int] = [:]
        for section in YokdilExamBlueprint.sections {
            XCTAssertEqual(section.firstQuestionNumber, expectedNext, "\(section.id) aralığı kopuk")
            expectedNext = section.lastQuestionNumber + 1
            for entry in section.categoryCounts {
                perCategory[entry.category, default: 0] += entry.count
            }
        }
        XCTAssertEqual(expectedNext - 1, YokdilExamBlueprint.totalQuestions)
        for category in QuestionCategory.yokdilCategories {
            XCTAssertEqual(perCategory[category], category.examQuestionCount, category.rawValue)
        }
        XCTAssertEqual(
            YokdilExamBlueprint.sections.reduce(0) { $0 + $1.recommendedMinutes } + YokdilExamBlueprint.reviewBufferMinutes,
            YokdilExamBlueprint.totalMinutes
        )
    }

    func testBlueprintSectionLookupAndScoreConversion() {
        XCTAssertEqual(YokdilExamBlueprint.section(forQuestionNumber: 1)?.id, "gap-fill")
        XCTAssertEqual(YokdilExamBlueprint.section(forQuestionNumber: 54)?.id, "paragraph-completion")
        XCTAssertEqual(YokdilExamBlueprint.section(forQuestionNumber: 80)?.id, "reading")
        XCTAssertNil(YokdilExamBlueprint.section(forQuestionNumber: 81))
        XCTAssertEqual(YokdilExamBlueprint.score(forCorrectCount: 44), 55.0, accuracy: 0.0001)
        XCTAssertEqual(YokdilExamBlueprint.requiredCorrectCount(forTargetScore: 55), 44)
        XCTAssertEqual(YokdilExamBlueprint.requiredCorrectCount(forTargetScore: 56), 45)
        XCTAssertFalse(YokdilExamBlueprint.hasNegativeMarking)
    }

    // MARK: Eski kayıt göçü

    func testLegacyRecordsAreNormalizedWithoutScoreJump() {
        let legacy: [CategoryMasteryRecord] = [
            .conjunction, .preposition, .translation, .academicVocab, .reductionAndTense,
            .sentenceCompletion, .irrelevantSentence, .clozeTest, .dialogueAndRestatement
        ].map { CategoryMasteryRecord(category: $0, currentMasteryRatio: 0.6) }

        let normalized = legacy.normalizedForYokdil()
        XCTAssertEqual(normalized.map(\.category), QuestionCategory.yokdilCategories)
        XCTAssertFalse(normalized.contains { $0.category == .dialogueAndRestatement })
        // Tüm oranlar 0.6 iken skor 60.00 olmalı (yeni kategoriler ortalamayla doldurulur)
        XCTAssertEqual(CalculateEstimatedScoreUseCase().calculateWeightedScore(from: legacy), 60.0, accuracy: 0.01)
    }

    // MARK: İçerik

    func testEveryYokdilTrackHasParagraphCompletionAndReadingContent() {
        let pool = SprintQuestionSeedData.allQuestions.filter { !$0.isDiagnosticOnboarding }
        for track in AcademicTrack.yokdilTracks {
            XCTAssertGreaterThanOrEqual(pool.filter { $0.track == track && $0.category == .paragraphCompletion }.count, 2, track.rawValue)
            XCTAssertGreaterThanOrEqual(pool.filter { $0.track == track && $0.category == .readingComprehension }.count, 3, track.rawValue)
        }
    }

    func testReadingLabModeIsPlayableAndHasQuestions() async {
        XCTAssertTrue(MicroSprintMode.playableModes.contains(.readingAndParagraphLab))
        let repo = DefaultSprintQuestionRepository()
        let questions = await repo.getQuestions(for: .healthSciences, mode: .readingAndParagraphLab, category: nil)
        XCTAssertFalse(questions.isEmpty)
    }

    // MARK: Geri sayım

    private func istanbulDate(_ y: Int, _ m: Int, _ d: Int) -> Date {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Europe/Istanbul")!
        return cal.date(from: DateComponents(year: y, month: m, day: d, hour: 9))!
    }

    func testCountdownPicksNextSessionForTrack() {
        let useCase = YokdilExamCountdownUseCase()
        let now = istanbulDate(2026, 12, 12)
        let fen = useCase.execute(sessions: YokdilExamCalendarSeedData.sessions, track: .naturalSciences, now: now)
        XCTAssertEqual(fen?.session.id, "e-yokdil-2027-3")
        XCTAssertEqual(fen?.daysRemaining, 175)

        let saglik = useCase.execute(sessions: YokdilExamCalendarSeedData.sessions, track: .healthSciences, now: now)
        XCTAssertEqual(saglik?.session.id, "e-yokdil-2027-2")
        XCTAssertEqual(saglik?.requiredDailyGain(currentScore: 50, targetScore: 65) ?? -1, 0.09, accuracy: 0.001)
    }

    func testCountdownFallsBackToAnyTrackAndReturnsNilWhenNoneLeft() {
        let useCase = YokdilExamCountdownUseCase()
        let onlySocial = YokdilExamCalendarSeedData.sessions.filter { $0.track == .socialSciences }
        let result = useCase.execute(sessions: onlySocial, track: .naturalSciences, now: istanbulDate(2026, 12, 12))
        XCTAssertEqual(result?.session.track, .socialSciences)
        XCTAssertNil(useCase.execute(sessions: onlySocial, track: .socialSciences, now: istanbulDate(2028, 1, 1)))
    }

    func testGoalPresets() {
        XCTAssertEqual(YokdilGoal.doctorate.suggestedTargetScore, 55)
        XCTAssertGreaterThan(YokdilGoal.academicStaff.suggestedTargetScore, YokdilGoal.masters.suggestedTargetScore)
    }
}

final class YokdilGoalTargetTests: XCTestCase {
    func testMeasuredScoreAboveGoalDoesNotOverrideUserTarget() {
        let useCase = RunAdaptiveOnboardingDiagnosticUseCase()
        let session = useCase.startSession(declaredBaseline: 80)
        let evaluation = useCase.finalize(
            session: session, declaredBaseline: 80, targetExam: .yokdil,
            academicTrack: .healthSciences, targetScore: 55, daysRemaining: 90
        )
        XCTAssertEqual(evaluation.result.calibratedProfile.targetScore, 55)
        XCTAssertGreaterThan(evaluation.result.calibratedProfile.currentEstimatedScore, 55)
        XCTAssertTrue(evaluation.result.diagnosticDetailNoteTr.contains("güvenlik payı"))
    }
}

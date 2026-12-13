import XCTest
@testable import YdsCore

final class WordRaceUseCaseTests: XCTestCase {
    private let useCase = WordRaceUseCase()
    private let cards = Vocab3DSeedData.healthCards

    func testQuestionIsDeterministicAndContainsAnswer() {
        let q1 = useCase.question(cards: cards, round: 3)
        let q2 = useCase.question(cards: cards, round: 3)
        XCTAssertEqual(q1, q2)
        XCTAssertNotNil(q1)
        XCTAssertTrue(q1!.options.contains(q1!.correctOption))
        XCTAssertEqual(Set(q1!.options).count, q1!.options.count)
        XCTAssertLessThanOrEqual(q1!.options.count, WordRaceUseCase.optionCount)
    }

    func testConsecutiveRoundsUseDifferentCards() {
        guard cards.count > 1 else { return }
        for round in 0..<20 {
            XCTAssertNotEqual(useCase.question(cards: cards, round: round)?.cardId,
                              useCase.question(cards: cards, round: round + 1)?.cardId)
        }
    }

    func testEmptyCardsGiveNoQuestion() {
        XCTAssertNil(useCase.question(cards: [], round: 0))
    }

    func testResultCountsAndDedupesMissed() {
        let result = useCase.result(answers: [("a", true), ("b", false), ("b", false), ("c", true)])
        XCTAssertEqual(result.correctCount, 2)
        XCTAssertEqual(result.wrongCount, 2)
        XCTAssertEqual(result.missedCardIds, ["b"])
        XCTAssertEqual(result.summaryTr, "2 doğru · 2 yanlış · %50 isabet")
    }
}

final class StudyReminderPolicyTests: XCTestCase {
    func testBodyMentionsGapAndDays() {
        let profile = UserStudyProfile(hasCompletedOnboarding: true, currentEstimatedScore: 60, targetScore: 70, daysRemainingUntilExam: 30)
        let content = StudyReminderPolicy().content(for: profile)
        XCTAssertTrue(content.bodyTr.contains("10.00 puan"))
        XCTAssertTrue(content.bodyTr.contains("30 gün"))
        XCTAssertFalse(content.titleTr.contains("!"))
    }

    func testAboveTargetMessage() {
        let profile = UserStudyProfile(hasCompletedOnboarding: true, currentEstimatedScore: 80, targetScore: 70)
        XCTAssertTrue(StudyReminderPolicy().content(for: profile).bodyTr.contains("Hedefin üstündesin"))
    }
}

@MainActor
final class CompetitorFeatureViewModelTests: XCTestCase {
    func testDashboardReminderToggleUsesScheduler() async throws {
        let scheduler = InMemoryStudyReminderScheduler()
        let vm = DashboardViewModel(container: AppDependencyContainer(
            userStudyRepository: InMemoryUserStudyRepositoryForTests(),
            pronunciationSpeaker: NoopPronunciationSpeaker(),
            studyReminderScheduler: scheduler
        ))
        vm.onEvent(.toggleDailyReminder)
        try await Task.sleep(nanoseconds: 200_000_000)
        XCTAssertTrue(vm.state.isDailyReminderEnabled)
        XCTAssertNotNil(scheduler.lastContent)
        vm.onEvent(.toggleDailyReminder)
        try await Task.sleep(nanoseconds: 200_000_000)
        XCTAssertFalse(vm.state.isDailyReminderEnabled)
    }

    func testDeniedPermissionKeepsReminderOff() async throws {
        let vm = DashboardViewModel(container: AppDependencyContainer(
            userStudyRepository: InMemoryUserStudyRepositoryForTests(),
            pronunciationSpeaker: NoopPronunciationSpeaker(),
            studyReminderScheduler: InMemoryStudyReminderScheduler(grantsPermission: false)
        ))
        vm.onEvent(.toggleDailyReminder)
        try await Task.sleep(nanoseconds: 200_000_000)
        XCTAssertFalse(vm.state.isDailyReminderEnabled)
        XCTAssertEqual(vm.state.workoutCompletionBannerTr, "Bildirim izni yok. Ayarlar'dan açabilirsin")
    }

    func testWordRaceFlow() {
        let vm = Vocab3DViewModel(container: AppDependencyContainer(
            userStudyRepository: InMemoryUserStudyRepositoryForTests(),
            pronunciationSpeaker: NoopPronunciationSpeaker(),
            studyReminderScheduler: InMemoryStudyReminderScheduler()
        ))
        vm.onEvent(.switchInteractionMode(.wordRace))
        vm.onEvent(.startWordRace)
        XCTAssertEqual(vm.state.wordRace.phase, .running)
        let q = try! XCTUnwrap(vm.state.wordRace.question)
        vm.onEvent(.selectWordRaceOption(q.correctOption))
        XCTAssertEqual(vm.state.wordRace.correctCount, 1)
        let q2 = try! XCTUnwrap(vm.state.wordRace.question)
        let wrong = q2.options.first { $0 != q2.correctOption }!
        vm.onEvent(.selectWordRaceOption(wrong))
        vm.onEvent(.stopWordRace)
        XCTAssertEqual(vm.state.wordRace.phase, .finished)
        XCTAssertEqual(vm.state.wordRace.result?.correctCount, 1)
        XCTAssertEqual(vm.state.wordRace.missedHeadwords, [q2.headword])
        XCTAssertEqual(vm.state.wordRace.bestCorrectCount, 1)
    }
}

actor InMemoryUserStudyRepositoryForTests: UserStudyRepository {
    var profile = UserStudyProfile(hasCompletedOnboarding: true)
    var masteries: [CategoryMasteryRecord] = []
    var events: [ScoreEvent] = []

    func getUserProfile() async -> UserStudyProfile { profile }
    func saveUserProfile(_ profile: UserStudyProfile) async { self.profile = profile }
    func getCategoryMasteries() async -> [CategoryMasteryRecord] { masteries }
    func saveCategoryMasteries(_ records: [CategoryMasteryRecord]) async { masteries = records }
    func appendScoreEvent(_ event: ScoreEvent) async { events.append(event) }
    func getScoreEvents(since date: Date?) async -> [ScoreEvent] { events }
}

final class OnboardingLiveScoreBannerTests: XCTestCase {
    func testUnansweredQuestionShowsNoVerdictOrDelta() {
        let state = OnboardingViewState(estimatedLiveScoreHint: 69, liveScoreDeltaHint: 11.5)
        XCTAssertNil(state.liveScoreVerdictTr)
        XCTAssertEqual(state.liveScoreHintText, "Tahmini puan 69.00")
    }

    func testAnsweredQuestionShowsVerdictAndDelta() {
        let state = OnboardingViewState(lastAnswerWasCorrect: false, estimatedLiveScoreHint: 60, liveScoreDeltaHint: -2)
        XCTAssertEqual(state.liveScoreVerdictTr, "Yanlış. Sıradaki soru seviyene göre seçilecek")
        XCTAssertEqual(state.liveScoreHintText, "Tahmini puan 60.00 (-2.00 puan)")
    }
}

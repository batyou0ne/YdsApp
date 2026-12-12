import XCTest
@testable import YdsCore

private actor InMemoryUserStudyRepository: UserStudyRepository {
    var profile: UserStudyProfile
    var masteries: [CategoryMasteryRecord] = []
    var events: [ScoreEvent] = []

    init(profile: UserStudyProfile) { self.profile = profile }

    func getUserProfile() async -> UserStudyProfile { profile }
    func saveUserProfile(_ profile: UserStudyProfile) async { self.profile = profile }
    func getCategoryMasteries() async -> [CategoryMasteryRecord] { masteries }
    func saveCategoryMasteries(_ records: [CategoryMasteryRecord]) async { masteries = records }
    func appendScoreEvent(_ event: ScoreEvent) async { events.append(event) }
    func getScoreEvents(since date: Date?) async -> [ScoreEvent] { events }
}

private actor CountingMistakeVault: MistakeVaultRepository {
    var recorded = 0
    var skipped = 0
    func recordSkippedQuestion(question: SprintQuestion, date: Date) async { skipped += 1 }
    func getMistakeItems() async -> [MistakeVaultItem] { [] }
    func recordMistake(question: SprintQuestion, selectedOption: QuestionOption, date: Date) async { recorded += 1 }
    func markMistakeReviewed(mistakeId: String, answeredCorrectly: Bool) async {}
}

/// Testlerde zamanı elle ilerletmek için saat
final class TestClock: @unchecked Sendable {
    var current = Date(timeIntervalSince1970: 1_800_000_000)
    func advance(_ seconds: TimeInterval) { current = current.addingTimeInterval(seconds) }
}

actor InMemoryMockExamHistory: YokdilMockExamHistoryRepository {
    var records: [YokdilMockExamRecord]
    init(records: [YokdilMockExamRecord] = []) { self.records = records }
    func getRecords() async -> [YokdilMockExamRecord] { records }
    func saveRecord(_ record: YokdilMockExamRecord) async { records.append(record) }
}

@MainActor
final class YokdilMockExamViewModelTests: XCTestCase {
    private func makeViewModel(
        tier: SubscriptionTier,
        track: AcademicTrack = .naturalSciences,
        history: InMemoryMockExamHistory = InMemoryMockExamHistory(),
        clock: TestClock = TestClock()
    ) -> (YokdilMockExamViewModel, CountingMistakeVault) {
        let vault = CountingMistakeVault()
        let container = AppDependencyContainer(
            userStudyRepository: InMemoryUserStudyRepository(
                profile: UserStudyProfile(academicTrack: track, targetScore: 60, subscriptionTier: tier)
            ),
            mistakeVaultRepository: vault,
            mockExamHistoryRepository: history
        )
        return (YokdilMockExamViewModel(container: container, timerEnabled: false, now: { clock.current }), vault)
    }

    func testSetupLoadsProfileAndLocksProFormatsForFreeUser() async {
        let (vm, _) = makeViewModel(tier: .free)
        await vm.loadSetup()
        XCTAssertEqual(vm.state.track, .naturalSciences)
        XCTAssertEqual(vm.state.targetScore, 60)
        XCTAssertEqual(vm.state.lockedFormats, [.half, .full])
        XCTAssertTrue(vm.state.isPaywallBlurActive)
        XCTAssertEqual(vm.state.requiredCorrectForTarget, 48)
    }

    func testFreeUserStartingFullExamOpensPaywallInsteadOfExam() async {
        let (vm, _) = makeViewModel(tier: .free)
        await vm.loadSetup()
        vm.onEvent(.selectFormat(.full))
        await vm.startExam()
        XCTAssertEqual(vm.state.phase, .setup)
        XCTAssertTrue(vm.state.isPaywallSheetPresented)
        XCTAssertNil(vm.state.paper)
    }

    func testFullFlowAnswerNavigateSubmit() async {
        let clock = TestClock()
        let (vm, vault) = makeViewModel(tier: .free, clock: clock)
        await vm.loadSetup()
        vm.onEvent(.selectFormat(.quarter))
        await vm.startExam()

        XCTAssertEqual(vm.state.phase, .inProgress)
        XCTAssertEqual(vm.state.items.count, 20)
        XCTAssertEqual(vm.state.remainingSeconds, 45 * 60)
        XCTAssertTrue(vm.state.isFirstQuestionOfSection)
        XCTAssertEqual(vm.state.currentSection?.id, "gap-fill")

        // İlk soruyu doğru cevapla, işaretle, ilerle
        let first = vm.state.currentItem!.question
        vm.onEvent(.selectOption(optionId: first.correctOptionId))
        vm.onEvent(.toggleFlag)
        XCTAssertTrue(vm.state.isCurrentFlagged)
        vm.onEvent(.next)
        XCTAssertEqual(vm.state.currentIndex, 1)
        vm.onEvent(.previous)
        XCTAssertEqual(vm.state.selectedOptionForCurrent, first.correctOptionId)
        vm.onEvent(.jumpTo(index: 19))
        XCTAssertFalse(vm.state.canGoNext)
        clock.advance(1)
        vm.onEvent(.tick)
        XCTAssertEqual(vm.state.remainingSeconds, 45 * 60 - 1)

        await vm.submit()
        XCTAssertEqual(vm.state.phase, .result)
        let result = try! XCTUnwrap(vm.state.result)
        XCTAssertEqual(result.correctCount, 1)
        XCTAssertEqual(result.blankCount, 19)
        // Boş sorular uydurma bir şıkla değil, "boş bırakıldı" olarak kaydedilir
        let recorded = await vault.recorded
        let skipped = await vault.skipped
        XCTAssertEqual(recorded, 0)
        XCTAssertEqual(skipped, 19)

        vm.onEvent(.restart)
        XCTAssertEqual(vm.state.phase, .setup)
        XCTAssertTrue(vm.state.answers.isEmpty)
    }

    func testUpgradeUnlocksAllFormats() async {
        let (vm, _) = makeViewModel(tier: .free)
        await vm.loadSetup()
        vm.onEvent(.upgradeSubscription(.proAnnual))
        // upgrade bir Task içinde çalışır; tamamlanmasını bekle
        for _ in 0..<50 where !vm.state.lockedFormats.isEmpty {
            await Task.yield()
            try? await Task.sleep(nanoseconds: 2_000_000)
        }
        XCTAssertTrue(vm.state.lockedFormats.isEmpty)
        XCTAssertFalse(vm.state.isPaywallBlurActive)
    }

    func testCloseNavigatorIsIdempotent() {
        var state = YokdilMockExamViewState()
        state = YokdilMockExamReducer.reduce(state, .toggleNavigator)
        XCTAssertTrue(state.isQuestionNavigatorPresented)
        state = YokdilMockExamReducer.reduce(state, .closeNavigator)
        state = YokdilMockExamReducer.reduce(state, .closeNavigator)
        XCTAssertFalse(state.isQuestionNavigatorPresented)
    }

    func testReducerIgnoresAnswersOutsideExam() {
        let state = YokdilMockExamViewState()
        let next = YokdilMockExamReducer.reduce(state, .selectOption(optionId: "A"))
        XCTAssertEqual(next, state)
    }

    // MARK: - Deneme Geçmişi

    func testSubmitSavesHistoryRecordAndBuildsTrend() async {
        let earlier = YokdilMockExamRecord(
            completedAt: Date(timeIntervalSince1970: 1_000), format: .quarter, track: .naturalSciences,
            projectedScore: 40, targetScore: 60, correctCount: 8, wrongCount: 12, blankCount: 0,
            elapsedSeconds: 2_000, weakestSectionId: "reading", sectionPoints: [:]
        )
        let history = InMemoryMockExamHistory(records: [earlier])
        let (vm, _) = makeViewModel(tier: .free, history: history)
        await vm.loadSetup()
        XCTAssertEqual(vm.state.lastAttemptScore, 40)

        await vm.startExam()
        for _ in 0..<vm.state.items.count {
            if let q = vm.state.currentItem?.question { vm.onEvent(.selectOption(optionId: q.correctOptionId)) }
            vm.onEvent(.next)
        }
        await vm.submit()

        let saved = await history.records
        XCTAssertEqual(saved.count, 2)
        XCTAssertEqual(saved.last?.projectedScore, 100)
        XCTAssertEqual(saved.last?.track, .naturalSciences)
        XCTAssertEqual(vm.state.trend?.attemptCount, 2)
        XCTAssertEqual(vm.state.trend?.deltaFromPrevious, 60)
        XCTAssertEqual(vm.state.lastAttemptScore, 100)
    }

    func testDoubleSubmitSavesOnlyOneRecord() async {
        let history = InMemoryMockExamHistory()
        let (vm, _) = makeViewModel(tier: .free, history: history)
        await vm.loadSetup()
        await vm.startExam()
        async let first: Void = vm.submit()
        async let second: Void = vm.submit()
        _ = await (first, second)
        let count = await history.records.count
        XCTAssertEqual(count, 1)
    }

    // MARK: - Süre (bitiş anına göre)

    func testTimeKeepsRunningWhileAppIsInBackground() async {
        let clock = TestClock()
        let (vm, _) = makeViewModel(tier: .free, clock: clock)
        await vm.loadSetup()
        await vm.startExam()
        // Uygulama 10 dakika arka planda kaldı: tek bir tick tüm süreyi düşmeli
        clock.advance(600)
        vm.onEvent(.tick)
        XCTAssertEqual(vm.state.remainingSeconds, 45 * 60 - 600)
    }

    func testExpiredDeadlineAutoSubmitsOnNextTick() async {
        let clock = TestClock()
        let history = InMemoryMockExamHistory()
        let (vm, _) = makeViewModel(tier: .free, history: history, clock: clock)
        await vm.loadSetup()
        await vm.startExam()
        clock.advance(45 * 60 + 30)
        vm.onEvent(.tick)
        XCTAssertEqual(vm.state.remainingSeconds, 0)
        for _ in 0..<20 where vm.state.phase != .result { await Task.yield() }
        try? await Task.sleep(nanoseconds: 50_000_000)
        XCTAssertEqual(vm.state.phase, .result)
        XCTAssertEqual(vm.state.result?.elapsedSeconds, 45 * 60)
    }

    func testSecondExamPrefersQuestionsNotSeenInFirst() async {
        let history = InMemoryMockExamHistory()
        let (vm, _) = makeViewModel(tier: .free, history: history)
        await vm.loadSetup()
        await vm.startExam()
        let firstIds = Set(vm.state.items.map(\.question.id))
        await vm.submit()
        vm.onEvent(.restart)

        await vm.startExam()
        let secondIds = Set(vm.state.items.map(\.question.id))
        XCTAssertEqual(secondIds.count, 20)
        let saved = await history.records
        XCTAssertEqual(Set(saved.first?.questionIds ?? []), firstIds)
        // İçerik havuzu yettiği ölçüde ikinci deneme farklı sorulardan oluşmalı
        XCTAssertLessThan(firstIds.intersection(secondIds).count, 10)
    }
}

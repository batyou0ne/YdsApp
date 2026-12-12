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
    func getMistakeItems() async -> [MistakeVaultItem] { [] }
    func recordMistake(question: SprintQuestion, selectedOption: QuestionOption, date: Date) async { recorded += 1 }
    func markMistakeReviewed(mistakeId: String, answeredCorrectly: Bool) async {}
}

@MainActor
final class YokdilMockExamViewModelTests: XCTestCase {
    private func makeViewModel(tier: SubscriptionTier, track: AcademicTrack = .naturalSciences)
        -> (YokdilMockExamViewModel, CountingMistakeVault) {
        let vault = CountingMistakeVault()
        let container = AppDependencyContainer(
            userStudyRepository: InMemoryUserStudyRepository(
                profile: UserStudyProfile(academicTrack: track, targetScore: 60, subscriptionTier: tier)
            ),
            mistakeVaultRepository: vault
        )
        return (YokdilMockExamViewModel(container: container, timerEnabled: false), vault)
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
        let (vm, vault) = makeViewModel(tier: .free)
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
        vm.onEvent(.tick)
        XCTAssertEqual(vm.state.remainingSeconds, 45 * 60 - 1)

        await vm.submit()
        XCTAssertEqual(vm.state.phase, .result)
        let result = try! XCTUnwrap(vm.state.result)
        XCTAssertEqual(result.correctCount, 1)
        XCTAssertEqual(result.blankCount, 19)
        let recorded = await vault.recorded
        XCTAssertEqual(recorded, 19)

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
}

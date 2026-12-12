import Combine
import Foundation

/// YÖKDİL Deneme ViewModel'i: UI yalnızca `state`'i gözler ve `onEvent` ile niyet gönderir.
@MainActor
public final class YokdilMockExamViewModel: ObservableObject {
    @Published public private(set) var state: YokdilMockExamViewState

    private let userStudyRepository: any UserStudyRepository
    private let sprintQuestionRepository: any SprintQuestionRepository
    private let mistakeVaultRepository: any MistakeVaultRepository
    private let historyRepository: any YokdilMockExamHistoryRepository
    private let trendUseCase: YokdilMockExamTrendUseCase
    private let now: @Sendable () -> Date
    private let buildUseCase: BuildYokdilMockExamUseCase
    private let evaluateUseCase: EvaluateYokdilMockExamUseCase
    private let entitlementUseCase: CheckEntitlementUseCase
    private let timerEnabled: Bool

    private var timerCancellable: AnyCancellable?
    /// Süre bitimi ile kullanıcı dokunuşu aynı anda gelirse sonucun iki kez kaydedilmesini önler.
    private var isSubmitting = false
    /// Sınav bitiş anı: arka planda geçen süre de düşülür.
    private var deadline: Date?

    public init(
        container: AppDependencyContainer,
        initialState: YokdilMockExamViewState = YokdilMockExamViewState(),
        timerEnabled: Bool = true,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.historyRepository = container.mockExamHistoryRepository
        self.trendUseCase = container.yokdilMockExamTrendUseCase
        self.now = now
        self.state = initialState
        self.userStudyRepository = container.userStudyRepository
        self.sprintQuestionRepository = container.sprintQuestionRepository
        self.mistakeVaultRepository = container.mistakeVaultRepository
        self.buildUseCase = container.buildYokdilMockExamUseCase
        self.evaluateUseCase = container.evaluateYokdilMockExamUseCase
        self.entitlementUseCase = container.checkEntitlementUseCase
        self.timerEnabled = timerEnabled
    }

    public func onEvent(_ event: YokdilMockExamUiEvent) {
        state = YokdilMockExamReducer.reduce(state, event)

        switch event {
        case .onAppear:
            Task { await loadSetup() }
        case .start:
            Task { await startExam() }
        case .submit:
            Task { await submit() }
        case .tick:
            syncRemainingTime()
            if state.phase == .inProgress && state.remainingSeconds == 0 {
                Task { await submit() }
            }
        case .upgradeSubscription(let tier):
            Task { await upgrade(tier) }
        case .restart, .dismiss:
            stopTimer()
            deadline = nil
        default:
            break
        }
    }

    // MARK: - Yan Etkiler

    public func loadSetup() async {
        let profile = await userStudyRepository.getUserProfile()
        apply(.setupLoaded(
            track: profile.academicTrack == .generalAcademic ? .healthSciences : profile.academicTrack,
            targetScore: profile.targetScore,
            lockedFormats: lockedFormats(for: profile.subscriptionTier),
            isBlurActive: entitlementUseCase.shouldBlurDistractorCoachDetails(tier: profile.subscriptionTier)
        ))
        let history = await historyRepository.getRecords()
        apply(.historyLoaded(lastAttemptScore: history.max { $0.completedAt < $1.completedAt }?.projectedScore))
    }

    public func startExam() async {
        let profile = await userStudyRepository.getUserProfile()
        guard entitlementUseCase.canStartMockExam(format: state.selectedFormat, tier: profile.subscriptionTier) else {
            state = YokdilMockExamReducer.reduce(state, .openPaywall(
                reasonTr: "\(state.selectedFormat.titleTr) Pro'ya özel. Gerçek sınav temposunu (\(state.selectedFormat.subtitleTr)) yaşamak için Pro'ya geç; Çeyrek Deneme her zaman ücretsiz."
            ))
            return
        }
        apply(.loading(true))
        let pool = await sprintQuestionRepository.getAllQuestions()
        // Önceki denemelerde sorulanlar geri planda kalsın: tekrar denemede yeni sorular gelir
        let solved = Set(await historyRepository.getRecords().flatMap { $0.questionIds ?? [] })
        let paper = buildUseCase.execute(
            pool: pool,
            format: state.selectedFormat,
            track: state.track,
            solvedQuestionIds: solved
        )
        apply(.paperBuilt(paper))
        deadline = ExamDeadline.deadline(startingAt: now(), durationSeconds: paper.durationSeconds)
        startTimer()
    }

    public func submit() async {
        guard !isSubmitting, state.phase == .inProgress, let paper = state.paper else { return }
        isSubmitting = true
        defer { isSubmitting = false }
        stopTimer()
        syncRemainingTime()
        deadline = nil
        let elapsed = max(0, paper.durationSeconds - state.remainingSeconds)
        let result = evaluateUseCase.execute(
            paper: paper,
            answers: state.answers,
            elapsedSeconds: elapsed,
            targetScore: state.targetScore
        )

        // Yanlış ve boş soruları Hata Kumbarasına gönder (tekrar planı için).
        // Boş sorularda kullanıcıya ait olmayan bir şık YAZILMAZ.
        for item in paper.items where state.answers[item.question.id] != item.question.correctOptionId {
            let question = item.question
            if let selected = state.answers[question.id].flatMap({ id in question.options.first { $0.id == id } }) {
                await mistakeVaultRepository.recordMistake(question: question, selectedOption: selected, date: now())
            } else {
                await mistakeVaultRepository.recordSkippedQuestion(question: question, date: now())
            }
        }

        await historyRepository.saveRecord(YokdilMockExamRecord(
            result: result,
            track: paper.track,
            completedAt: now(),
            questionIds: paper.items.map(\.question.id)
        ))
        let trend = trendUseCase.execute(records: await historyRepository.getRecords())
        apply(.evaluated(result, trend: trend))
    }

    private func upgrade(_ tier: SubscriptionTier) async {
        let profile = await userStudyRepository.getUserProfile()
        await userStudyRepository.saveUserProfile(profile.copying(subscriptionTier: tier))
        apply(.subscriptionUpgraded(lockedFormats: lockedFormats(for: tier)))
    }

    private func lockedFormats(for tier: SubscriptionTier) -> Set<YokdilMockExamFormat> {
        Set(YokdilMockExamFormat.allCases.filter { !entitlementUseCase.canStartMockExam(format: $0, tier: tier) })
    }

    private func apply(_ action: YokdilMockExamInternalAction) {
        state = YokdilMockExamReducer.reduce(state, action)
    }

    // MARK: - Zamanlayıcı

    private func syncRemainingTime() {
        guard let deadline else { return }
        apply(.timeSynced(remainingSeconds: ExamDeadline.remainingSeconds(until: deadline, now: now())))
    }

    private func startTimer() {
        stopTimer()
        guard timerEnabled else { return }
        timerCancellable = Timer.publish(every: 1.0, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in self?.onEvent(.tick) }
    }

    private func stopTimer() {
        timerCancellable?.cancel()
        timerCancellable = nil
    }
}

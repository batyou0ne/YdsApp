import Combine
import Foundation

/// YÖKDİL Deneme ViewModel'i: UI yalnızca `state`'i gözler ve `onEvent` ile niyet gönderir.
@MainActor
public final class YokdilMockExamViewModel: ObservableObject {
    @Published public private(set) var state: YokdilMockExamViewState

    private let userStudyRepository: any UserStudyRepository
    private let sprintQuestionRepository: any SprintQuestionRepository
    private let mistakeVaultRepository: any MistakeVaultRepository
    private let buildUseCase: BuildYokdilMockExamUseCase
    private let evaluateUseCase: EvaluateYokdilMockExamUseCase
    private let entitlementUseCase: CheckEntitlementUseCase
    private let timerEnabled: Bool

    private var timerCancellable: AnyCancellable?

    public init(
        container: AppDependencyContainer,
        initialState: YokdilMockExamViewState = YokdilMockExamViewState(),
        timerEnabled: Bool = true
    ) {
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
            if state.phase == .inProgress && state.remainingSeconds == 0 {
                Task { await submit() }
            }
        case .upgradeSubscription(let tier):
            Task { await upgrade(tier) }
        case .restart, .dismiss:
            stopTimer()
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
        let paper = buildUseCase.execute(pool: pool, format: state.selectedFormat, track: state.track)
        apply(.paperBuilt(paper))
        startTimer()
    }

    public func submit() async {
        guard state.phase == .inProgress, let paper = state.paper else { return }
        stopTimer()
        let elapsed = max(0, paper.durationSeconds - state.remainingSeconds)
        let result = evaluateUseCase.execute(
            paper: paper,
            answers: state.answers,
            elapsedSeconds: elapsed,
            targetScore: state.targetScore
        )

        // Yanlış ve boş soruları Hata Kumbarasına gönder (tekrar planı için)
        for item in paper.items where state.answers[item.question.id] != item.question.correctOptionId {
            let question = item.question
            let selected = state.answers[question.id].flatMap { id in question.options.first { $0.id == id } }
                ?? question.options.first { $0.id != question.correctOptionId }
            if let selected {
                await mistakeVaultRepository.recordMistake(question: question, selectedOption: selected, date: Date())
            }
        }
        apply(.evaluated(result))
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

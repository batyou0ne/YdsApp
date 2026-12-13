import Combine
import Foundation

@MainActor
public final class Vocab3DViewModel: ObservableObject {
    @Published public private(set) var state: Vocab3DViewState

    private let userStudyRepository: any UserStudyRepository
    private let vocabularyRepository: any VocabularyRepository
    private let evaluateVocab3DMasteryUseCase: EvaluateVocab3DMasteryUseCase
    private let calculateEstimatedScoreUseCase: CalculateEstimatedScoreUseCase
    private let checkEntitlementUseCase: CheckEntitlementUseCase
    private let wordRaceUseCase: WordRaceUseCase
    private let pronunciationSpeaker: any PronunciationSpeaking
    private var raceTimerTask: Task<Void, Never>?
    private var raceAnswers: [(cardId: String, isCorrect: Bool)] = []

    public init(
        container: AppDependencyContainer,
        initialState: Vocab3DViewState = Vocab3DViewState()
    ) {
        self.state = initialState
        self.userStudyRepository = container.userStudyRepository
        self.vocabularyRepository = container.vocabularyRepository
        self.evaluateVocab3DMasteryUseCase = container.evaluateVocab3DMasteryUseCase
        self.calculateEstimatedScoreUseCase = container.calculateEstimatedScoreUseCase
        self.checkEntitlementUseCase = container.checkEntitlementUseCase
        self.wordRaceUseCase = container.wordRaceUseCase
        self.pronunciationSpeaker = container.pronunciationSpeaker
    }

    deinit {
        raceTimerTask?.cancel()
    }

    public func onEvent(_ event: Vocab3DUiEvent) {
        switch event {
        case .onAppear:
            Task { await loadInitialData() }

        case .selectTrack(let track):
            Task { await handleSelectTrack(track) }

        case .pronounce(let text):
            let speaker = pronunciationSpeaker
            Task { await speaker.speak(text) }

        case .startWordRace:
            startWordRace()

        case .selectWordRaceOption(let option):
            handleWordRaceOption(option)

        case .stopWordRace:
            finishWordRace()

        case .switchInteractionMode(let mode):
            if mode != .wordRace, state.wordRace.phase == .running { finishWordRace() }
            let currentCard = state.currentCard
            let targetDimension = currentCard?.masteryProgress.nextPendingDimension ?? state.activeDimensionTab
            let quiz = currentCard.map { Self.buildQuizQuestion(for: $0, dimension: targetDimension) }
            updateState(
                interactionMode: mode,
                activeDimensionTab: targetDimension,
                currentQuizState: .some(quiz),
                lastEvaluationFeedbackTr: .some(nil),
                lastEarnedScoreDeltaText: .some(nil)
            )

        case .selectDimensionTab(let dimension):
            let quiz = state.currentCard.map { Self.buildQuizQuestion(for: $0, dimension: dimension) }
            updateState(
                activeDimensionTab: dimension,
                currentQuizState: .some(quiz),
                lastEvaluationFeedbackTr: .some(nil),
                lastEarnedScoreDeltaText: .some(nil)
            )

        case .selectQuizOption(let option):
            Task { await handleSelectQuizOption(option) }

        case .advanceToNextQuizOrCard:
            handleAdvanceToNextQuizOrCard()

        case .nextCard:
            guard state.canGoNext else { return }
            let nextIdx = state.currentIndex + 1
            let nextCard = state.cards[nextIdx]
            let nextDim = nextCard.masteryProgress.nextPendingDimension
            let quiz = Self.buildQuizQuestion(for: nextCard, dimension: nextDim)
            updateState(
                currentIndex: nextIdx,
                activeDimensionTab: nextDim,
                currentQuizState: .some(quiz),
                lastEvaluationFeedbackTr: .some(nil),
                lastEarnedScoreDeltaText: .some(nil)
            )

        case .previousCard:
            guard state.canGoPrevious else { return }
            let prevIdx = state.currentIndex - 1
            let prevCard = state.cards[prevIdx]
            let prevDim = prevCard.masteryProgress.nextPendingDimension
            let quiz = Self.buildQuizQuestion(for: prevCard, dimension: prevDim)
            updateState(
                currentIndex: prevIdx,
                activeDimensionTab: prevDim,
                currentQuizState: .some(quiz),
                lastEvaluationFeedbackTr: .some(nil),
                lastEarnedScoreDeltaText: .some(nil)
            )

        case .dismissPaywall:
            updateState(isPaywallPresented: false)

        case .upgradeSubscription(let tier):
            Task { await handleUpgradeSubscription(tier) }
        }
    }

    // MARK: - 60 sn kelime yarışı

    private func startWordRace() {
        raceTimerTask?.cancel()
        raceAnswers = []
        let best = state.wordRace.bestCorrectCount
        updateState(wordRace: WordRaceViewState(
            phase: .running,
            question: wordRaceUseCase.question(cards: state.cards, round: 0),
            bestCorrectCount: best
        ))
        raceTimerTask = Task { [weak self] in
            for _ in 0..<WordRaceUseCase.durationSeconds {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                guard !Task.isCancelled else { return }
                await MainActor.run { self?.tickWordRace() }
            }
        }
    }

    private func tickWordRace() {
        let race = state.wordRace
        guard race.phase == .running else { return }
        let remaining = race.remainingSeconds - 1
        if remaining <= 0 {
            finishWordRace()
            return
        }
        updateState(wordRace: race.copy(remainingSeconds: remaining))
    }

    private func handleWordRaceOption(_ option: String) {
        let race = state.wordRace
        guard race.phase == .running, let question = race.question else { return }
        let isCorrect = option == question.correctOption
        raceAnswers.append((question.cardId, isCorrect))
        let nextRound = race.round + 1
        updateState(wordRace: race.copy(
            round: nextRound,
            question: .some(wordRaceUseCase.question(cards: state.cards, round: nextRound)),
            lastSelectedOption: .some(option),
            lastWasCorrect: .some(isCorrect),
            correctCount: race.correctCount + (isCorrect ? 1 : 0),
            wrongCount: race.wrongCount + (isCorrect ? 0 : 1)
        ))
    }

    private func finishWordRace() {
        raceTimerTask?.cancel()
        raceTimerTask = nil
        let race = state.wordRace
        guard race.phase == .running else { return }
        let result = wordRaceUseCase.result(answers: raceAnswers)
        let missed = result.missedCardIds.compactMap { id in state.cards.first(where: { $0.id == id })?.headword }
        updateState(wordRace: race.copy(
            phase: .finished,
            remainingSeconds: 0,
            question: .some(nil),
            bestCorrectCount: max(race.bestCorrectCount, result.correctCount),
            result: .some(result),
            missedHeadwords: missed
        ))
    }

    // MARK: - Deterministic Quiz Builder

    public static func buildQuizQuestion(
        for card: Vocab3DCard,
        dimension: VocabQuizDimension
    ) -> Vocab3DQuizQuestionState {
        let promptTitleTr: String
        let promptStem: String
        let correctOption: String
        let distractors: [String]

        switch dimension {
        case .meaning:
            promptTitleTr = "1. boyut · akademik anlam"
            promptStem = "'\(card.formattedWithPreposition)' akademik kelimesinin YÖKDİL karşılığı nedir?"
            correctOption = card.academicMeaningTr
            distractors = card.meaningDistractorsTr

        case .preposition:
            promptTitleTr = "2. boyut · edat kalıbı"
            promptStem = "\(card.headword) ___ (Boşluğa gelmesi gereken zorunlu edat hangisidir?)"
            correctOption = card.mandatoryPreposition
            distractors = card.prepositionDistractors

        case .synonym:
            promptTitleTr = "3. boyut · eş anlam"
            promptStem = "'\(card.formattedWithPreposition)' paketinin yakın anlam ve paragraf sorularındaki YDS ikizi hangisidir?"
            correctOption = card.ydsTwins.first ?? card.formattedWithPreposition
            distractors = card.twinDistractors
        }

        var rawOptions = Array(distractors.prefix(3))
        let seedHash = abs((card.id + dimension.rawValue).unicodeScalars.reduce(0) { $0 + Int($1.value) })
        let insertionIndex = seedHash % (rawOptions.count + 1)
        rawOptions.insert(correctOption, at: insertionIndex)

        return Vocab3DQuizQuestionState(
            dimension: dimension,
            promptTitleTr: promptTitleTr,
            promptStem: promptStem,
            options: rawOptions,
            correctOption: correctOption,
            selectedOption: nil,
            isAnswered: false,
            isCorrect: nil
        )
    }

    // MARK: - Private Logic

    private func loadInitialData() async {
        let profile = await userStudyRepository.getUserProfile()
        let track = profile.academicTrack
        let rawCards = await vocabularyRepository.getVocabCards(for: track)
        let prioritized = evaluateVocab3DMasteryUseCase.prioritizeReviewQueue(
            cards: rawCards,
            for: track,
            now: Date()
        )
        let safeIndex = min(state.currentIndex, max(0, prioritized.count - 1))
        let currentCard = prioritized.indices.contains(safeIndex) ? prioritized[safeIndex] : prioritized.first
        let initialDim = currentCard?.masteryProgress.nextPendingDimension ?? .meaning
        let quiz = currentCard.map { Self.buildQuizQuestion(for: $0, dimension: initialDim) }

        updateState(
            profile: profile,
            selectedTrack: track,
            cards: prioritized,
            currentIndex: safeIndex,
            activeDimensionTab: initialDim,
            currentQuizState: .some(quiz)
        )
    }

    private func handleSelectTrack(_ track: AcademicTrack) async {
        if track != state.selectedTrack &&
            !checkEntitlementUseCase.canSwitchAcademicTrackFilter(tier: state.profile.subscriptionTier) {
            updateState(
                isPaywallPresented: true,
                paywallReasonTr: "Üç alanın kelime paketleri Pro'da."
            )
            return
        }

        let currentProfile = state.profile
        let updatedProfile = UserStudyProfile(
            hasCompletedOnboarding: currentProfile.hasCompletedOnboarding,
            targetExam: currentProfile.targetExam,
            academicTrack: track,
            initialEstimatedScore: currentProfile.initialEstimatedScore,
            currentEstimatedScore: currentProfile.currentEstimatedScore,
            targetScore: currentProfile.targetScore,
            daysRemainingUntilExam: currentProfile.daysRemainingUntilExam,
            streakDays: currentProfile.streakDays,
            todayEarnedScoreDelta: currentProfile.todayEarnedScoreDelta,
            subscriptionTier: currentProfile.subscriptionTier,
            dailyFreeXRayUsedCount: currentProfile.dailyFreeXRayUsedCount,
            completedPrescriptionStepsToday: currentProfile.completedPrescriptionStepsToday,
            weakestCategories: currentProfile.weakestCategories
        )
        await userStudyRepository.saveUserProfile(updatedProfile)

        let rawCards = await vocabularyRepository.getVocabCards(for: track)
        let prioritized = evaluateVocab3DMasteryUseCase.prioritizeReviewQueue(
            cards: rawCards,
            for: track,
            now: Date()
        )
        let firstCard = prioritized.first
        let initialDim = firstCard?.masteryProgress.nextPendingDimension ?? .meaning
        let quiz = firstCard.map { Self.buildQuizQuestion(for: $0, dimension: initialDim) }

        updateState(
            profile: updatedProfile,
            selectedTrack: track,
            cards: prioritized,
            currentIndex: 0,
            activeDimensionTab: initialDim,
            currentQuizState: .some(quiz),
            lastEvaluationFeedbackTr: .some(nil),
            lastEarnedScoreDeltaText: .some(nil)
        )
    }

    private func handleSelectQuizOption(_ option: String) async {
        guard let card = state.currentCard,
              let quiz = state.currentQuizState,
              !quiz.isAnswered else { return }

        let isCorrect = option == quiz.correctOption
        let now = Date()
        let evaluation = evaluateVocab3DMasteryUseCase.evaluateAnswer(
            card: card,
            dimension: quiz.dimension,
            isCorrect: isCorrect,
            now: now
        )

        await vocabularyRepository.updateVocabCardProgress(evaluation.updatedCard)

        let outcome = calculateEstimatedScoreUseCase.recordVocabOutcome(
            card: evaluation.updatedCard,
            isCorrect: isCorrect,
            currentProfile: state.profile,
            earnedDelta: evaluation.scoreDeltaEarned,
            date: now
        )

        var updatedProfile = state.profile
        if evaluation.scoreDeltaEarned > 0 {
            updatedProfile = outcome.updatedProfile
            await userStudyRepository.saveUserProfile(updatedProfile)
            await userStudyRepository.appendScoreEvent(outcome.scoreEvent)
        }

        var updatedCards = state.cards
        if let idx = updatedCards.firstIndex(where: { $0.id == evaluation.updatedCard.id }) {
            updatedCards[idx] = evaluation.updatedCard
        }

        let targetCurrentIndex: Int
        if !isCorrect {
            // Hata yapılan kelime Spaced Repetition kuyruğunun en önüne (index 0) çekilir!
            updatedCards = evaluateVocab3DMasteryUseCase.prioritizeReviewQueue(
                cards: updatedCards,
                for: state.selectedTrack,
                now: now
            )
            targetCurrentIndex = updatedCards.firstIndex(where: { $0.id == evaluation.updatedCard.id }) ?? 0
        } else {
            targetCurrentIndex = state.currentIndex
        }

        let answeredQuiz = Vocab3DQuizQuestionState(
            dimension: quiz.dimension,
            promptTitleTr: quiz.promptTitleTr,
            promptStem: quiz.promptStem,
            options: quiz.options,
            correctOption: quiz.correctOption,
            selectedOption: option,
            isAnswered: true,
            isCorrect: isCorrect
        )

        let deltaBadge: String? = evaluation.scoreDeltaEarned > 0
            ? outcome.scoreEvent.transitionDisplayTr
            : nil

        updateState(
            profile: updatedProfile,
            cards: updatedCards,
            currentIndex: targetCurrentIndex,
            currentQuizState: .some(answeredQuiz),
            lastEvaluationFeedbackTr: .some(evaluation.feedbackMessageTr),
            lastEarnedScoreDeltaText: .some(deltaBadge)
        )
    }

    private func handleAdvanceToNextQuizOrCard() {
        guard let card = state.currentCard else { return }

        if !card.isFullyLearned {
            let nextDim: VocabQuizDimension
            if !card.masteryProgress.isMeaningMastered && state.activeDimensionTab != .meaning {
                nextDim = .meaning
            } else if !card.masteryProgress.isPrepositionMastered && state.activeDimensionTab != .preposition {
                nextDim = .preposition
            } else if !card.masteryProgress.isSynonymMastered && state.activeDimensionTab != .synonym {
                nextDim = .synonym
            } else {
                nextDim = card.masteryProgress.nextPendingDimension
            }

            let nextQuiz = Self.buildQuizQuestion(for: card, dimension: nextDim)
            updateState(
                activeDimensionTab: nextDim,
                currentQuizState: .some(nextQuiz),
                lastEvaluationFeedbackTr: .some(nil),
                lastEarnedScoreDeltaText: .some(nil)
            )
            return
        }

        // Kelime 3/3 boyutta tam öğrenildiyse sıradaki kelimeye geç
        if state.canGoNext {
            let nextIdx = state.currentIndex + 1
            let nextCard = state.cards[nextIdx]
            let nextDim = nextCard.masteryProgress.nextPendingDimension
            let nextQuiz = Self.buildQuizQuestion(for: nextCard, dimension: nextDim)
            updateState(
                currentIndex: nextIdx,
                activeDimensionTab: nextDim,
                currentQuizState: .some(nextQuiz),
                lastEvaluationFeedbackTr: .some(nil),
                lastEarnedScoreDeltaText: .some(nil)
            )
        } else {
            let reprioritized = evaluateVocab3DMasteryUseCase.prioritizeReviewQueue(
                cards: state.cards,
                for: state.selectedTrack,
                now: Date()
            )
            let firstCard = reprioritized.first
            let nextDim = firstCard?.masteryProgress.nextPendingDimension ?? .meaning
            let nextQuiz = firstCard.map { Self.buildQuizQuestion(for: $0, dimension: nextDim) }
            updateState(
                cards: reprioritized,
                currentIndex: 0,
                activeDimensionTab: nextDim,
                currentQuizState: .some(nextQuiz),
                lastEvaluationFeedbackTr: .some(nil),
                lastEarnedScoreDeltaText: .some(nil)
            )
        }
    }

    private func handleUpgradeSubscription(_ tier: SubscriptionTier) async {
        let current = state.profile
        let updatedProfile = UserStudyProfile(
            hasCompletedOnboarding: current.hasCompletedOnboarding,
            targetExam: current.targetExam,
            academicTrack: current.academicTrack,
            initialEstimatedScore: current.initialEstimatedScore,
            currentEstimatedScore: current.currentEstimatedScore,
            targetScore: current.targetScore,
            daysRemainingUntilExam: current.daysRemainingUntilExam,
            streakDays: current.streakDays,
            todayEarnedScoreDelta: current.todayEarnedScoreDelta,
            subscriptionTier: tier,
            dailyFreeXRayUsedCount: current.dailyFreeXRayUsedCount,
            completedPrescriptionStepsToday: current.completedPrescriptionStepsToday,
            weakestCategories: current.weakestCategories
        )
        await userStudyRepository.saveUserProfile(updatedProfile)
        updateState(
            profile: updatedProfile,
            lastEvaluationFeedbackTr: .some("\(tier.displayNameTr) etkin. Sağlık, Fen ve Sosyal kelime paketlerinin hepsi açık."),
            isPaywallPresented: false
        )
    }

    private func updateState(
        profile: UserStudyProfile? = nil,
        selectedTrack: AcademicTrack? = nil,
        interactionMode: Vocab3DInteractionMode? = nil,
        cards: [Vocab3DCard]? = nil,
        currentIndex: Int? = nil,
        activeDimensionTab: VocabQuizDimension? = nil,
        currentQuizState: Vocab3DQuizQuestionState?? = nil,
        lastEvaluationFeedbackTr: String?? = nil,
        lastEarnedScoreDeltaText: String?? = nil,
        isPaywallPresented: Bool? = nil,
        paywallReasonTr: String? = nil,
        wordRace: WordRaceViewState? = nil
    ) {
        state = Vocab3DViewState(
            profile: profile ?? state.profile,
            selectedTrack: selectedTrack ?? state.selectedTrack,
            interactionMode: interactionMode ?? state.interactionMode,
            cards: cards ?? state.cards,
            currentIndex: currentIndex ?? state.currentIndex,
            activeDimensionTab: activeDimensionTab ?? state.activeDimensionTab,
            currentQuizState: currentQuizState ?? state.currentQuizState,
            lastEvaluationFeedbackTr: lastEvaluationFeedbackTr ?? state.lastEvaluationFeedbackTr,
            lastEarnedScoreDeltaText: lastEarnedScoreDeltaText ?? state.lastEarnedScoreDeltaText,
            isPaywallPresented: isPaywallPresented ?? state.isPaywallPresented,
            paywallReasonTr: paywallReasonTr ?? state.paywallReasonTr,
            wordRace: wordRace ?? state.wordRace
        )
    }
}

extension WordRaceViewState {
    func copy(
        phase: Phase? = nil,
        remainingSeconds: Int? = nil,
        round: Int? = nil,
        question: WordRaceQuestion?? = nil,
        lastSelectedOption: String?? = nil,
        lastWasCorrect: Bool?? = nil,
        correctCount: Int? = nil,
        wrongCount: Int? = nil,
        bestCorrectCount: Int? = nil,
        result: WordRaceResult?? = nil,
        missedHeadwords: [String]? = nil
    ) -> WordRaceViewState {
        WordRaceViewState(
            phase: phase ?? self.phase,
            remainingSeconds: remainingSeconds ?? self.remainingSeconds,
            round: round ?? self.round,
            question: question ?? self.question,
            lastSelectedOption: lastSelectedOption ?? self.lastSelectedOption,
            lastWasCorrect: lastWasCorrect ?? self.lastWasCorrect,
            correctCount: correctCount ?? self.correctCount,
            wrongCount: wrongCount ?? self.wrongCount,
            bestCorrectCount: bestCorrectCount ?? self.bestCorrectCount,
            result: result ?? self.result,
            missedHeadwords: missedHeadwords ?? self.missedHeadwords
        )
    }
}

import Foundation

/// 3 Boyutlu Kelime modülü etkileşim modları
public enum Vocab3DInteractionMode: String, CaseIterable, Equatable, Sendable {
    case explore3DCard = "EXPLORE_3D_CARD"
    case dimensionQuiz = "DIMENSION_QUIZ"
    case wordRace = "WORD_RACE"

    public var titleTr: String {
        switch self {
        case .explore3DCard:
            return "Kart"
        case .dimensionQuiz:
            return "Üç boyut testi"
        case .wordRace:
            return "60 sn yarış"
        }
    }

    public var iconSystemName: String {
        switch self {
        case .explore3DCard:
            return "cube.transparent.fill"
        case .dimensionQuiz:
            return "checkmark.shield"
        case .wordRace:
            return "stopwatch"
        }
    }
}

/// 60 saniyelik kelime yarışı durumu (Immutable)
public struct WordRaceViewState: Equatable, Sendable {
    public enum Phase: Equatable, Sendable { case ready, running, finished }

    public let phase: Phase
    public let remainingSeconds: Int
    public let round: Int
    public let question: WordRaceQuestion?
    public let lastSelectedOption: String?
    public let lastWasCorrect: Bool?
    public let correctCount: Int
    public let wrongCount: Int
    public let bestCorrectCount: Int
    public let result: WordRaceResult?
    public let missedHeadwords: [String]

    public init(
        phase: Phase = .ready,
        remainingSeconds: Int = WordRaceUseCase.durationSeconds,
        round: Int = 0,
        question: WordRaceQuestion? = nil,
        lastSelectedOption: String? = nil,
        lastWasCorrect: Bool? = nil,
        correctCount: Int = 0,
        wrongCount: Int = 0,
        bestCorrectCount: Int = 0,
        result: WordRaceResult? = nil,
        missedHeadwords: [String] = []
    ) {
        self.phase = phase
        self.remainingSeconds = remainingSeconds
        self.round = round
        self.question = question
        self.lastSelectedOption = lastSelectedOption
        self.lastWasCorrect = lastWasCorrect
        self.correctCount = correctCount
        self.wrongCount = wrongCount
        self.bestCorrectCount = bestCorrectCount
        self.result = result
        self.missedHeadwords = missedHeadwords
    }

    public var timerText: String { "\(remainingSeconds) sn" }
    public var isNewBest: Bool { phase == .finished && correctCount > 0 && correctCount >= bestCorrectCount }
}

/// 3 Boyutlu Kelime Ustalık Testi (Anlam / Zorunlu Edat / YÖKDİL İkizi) soru durumu
public struct Vocab3DQuizQuestionState: Equatable, Sendable {
    public let dimension: VocabQuizDimension
    public let promptTitleTr: String
    public let promptStem: String
    public let options: [String]
    public let correctOption: String
    public let selectedOption: String?
    public let isAnswered: Bool
    public let isCorrect: Bool?

    public init(
        dimension: VocabQuizDimension,
        promptTitleTr: String,
        promptStem: String,
        options: [String],
        correctOption: String,
        selectedOption: String? = nil,
        isAnswered: Bool = false,
        isCorrect: Bool? = nil
    ) {
        self.dimension = dimension
        self.promptTitleTr = promptTitleTr
        self.promptStem = promptStem
        self.options = options
        self.correctOption = correctOption
        self.selectedOption = selectedOption
        self.isAnswered = isAnswered
        self.isCorrect = isCorrect
    }
}

/// 3 Boyutlu Kelime, Zorunlu Edat ve YÖKDİL İkizleri Ekran Durumu (Immutable ViewState - SwiftUI <-> Jetpack Compose 1:1)
public struct Vocab3DViewState: Equatable, Sendable {
    public let profile: UserStudyProfile
    public let selectedTrack: AcademicTrack
    public let interactionMode: Vocab3DInteractionMode
    public let cards: [Vocab3DCard]
    public let currentIndex: Int
    public let activeDimensionTab: VocabQuizDimension
    public let currentQuizState: Vocab3DQuizQuestionState?
    public let lastEvaluationFeedbackTr: String?
    public let lastEarnedScoreDeltaText: String?
    public let isPaywallPresented: Bool
    public let paywallReasonTr: String
    public let wordRace: WordRaceViewState

    public init(
        profile: UserStudyProfile = UserStudyProfile(hasCompletedOnboarding: true),
        selectedTrack: AcademicTrack = .healthSciences,
        interactionMode: Vocab3DInteractionMode = .explore3DCard,
        cards: [Vocab3DCard] = Vocab3DSeedData.healthCards,
        currentIndex: Int = 0,
        activeDimensionTab: VocabQuizDimension = .meaning,
        currentQuizState: Vocab3DQuizQuestionState? = nil,
        lastEvaluationFeedbackTr: String? = nil,
        lastEarnedScoreDeltaText: String? = nil,
        isPaywallPresented: Bool = false,
        paywallReasonTr: String = "Sağlık, Fen ve Sosyal kelime paketlerinin hepsi Pro'da.",
        wordRace: WordRaceViewState = WordRaceViewState()
    ) {
        self.wordRace = wordRace
        self.profile = profile
        self.selectedTrack = selectedTrack
        self.interactionMode = interactionMode
        self.cards = cards
        self.currentIndex = currentIndex
        self.activeDimensionTab = activeDimensionTab
        self.currentQuizState = currentQuizState
        self.lastEvaluationFeedbackTr = lastEvaluationFeedbackTr
        self.lastEarnedScoreDeltaText = lastEarnedScoreDeltaText
        self.isPaywallPresented = isPaywallPresented
        self.paywallReasonTr = paywallReasonTr
    }

    // MARK: - Computed Properties

    public var currentCard: Vocab3DCard? {
        guard cards.indices.contains(currentIndex) else { return cards.first }
        return cards[currentIndex]
    }

    public var fullyLearnedCount: Int {
        cards.filter(\.isFullyLearned).count
    }

    public var masterySummaryBannerTr: String {
        String(
            format: "Tam öğrenilen %d/%d kelime",
            fullyLearnedCount,
            cards.count
        )
    }

    public var progressPositionText: String {
        let total = max(1, cards.count)
        let current = cards.isEmpty ? 0 : (currentIndex + 1)
        return "Kelime \(current) / \(total) · \(selectedTrack.titleTr)"
    }

    public var canGoPrevious: Bool {
        currentIndex > 0
    }

    public var canGoNext: Bool {
        currentIndex + 1 < cards.count
    }

    public var formattedCurrentScore: String {
        String(format: "%.2f", profile.currentEstimatedScore)
    }

    public var formattedTargetScore: String {
        String(format: "%.2f", profile.targetScore)
    }
}

/// 3 Boyutlu Kelime Kullanıcı Niyetleri (UDF UiEvent)
public enum Vocab3DUiEvent: Sendable {
    case onAppear
    case selectTrack(AcademicTrack)
    case switchInteractionMode(Vocab3DInteractionMode)
    case selectDimensionTab(VocabQuizDimension)
    case selectQuizOption(String)
    case advanceToNextQuizOrCard
    case nextCard
    case previousCard
    case dismissPaywall
    case upgradeSubscription(SubscriptionTier)
    case pronounce(String)
    case startWordRace
    case selectWordRaceOption(String)
    case stopWordRace
}

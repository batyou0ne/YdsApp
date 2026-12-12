import Foundation

/// YÖKDİL Deneme akış aşamaları
public enum YokdilMockExamPhase: String, Equatable, Sendable {
    case setup
    case inProgress
    case result
}

/// YÖKDİL Deneme ekran durumu (Immutable ViewState — SwiftUI <-> Compose 1:1).
/// Alanlar dışarıdan değiştirilemez; geçişler yalnızca `YokdilMockExamReducer` ile yapılır.
public struct YokdilMockExamViewState: Equatable, Sendable {
    public fileprivate(set) var phase: YokdilMockExamPhase = .setup
    public fileprivate(set) var track: AcademicTrack = .healthSciences
    public fileprivate(set) var targetScore: Double = 55.0
    public fileprivate(set) var selectedFormat: YokdilMockExamFormat = .quarter
    /// Domain'de hesaplanan format kilitleri (freemium)
    public fileprivate(set) var lockedFormats: Set<YokdilMockExamFormat> = []
    public fileprivate(set) var paper: YokdilMockExamPaper?
    public fileprivate(set) var currentIndex: Int = 0
    public fileprivate(set) var answers: [String: String] = [:]
    public fileprivate(set) var flaggedQuestionIds: Set<String> = []
    public fileprivate(set) var remainingSeconds: Int = 0
    public fileprivate(set) var result: YokdilMockExamResult?
    /// Bu denemeyle birlikte hesaplanan geçmiş trendi (ilk denemede `attemptCount == 1`).
    public fileprivate(set) var trend: YokdilMockExamTrend?
    /// Setup ekranında gösterilen son deneme puanı.
    public fileprivate(set) var lastAttemptScore: Double?
    public fileprivate(set) var isQuestionNavigatorPresented: Bool = false
    public fileprivate(set) var reviewQuestionId: String?
    public fileprivate(set) var isPaywallBlurActive: Bool = true
    public fileprivate(set) var isPaywallSheetPresented: Bool = false
    public fileprivate(set) var paywallReasonTr: String = ""
    public fileprivate(set) var isLoading: Bool = false
    public fileprivate(set) var isDismissed: Bool = false

    public init(
        track: AcademicTrack = .healthSciences,
        targetScore: Double = 55.0,
        lockedFormats: Set<YokdilMockExamFormat> = []
    ) {
        self.track = track
        self.targetScore = targetScore
        self.lockedFormats = lockedFormats
    }

    // MARK: Türetilmiş değerler

    public var items: [YokdilMockExamItem] { paper?.items ?? [] }

    public var currentItem: YokdilMockExamItem? {
        items.indices.contains(currentIndex) ? items[currentIndex] : nil
    }

    public var currentSection: YokdilExamSection? {
        guard let item = currentItem else { return nil }
        return YokdilExamBlueprint.sections.first { $0.id == item.sectionId }
    }

    /// Bölüm ilk sorusunda strateji kartı gösterilir
    public var isFirstQuestionOfSection: Bool {
        guard let item = currentItem else { return false }
        return currentIndex == 0 || items[currentIndex - 1].sectionId != item.sectionId
    }

    public var selectedOptionForCurrent: String? {
        currentItem.flatMap { answers[$0.question.id] }
    }

    public var answeredCount: Int { answers.count }
    public var blankCount: Int { max(0, items.count - answeredCount) }

    public var isCurrentFlagged: Bool {
        currentItem.map { flaggedQuestionIds.contains($0.question.id) } ?? false
    }

    public var canGoPrevious: Bool { currentIndex > 0 }
    public var canGoNext: Bool { currentIndex < items.count - 1 }

    public var formattedTimer: String {
        let s = max(0, remainingSeconds)
        return s >= 3600
            ? String(format: "%d:%02d:%02d", s / 3600, (s % 3600) / 60, s % 60)
            : String(format: "%02d:%02d", s / 60, s % 60)
    }

    /// Son %10 süre kritik
    public var isTimeCritical: Bool {
        guard let paper else { return false }
        return remainingSeconds <= max(60, paper.durationSeconds / 10)
    }

    public var isSelectedFormatLocked: Bool { lockedFormats.contains(selectedFormat) }

    public var reviewItem: YokdilMockExamItem? {
        guard let id = reviewQuestionId else { return nil }
        return items.first { $0.question.id == id }
    }

    public var requiredCorrectForTarget: Int {
        YokdilExamBlueprint.requiredCorrectCount(forTargetScore: targetScore)
    }
}

/// Kullanıcı niyetleri (UDF UiEvent)
public enum YokdilMockExamUiEvent: Sendable, Equatable {
    case onAppear
    case selectFormat(YokdilMockExamFormat)
    case start
    case selectOption(optionId: String)
    case clearAnswer
    case toggleFlag
    case next
    case previous
    case jumpTo(index: Int)
    case toggleNavigator
    /// Sheet kapanışı gibi dış kaynaklı kapatmalar için idempotent olay
    case closeNavigator
    case tick
    case submit
    case openReview(questionId: String)
    case closeReview
    case openPaywall(reasonTr: String)
    case dismissPaywall
    case upgradeSubscription(SubscriptionTier)
    case restart
    case dismiss
}

/// Yan etkilerden (repository / use case) dönen iç aksiyonlar
public enum YokdilMockExamInternalAction: Sendable, Equatable {
    case setupLoaded(track: AcademicTrack, targetScore: Double, lockedFormats: Set<YokdilMockExamFormat>, isBlurActive: Bool)
    case paperBuilt(YokdilMockExamPaper)
    case evaluated(YokdilMockExamResult, trend: YokdilMockExamTrend?)
    case historyLoaded(lastAttemptScore: Double?)
    /// Kalan süre bitiş anına göre yeniden hesaplandı
    case timeSynced(remainingSeconds: Int)
    case subscriptionUpgraded(lockedFormats: Set<YokdilMockExamFormat>)
    case loading(Bool)
}

/// Saf reducer: (state, event) -> state. Platformdan bağımsız, Compose tarafında aynen taşınabilir.
public enum YokdilMockExamReducer {
    public static func reduce(_ state: YokdilMockExamViewState, _ event: YokdilMockExamUiEvent) -> YokdilMockExamViewState {
        var s = state
        switch event {
        case .onAppear, .start, .submit, .upgradeSubscription:
            break // yan etki ViewModel'de

        case .selectFormat(let format):
            guard s.phase == .setup else { break }
            s.selectedFormat = format

        case .selectOption(let optionId):
            guard s.phase == .inProgress, let item = s.currentItem else { break }
            s.answers[item.question.id] = optionId

        case .clearAnswer:
            guard s.phase == .inProgress, let item = s.currentItem else { break }
            s.answers.removeValue(forKey: item.question.id)

        case .toggleFlag:
            guard let item = s.currentItem else { break }
            if s.flaggedQuestionIds.contains(item.question.id) {
                s.flaggedQuestionIds.remove(item.question.id)
            } else {
                s.flaggedQuestionIds.insert(item.question.id)
            }

        case .next:
            if s.canGoNext { s.currentIndex += 1 }

        case .previous:
            if s.canGoPrevious { s.currentIndex -= 1 }

        case .jumpTo(let index):
            if s.items.indices.contains(index) {
                s.currentIndex = index
                s.isQuestionNavigatorPresented = false
            }

        case .toggleNavigator:
            s.isQuestionNavigatorPresented.toggle()

        case .closeNavigator:
            s.isQuestionNavigatorPresented = false

        case .tick:
            // Kalan süre ViewModel'de bitiş anından hesaplanır (`timeSynced`);
            // saniye saymak arka planda süreyi dondururdu.
            break

        case .openReview(let id):
            s.reviewQuestionId = id

        case .closeReview:
            s.reviewQuestionId = nil

        case .openPaywall(let reason):
            s.isPaywallSheetPresented = true
            s.paywallReasonTr = reason

        case .dismissPaywall:
            s.isPaywallSheetPresented = false

        case .restart:
            s.phase = .setup
            s.paper = nil
            s.result = nil
            s.answers = [:]
            s.flaggedQuestionIds = []
            s.currentIndex = 0
            s.reviewQuestionId = nil

        case .dismiss:
            s.isDismissed = true
        }
        return s
    }

    public static func reduce(_ state: YokdilMockExamViewState, _ action: YokdilMockExamInternalAction) -> YokdilMockExamViewState {
        var s = state
        switch action {
        case let .setupLoaded(track, target, locked, blur):
            s.track = track
            s.targetScore = target
            s.lockedFormats = locked
            s.isPaywallBlurActive = blur
            s.isLoading = false

        case .paperBuilt(let paper):
            s.paper = paper
            s.phase = .inProgress
            s.currentIndex = 0
            s.answers = [:]
            s.flaggedQuestionIds = []
            s.remainingSeconds = paper.durationSeconds
            s.result = nil
            s.isLoading = false

        case .timeSynced(let remaining):
            guard s.phase == .inProgress else { break }
            s.remainingSeconds = max(0, remaining)

        case .historyLoaded(let lastScore):
            s.lastAttemptScore = lastScore

        case .evaluated(let result, let trend):
            s.result = result
            s.trend = trend
            if trend != nil { s.lastAttemptScore = result.projectedScore }
            s.phase = .result
            s.isQuestionNavigatorPresented = false
            s.isLoading = false

        case .subscriptionUpgraded(let locked):
            s.lockedFormats = locked
            s.isPaywallBlurActive = false
            s.isPaywallSheetPresented = false

        case .loading(let flag):
            s.isLoading = flag
        }
        return s
    }
}

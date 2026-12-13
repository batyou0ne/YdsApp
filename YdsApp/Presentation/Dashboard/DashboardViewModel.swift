import Combine
import Foundation

@MainActor
public final class DashboardViewModel: ObservableObject {
    @Published public private(set) var state: DashboardViewState

    private let userStudyRepository: any UserStudyRepository
    private let vocabularyRepository: any VocabularyRepository
    private let sentenceXRayRepository: any SentenceXRayRepository
    private let sprintQuestionRepository: any SprintQuestionRepository
    private let mistakeVaultRepository: any MistakeVaultRepository
    private let weeklyCheckInRepository: any WeeklyCheckInRepository

    private let calculateScoreUseCase: CalculateEstimatedScoreUseCase
    private let generatePrescriptionUseCase: GenerateDailyPrescriptionUseCase
    private let checkEntitlementUseCase: CheckEntitlementUseCase
    private let checkInEligibilityUseCase: CheckInEligibilityUseCase
    private let examCalendarRepository: any ExamCalendarRepository
    private let countdownUseCase: YokdilExamCountdownUseCase
    private let mockExamHistoryRepository: any YokdilMockExamHistoryRepository
    private let mockExamTrendUseCase: YokdilMockExamTrendUseCase
    private let onRequestOnboardingReset: (@Sendable () -> Void)?
    private let studyReminderScheduler: any StudyReminderScheduling
    private let studyReminderPolicy: StudyReminderPolicy

    public init(
        container: AppDependencyContainer,
        initialState: DashboardViewState = DashboardViewState(),
        onRequestOnboardingReset: (@Sendable () -> Void)? = nil
    ) {
        self.state = initialState
        self.userStudyRepository = container.userStudyRepository
        self.vocabularyRepository = container.vocabularyRepository
        self.sentenceXRayRepository = container.sentenceXRayRepository
        self.sprintQuestionRepository = container.sprintQuestionRepository
        self.mistakeVaultRepository = container.mistakeVaultRepository
        self.weeklyCheckInRepository = container.weeklyCheckInRepository
        self.calculateScoreUseCase = container.calculateEstimatedScoreUseCase
        self.generatePrescriptionUseCase = container.generateDailyPrescriptionUseCase
        self.checkEntitlementUseCase = container.checkEntitlementUseCase
        self.checkInEligibilityUseCase = container.checkInEligibilityUseCase
        self.examCalendarRepository = container.examCalendarRepository
        self.countdownUseCase = container.yokdilExamCountdownUseCase
        self.mockExamHistoryRepository = container.mockExamHistoryRepository
        self.mockExamTrendUseCase = container.yokdilMockExamTrendUseCase
        self.onRequestOnboardingReset = onRequestOnboardingReset
        self.studyReminderScheduler = container.studyReminderScheduler
        self.studyReminderPolicy = container.studyReminderPolicy
    }

    public func onEvent(_ event: DashboardUiEvent) {
        switch event {
        case .onAppear:
            Task { await refreshDashboardData() }

        case .toggleDailyReminder:
            Task { await handleToggleDailyReminder() }

        case .startNextPrescriptionStep:
            if let nextPending = state.dailyPrescription.steps.first(where: { !$0.isCompleted }) {
                handleStepSelection(nextPending)
            }

        case .tapPrescriptionStep(let step):
            handleStepSelection(step)

        case .selectAcademicTrackFilter(let track):
            Task { await handleTrackChange(track) }

        case .openPaywall(let reasonTr):
            updateState(isPaywallPresented: true, paywallTriggerReasonTr: reasonTr)

        case .dismissPaywall:
            updateState(isPaywallPresented: false)

        case .upgradeSubscription(let tier):
            Task { await applySubscriptionUpgrade(tier) }

        case .clearNavigationRequest:
            updateState(requestedNavigationTab: .some(nil))

        case .openWeeklyCheckIn:
            if state.checkInEligibility.isEligible {
                updateState(isWeeklyCheckInSheetPresented: true)
            } else {
                updateState(
                    isPaywallPresented: true,
                    paywallTriggerReasonTr: state.checkInEligibility.reasonTr ?? "Haftalık Check-In denemesine hemen erişmek için Pro'ya geç."
                )
            }

        case .dismissWeeklyCheckIn:
            updateState(isWeeklyCheckInSheetPresented: false)
            Task { await refreshDashboardData() }

        case .openMockExam:
            updateState(isMockExamPresented: true)

        case .dismissMockExam:
            updateState(isMockExamPresented: false)
            Task { await refreshDashboardData() }

        case .restartOnboardingDiagnostic:
            Task {
                let current = await userStudyRepository.getUserProfile()
                let resetProfile = UserStudyProfile(
                    hasCompletedOnboarding: false,
                    targetExam: current.targetExam,
                    academicTrack: current.academicTrack,
                    initialEstimatedScore: current.initialEstimatedScore,
                    currentEstimatedScore: current.currentEstimatedScore,
                    targetScore: current.targetScore,
                    daysRemainingUntilExam: current.daysRemainingUntilExam,
                    streakDays: current.streakDays,
                    todayEarnedScoreDelta: current.todayEarnedScoreDelta,
                    subscriptionTier: current.subscriptionTier,
                    dailyFreeXRayUsedCount: current.dailyFreeXRayUsedCount,
                    completedPrescriptionStepsToday: current.completedPrescriptionStepsToday,
                    weakestCategories: current.weakestCategories
                )
                await userStudyRepository.saveUserProfile(resetProfile)
                updateState(profile: resetProfile)
                onRequestOnboardingReset?()
            }
        }
    }

    public func refreshDashboardData() async {
        let profile = await userStudyRepository.getUserProfile()
        let records = await userStudyRepository.getCategoryMasteries()
        let vocab = await vocabularyRepository.getAllVocabCards()
        let xrays = await sentenceXRayRepository.getAllXRayItems()
        let sprints = await sprintQuestionRepository.getAllQuestions()
        let mistakes = await mistakeVaultRepository.getMistakeItems()

        let reportCard = calculateScoreUseCase.execute(profile: profile, categoryRecords: records)
        let prescription = generatePrescriptionUseCase.execute(
            profile: profile,
            vocabCards: vocab,
            xrayItems: xrays,
            sprintQuestions: sprints,
            mistakeItems: mistakes
        )
        let events = await userStudyRepository.getScoreEvents(since: nil)
        let latestCheckIn = await weeklyCheckInRepository.getLatestReport()
        let eligibility = checkInEligibilityUseCase.execute(
            profile: profile,
            lastReportDate: latestCheckIn?.date
        )

        let sessions = await examCalendarRepository.getUpcomingSessions()
        let countdown = countdownUseCase.execute(sessions: sessions, track: profile.academicTrack, now: Date())
        let mockTrend = mockExamTrendUseCase.execute(records: await mockExamHistoryRepository.getRecords())

        updateState(
            profile: profile,
            reportCard: reportCard,
            dailyPrescription: prescription,
            recentScoreEvents: events,
            checkInEligibility: eligibility,
            latestCheckInReport: .some(latestCheckIn),
            examCountdown: .some(countdown),
            mockExamTrend: .some(mockTrend),
            isDailyReminderEnabled: await studyReminderScheduler.isDailyReminderEnabled()
        )

        // Hatırlatma açıksa metni güncel puan açığıyla yenile
        if state.isDailyReminderEnabled {
            _ = await studyReminderScheduler.enableDailyReminder(
                hour: StudyReminderPolicy.defaultHour,
                content: studyReminderPolicy.content(for: profile)
            )
        }
    }

    private func handleToggleDailyReminder() async {
        if state.isDailyReminderEnabled {
            await studyReminderScheduler.disableDailyReminder()
            updateState(workoutCompletionBannerTr: .some("Günlük hatırlatma kapatıldı"), isDailyReminderEnabled: false)
            return
        }
        let granted = await studyReminderScheduler.enableDailyReminder(
            hour: StudyReminderPolicy.defaultHour,
            content: studyReminderPolicy.content(for: state.profile)
        )
        updateState(
            workoutCompletionBannerTr: .some(granted
                ? "Her gün \(StudyReminderPolicy.defaultHour):00'de hatırlatırız"
                : "Bildirim izni yok. Ayarlar'dan açabilirsin"),
            isDailyReminderEnabled: granted
        )
    }

    private func handleStepSelection(_ step: DailyPrescriptionStep) {
        if checkEntitlementUseCase.isPrescriptionStepLocked(
            stepIndex: step.stepIndex,
            tier: state.profile.subscriptionTier
        ) {
            updateState(
                isPaywallPresented: true,
                paywallTriggerReasonTr: "Ücretsiz planda ilk 7 adım açık. \(step.stepIndex). adım Pro'da."
            )
            return
        }

        Task {
            let current = state.profile
            let newCompletedCount = max(current.completedPrescriptionStepsToday, step.stepIndex)
            let didAdvance = newCompletedCount > current.completedPrescriptionStepsToday
            let deltaIncrement = didAdvance ? step.estimatedScoreImpact : 0.0
            let updatedScore = min(100.0, ((current.currentEstimatedScore + deltaIncrement) * 20.0).rounded() / 20.0)
            let updatedTodayDelta = ((current.todayEarnedScoreDelta + deltaIncrement) * 20.0).rounded() / 20.0

            let updatedProfile = UserStudyProfile(
                hasCompletedOnboarding: current.hasCompletedOnboarding,
                targetExam: current.targetExam,
                academicTrack: current.academicTrack,
                initialEstimatedScore: current.initialEstimatedScore,
                currentEstimatedScore: updatedScore,
                targetScore: current.targetScore,
                daysRemainingUntilExam: current.daysRemainingUntilExam,
                streakDays: current.streakDays,
                todayEarnedScoreDelta: updatedTodayDelta,
                subscriptionTier: current.subscriptionTier,
                dailyFreeXRayUsedCount: current.dailyFreeXRayUsedCount,
                completedPrescriptionStepsToday: newCompletedCount,
                weakestCategories: current.weakestCategories
            )

            await userStudyRepository.saveUserProfile(updatedProfile)
            await refreshDashboardData()

            let targetTab: AppMainTab
            switch step.stepType {
            case .vocab3D:
                targetTab = .vocab3D
            case .sentenceXRay:
                targetTab = .sentenceXRay
            case .microSprint:
                targetTab = .microSprint
            case .mistakeVaultReview:
                targetTab = .mistakeVault
            }

            let banner = String(
                format: "Adım %d/14 tamamlandı · tahmini puanına +%.2f",
                step.stepIndex,
                step.estimatedScoreImpact
            )

            updateState(
                workoutCompletionBannerTr: banner,
                requestedNavigationTab: targetTab
            )
        }
    }

    private func handleTrackChange(_ track: AcademicTrack) async {
        if track != state.profile.academicTrack &&
            !checkEntitlementUseCase.canSwitchAcademicTrackFilter(tier: state.profile.subscriptionTier) {
            updateState(
                isPaywallPresented: true,
                paywallTriggerReasonTr: "Üç alanın hepsi Pro'da."
            )
            return
        }

        let current = state.profile
        let updatedProfile = UserStudyProfile(
            hasCompletedOnboarding: current.hasCompletedOnboarding,
            targetExam: current.targetExam,
            academicTrack: track,
            initialEstimatedScore: current.initialEstimatedScore,
            currentEstimatedScore: current.currentEstimatedScore,
            targetScore: current.targetScore,
            daysRemainingUntilExam: current.daysRemainingUntilExam,
            streakDays: current.streakDays,
            todayEarnedScoreDelta: current.todayEarnedScoreDelta,
            subscriptionTier: current.subscriptionTier,
            dailyFreeXRayUsedCount: current.dailyFreeXRayUsedCount,
            completedPrescriptionStepsToday: current.completedPrescriptionStepsToday,
            weakestCategories: current.weakestCategories
        )
        await userStudyRepository.saveUserProfile(updatedProfile)
        await refreshDashboardData()
    }

    private func applySubscriptionUpgrade(_ tier: SubscriptionTier) async {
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
        await refreshDashboardData()
        updateState(
            isPaywallPresented: false,
            workoutCompletionBannerTr: "\(tier.displayNameTr) etkin. Günlük planın 14 adımı, Cümle Röntgeni ve Çeldirici Koçu açık."
        )
    }

    private func updateState(
        profile: UserStudyProfile? = nil,
        reportCard: ScoreReportCard? = nil,
        dailyPrescription: DailyPrescription? = nil,
        isPaywallPresented: Bool? = nil,
        paywallTriggerReasonTr: String? = nil,
        workoutCompletionBannerTr: String?? = nil,
        requestedNavigationTab: AppMainTab?? = nil,
        recentScoreEvents: [ScoreEvent]? = nil,
        checkInEligibility: CheckInEligibility? = nil,
        latestCheckInReport: CheckInReport?? = nil,
        isWeeklyCheckInSheetPresented: Bool? = nil,
        isMockExamPresented: Bool? = nil,
        examCountdown: YokdilExamCountdownUseCase.Countdown?? = nil,
        mockExamTrend: YokdilMockExamTrend?? = nil,
        isDailyReminderEnabled: Bool? = nil
    ) {
        state = DashboardViewState(
            profile: profile ?? state.profile,
            reportCard: reportCard ?? state.reportCard,
            dailyPrescription: dailyPrescription ?? state.dailyPrescription,
            isPaywallPresented: isPaywallPresented ?? state.isPaywallPresented,
            paywallTriggerReasonTr: paywallTriggerReasonTr ?? state.paywallTriggerReasonTr,
            workoutCompletionBannerTr: workoutCompletionBannerTr ?? state.workoutCompletionBannerTr,
            requestedNavigationTab: requestedNavigationTab ?? state.requestedNavigationTab,
            recentScoreEvents: recentScoreEvents ?? state.recentScoreEvents,
            checkInEligibility: checkInEligibility ?? state.checkInEligibility,
            latestCheckInReport: latestCheckInReport != nil ? latestCheckInReport! : state.latestCheckInReport,
            isWeeklyCheckInSheetPresented: isWeeklyCheckInSheetPresented ?? state.isWeeklyCheckInSheetPresented,
            isMockExamPresented: isMockExamPresented ?? state.isMockExamPresented,
            examCountdown: examCountdown != nil ? examCountdown! : state.examCountdown,
            mockExamTrend: mockExamTrend != nil ? mockExamTrend! : state.mockExamTrend,
            isDailyReminderEnabled: isDailyReminderEnabled ?? state.isDailyReminderEnabled
        )
    }
}

import Foundation

/// Uygulama içi ana sekme hedefleri
public enum AppMainTab: String, CaseIterable, Equatable, Sendable {
    case dashboard = "DASHBOARD"
    case sentenceXRay = "SENTENCE_XRAY"
    case vocab3D = "VOCAB_3D"
    case microSprint = "MICRO_SPRINT"
    case mistakeVault = "MISTAKE_VAULT"

    public var titleTr: String {
        switch self {
        case .dashboard: return "Reçete & Karne"
        case .sentenceXRay: return "Cümle Röntgeni"
        case .vocab3D: return "3B Kelime"
        case .microSprint: return "Mikro-Sprint"
        case .mistakeVault: return "Hata Kumbarası"
        }
    }

    public var iconSystemName: String {
        switch self {
        case .dashboard: return "gauge.with.dots.needle.67percent"
        case .sentenceXRay: return "waveform.path.ecg.rectangle.fill"
        case .vocab3D: return "cube.transparent.fill"
        case .microSprint: return "bolt.badge.clock.fill"
        case .mistakeVault: return "tray.full.fill"
        }
    }
}

/// Dashboard Ekran Durumu (Immutable ViewState - SwiftUI <-> Jetpack Compose 1:1)
public struct DashboardViewState: Equatable, Sendable {
    public let profile: UserStudyProfile
    public let reportCard: ScoreReportCard
    public let dailyPrescription: DailyPrescription
    public let isPaywallPresented: Bool
    public let paywallTriggerReasonTr: String
    public let workoutCompletionBannerTr: String?
    public let requestedNavigationTab: AppMainTab?
    public let recentScoreEvents: [ScoreEvent]
    public let checkInEligibility: CheckInEligibility
    public let latestCheckInReport: CheckInReport?
    public let isWeeklyCheckInSheetPresented: Bool
    public let isMockExamPresented: Bool
    /// Alanına göre en yakın e-YÖKDİL oturumu (Domain'de hesaplanır)
    public let examCountdown: YokdilExamCountdownUseCase.Countdown?
    /// Deneme geçmişinden türetilen puan trendi (hiç deneme yoksa nil)
    public let mockExamTrend: YokdilMockExamTrend?

    public init(
        profile: UserStudyProfile = UserStudyProfile(hasCompletedOnboarding: true),
        reportCard: ScoreReportCard = ScoreReportCard(
            estimatedTotalScore: 53.75,
            initialBaselineScore: 46.25,
            targetScore: 70.00,
            neededScore: 16.25,
            todayEarnedDelta: 0.40,
            categoryRecords: MistakeVaultSeedData.defaultCategoryMasteries,
            topWeakCategories: [.conjunction, .preposition]
        ),
        dailyPrescription: DailyPrescription = DailyPrescription(dateString: "Bugün", track: .healthSciences, steps: []),
        isPaywallPresented: Bool = false,
        paywallTriggerReasonTr: String = "Günlük reçetenin tamamını (%100 - 14 adım) ve sınırsız Cümle Röntgenini açmak için Pro'ya geç.",
        workoutCompletionBannerTr: String? = nil,
        requestedNavigationTab: AppMainTab? = nil,
        recentScoreEvents: [ScoreEvent] = [],
        checkInEligibility: CheckInEligibility = CheckInEligibility(isEligible: true),
        latestCheckInReport: CheckInReport? = nil,
        isWeeklyCheckInSheetPresented: Bool = false,
        isMockExamPresented: Bool = false,
        examCountdown: YokdilExamCountdownUseCase.Countdown? = nil,
        mockExamTrend: YokdilMockExamTrend? = nil
    ) {
        self.profile = profile
        self.reportCard = reportCard
        self.dailyPrescription = dailyPrescription
        self.isPaywallPresented = isPaywallPresented
        self.paywallTriggerReasonTr = paywallTriggerReasonTr
        self.workoutCompletionBannerTr = workoutCompletionBannerTr
        self.requestedNavigationTab = requestedNavigationTab
        self.recentScoreEvents = recentScoreEvents
        self.checkInEligibility = checkInEligibility
        self.latestCheckInReport = latestCheckInReport
        self.isWeeklyCheckInSheetPresented = isWeeklyCheckInSheetPresented
        self.isMockExamPresented = isMockExamPresented
        self.examCountdown = examCountdown
        self.mockExamTrend = mockExamTrend
    }

    /// Deneme kartının alt satırı: geçmiş varsa son puan + değişim, yoksa format özeti.
    public var mockExamSubtitleTr: String {
        guard let trend = mockExamTrend else {
            return "Gerçek bölüm sırası · 20 / 40 / 80 soru · bölüm karnesi"
        }
        var text = String(format: "Son deneme %.2f puan", trend.latestScore)
        if let delta = trend.deltaTextTr { text += " (\(delta))" }
        text += " · \(trend.attemptCount) deneme"
        return text
    }

    /// Geri sayım: takvimden gelen gün, yoksa profildeki manuel değer
    public var daysRemainingUntilExam: Int {
        examCountdown?.daysRemaining ?? profile.daysRemainingUntilExam
    }

    public var examSessionTitleTr: String {
        examCountdown?.session.titleTr ?? "YÖKDİL"
    }

    /// Hedefe ulaşmak için günlük gereken puan artışı (örn. "+0.09 puan/gün")
    public var requiredDailyGainTr: String? {
        guard let countdown = examCountdown else { return nil }
        let gain = countdown.requiredDailyGain(currentScore: profile.currentEstimatedScore, targetScore: profile.targetScore)
        return gain > 0 ? String(format: "+%.2f puan/gün", gain) : nil
    }

    public var formattedCurrentScore: String {
        String(format: "%.2f", profile.currentEstimatedScore)
    }

    public var formattedInitialScore: String {
        String(format: "%.2f", profile.initialEstimatedScore)
    }

    public var formattedTargetScore: String {
        String(format: "%.2f", profile.targetScore)
    }

    public var formattedNeededScore: String {
        String(format: "+%.2f Puan Kaldı", profile.neededScore)
    }

    public var formattedTodayDelta: String {
        String(format: "+%.2f puan", profile.todayEarnedScoreDelta)
    }

    public var scoreTrajectorySummaryTr: String {
        CalculateEstimatedScoreUseCase.formatScoreTransition(
            before: profile.initialEstimatedScore,
            after: profile.currentEstimatedScore
        )
    }

    public var gaugeProgressFraction: Double {
        min(max(profile.currentEstimatedScore / 100.0, 0.05), 1.0)
    }

    public var targetMarkerFraction: Double {
        min(max(profile.targetScore / 100.0, 0.10), 1.0)
    }

    public var prescriptionButtonTitleTr: String {
        let completed = dailyPrescription.completedStepsCount
        let total = max(14, dailyPrescription.totalStepsCount)
        if completed == 0 {
            return "Günün 15 Dakikalık Antrenmanını Başlat (14 Adım)"
        } else if completed < total {
            return "Günün Antrenmanına Devam Et (\(completed)/\(total) Adım)"
        } else {
            return "Günün Antrenmanı Tamamlandı (+0.55 Puan Eklendi!)"
        }
    }

    public var freeTierGatingSubtitleTr: String {
        if profile.subscriptionTier.isPro {
            return "Pro Aktif • 14 Adımlık Tam Reçete ve Alan Filtreleri Açık"
        } else {
            return "Ücretsiz Plan • İlk 7 Adım (%50) Açık • 8. Adımda Pro Kilidi"
        }
    }

    public var checkInCardTitleTr: String {
        checkInEligibility.isEligible ? "Haftalık Check-In Hazır!" : "Haftalık Check-In"
    }

    public var checkInCardSubtitleTr: String {
        if checkInEligibility.isEligible {
            return "15 soru • 20 dakika • Puanını kalibre et"
        } else {
            return "\(checkInEligibility.daysUntilNextAvailable) gün sonra tekrar açılacak"
        }
    }

    public var lastCheckInScoreDisplayTr: String {
        if let score = profile.lastCheckInScore ?? latestCheckInReport?.scoreAfter {
            return String(format: "Son Check-In: %.2f puan", score)
        } else {
            return "Henüz Check-In çözülmedi"
        }
    }
}

/// Dashboard Kullanıcı Niyetleri (UDF UiEvent)
public enum DashboardUiEvent: Sendable {
    case onAppear
    case startNextPrescriptionStep
    case tapPrescriptionStep(DailyPrescriptionStep)
    case selectAcademicTrackFilter(AcademicTrack)
    case openPaywall(reasonTr: String)
    case dismissPaywall
    case upgradeSubscription(SubscriptionTier)
    case clearNavigationRequest
    case restartOnboardingDiagnostic
    case openWeeklyCheckIn
    case dismissWeeklyCheckIn
    case openMockExam
    case dismissMockExam
}

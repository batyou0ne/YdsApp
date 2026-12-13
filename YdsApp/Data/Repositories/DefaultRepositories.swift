import Foundation

// MARK: - 1. DefaultUserStudyRepository
public actor DefaultUserStudyRepository: UserStudyRepository {
    private let profileStorageKey = "yds.app.user_study_profile.v1"
    private let masteryStorageKey = "yds.app.category_masteries.v1"
    private let scoreEventsStorageKey = "yds.app.score_events.v1"

    private var cachedProfile: UserStudyProfile
    private var cachedMasteries: [CategoryMasteryRecord]
    private var cachedScoreEvents: [ScoreEvent]

    public init() {
        let defaults = UserDefaults.standard
        if let data = defaults.data(forKey: profileStorageKey),
           let decoded = try? JSONDecoder().decode(UserStudyProfile.self, from: data) {
            self.cachedProfile = decoded
        } else {
            self.cachedProfile = UserStudyProfile()
        }

        if let data = defaults.data(forKey: masteryStorageKey),
           let decoded = try? JSONDecoder().decode([CategoryMasteryRecord].self, from: data),
           !decoded.isEmpty {
            // Eski (YDS dağılımlı) kayıtları YÖKDİL kategorilerine taşı
            self.cachedMasteries = decoded.normalizedForYokdil()
        } else {
            self.cachedMasteries = MistakeVaultSeedData.defaultCategoryMasteries
        }

        if let data = defaults.data(forKey: scoreEventsStorageKey),
           let decoded = try? JSONDecoder().decode([ScoreEvent].self, from: data) {
            self.cachedScoreEvents = decoded
        } else {
            self.cachedScoreEvents = []
        }
    }

    public func getUserProfile() async -> UserStudyProfile {
        cachedProfile
    }

    public func saveUserProfile(_ profile: UserStudyProfile) async {
        cachedProfile = profile
        if let data = try? JSONEncoder().encode(profile) {
            UserDefaults.standard.set(data, forKey: profileStorageKey)
        }
    }

    public func getCategoryMasteries() async -> [CategoryMasteryRecord] {
        cachedMasteries
    }

    public func saveCategoryMasteries(_ records: [CategoryMasteryRecord]) async {
        cachedMasteries = records
        if let data = try? JSONEncoder().encode(records) {
            UserDefaults.standard.set(data, forKey: masteryStorageKey)
        }
    }

    public func appendScoreEvent(_ event: ScoreEvent) async {
        cachedScoreEvents.append(event)
        if let data = try? JSONEncoder().encode(cachedScoreEvents) {
            UserDefaults.standard.set(data, forKey: scoreEventsStorageKey)
        }
    }

    public func getScoreEvents(since date: Date? = nil) async -> [ScoreEvent] {
        guard let date else {
            return cachedScoreEvents
        }
        return cachedScoreEvents.filter { $0.date >= date }
    }
}

// MARK: - 2. DefaultSentenceXRayRepository
public actor DefaultSentenceXRayRepository: SentenceXRayRepository {
    private let items: [SentenceXRayItem]

    public init(items: [SentenceXRayItem] = SentenceXRaySeedData.allItems) {
        self.items = items
    }

    public func getXRayItems(for track: AcademicTrack) async -> [SentenceXRayItem] {
        if track == .generalAcademic {
            return items
        }
        let filtered = items.filter { $0.track == track }
        return filtered.isEmpty ? items : filtered
    }

    public func getAllXRayItems() async -> [SentenceXRayItem] {
        items
    }
}

// MARK: - 3. DefaultVocabularyRepository
public actor DefaultVocabularyRepository: VocabularyRepository {
    private let vocabStorageKey = "yds.app.vocab_3d_cards.v1"
    private var cards: [Vocab3DCard]

    public init() {
        let stored: [Vocab3DCard]
        if let data = UserDefaults.standard.data(forKey: vocabStorageKey),
           let decoded = try? JSONDecoder().decode([Vocab3DCard].self, from: data) {
            stored = decoded
        } else {
            stored = []
        }
        self.cards = Self.merge(seed: Vocab3DSeedData.allCards, stored: stored)
    }

    /// Güncel seed içeriği + kayıtlı ilerleme. Yeni eklenen kartlar mevcut kullanıcılara da gelir,
    /// içerik düzeltmeleri yansır; kullanıcının ustalık ilerlemesi korunur.
    static func merge(seed: [Vocab3DCard], stored: [Vocab3DCard]) -> [Vocab3DCard] {
        let progressById = Dictionary(stored.map { ($0.id, $0.masteryProgress) }, uniquingKeysWith: { first, _ in first })
        return seed.map { card in
            guard let progress = progressById[card.id] else { return card }
            return Vocab3DCard(
                id: card.id, headword: card.headword, partOfSpeech: card.partOfSpeech, track: card.track,
                academicMeaningTr: card.academicMeaningTr, mandatoryPreposition: card.mandatoryPreposition,
                ydsTwins: card.ydsTwins, meaningDistractorsTr: card.meaningDistractorsTr,
                prepositionDistractors: card.prepositionDistractors, twinDistractors: card.twinDistractors,
                examExampleSentenceEn: card.examExampleSentenceEn, examExampleSentenceTr: card.examExampleSentenceTr,
                examTipTr: card.examTipTr, masteryProgress: progress
            )
        }
    }

    public func getVocabCards(for track: AcademicTrack) async -> [Vocab3DCard] {
        if track == .generalAcademic {
            return cards
        }
        let filtered = cards.filter { $0.track == track }
        return filtered.isEmpty ? cards : filtered
    }

    public func getAllVocabCards() async -> [Vocab3DCard] {
        cards
    }

    public func updateVocabCardProgress(_ updatedCard: Vocab3DCard) async {
        if let index = cards.firstIndex(where: { $0.id == updatedCard.id }) {
            cards[index] = updatedCard
            if let data = try? JSONEncoder().encode(cards) {
                UserDefaults.standard.set(data, forKey: vocabStorageKey)
            }
        }
    }
}

// MARK: - 4. DefaultSprintQuestionRepository
public actor DefaultSprintQuestionRepository: SprintQuestionRepository {
    private let questions: [SprintQuestion]

    public init(questions: [SprintQuestion] = SprintQuestionSeedData.allQuestions) {
        self.questions = questions
    }

    public func getDiagnosticQuestions() async -> [SprintQuestion] {
        questions.filter {
            $0.isDiagnosticOnboarding && !$0.id.hasPrefix(SprintQuestionAdaptivePoolSeedData.idPrefix)
        }
    }

    public func getDiagnosticQuestions(
        band: QuestionDifficultyBand,
        category: QuestionCategory?,
        track: AcademicTrack,
        excluding excludedQuestionIds: Set<String>
    ) async -> [SprintQuestion] {
        let pool = questions.filter { question in
            question.isDiagnosticOnboarding
                && question.difficultyBand == band
                && !excludedQuestionIds.contains(question.id)
                && (category == nil || question.category == category)
        }
        guard track != .generalAcademic else { return pool }
        let trackMatches = pool.filter { $0.track == track }
        return trackMatches + pool.filter { $0.track != track }
    }

    public func getQuestions(
        for track: AcademicTrack,
        mode: MicroSprintMode?,
        category: QuestionCategory?
    ) async -> [SprintQuestion] {
        var result = questions.filter { !$0.isDiagnosticOnboarding }

        if let mode {
            let modeMatches = result.filter { $0.sprintMode == mode }
            if !modeMatches.isEmpty {
                result = modeMatches
            }
        }

        if let category {
            let categoryMatches = result.filter { $0.category == category }
            if !categoryMatches.isEmpty {
                result = categoryMatches
            }
        }

        if track != .generalAcademic {
            let trackMatches = result.filter { $0.track == track }
            if !trackMatches.isEmpty {
                return trackMatches + result.filter { $0.track != track }
            }
        }

        return result
    }

    public func getAllQuestions() async -> [SprintQuestion] {
        questions
    }
}

// MARK: - 5. DefaultMistakeVaultRepository
public actor DefaultMistakeVaultRepository: MistakeVaultRepository {
    private let mistakeStorageKey = "yds.app.mistake_vault.v1"
    private var mistakes: [MistakeVaultItem]

    public init() {
        // Yeni kullanıcı boş kumbarayla başlar: örnek (seed) hatalar gerçek kullanıcıya gösterilmez.
        // Kayıtlı ama boş bir kumbara da boş kalır. Eski sürümlerden kalan örnek kayıtlar temizlenir.
        if let data = UserDefaults.standard.data(forKey: mistakeStorageKey),
           let decoded = try? JSONDecoder().decode([MistakeVaultItem].self, from: data) {
            let seedIds = Set(MistakeVaultSeedData.initialMistakes.map(\.id))
            self.mistakes = decoded.filter { !seedIds.contains($0.id) }
        } else {
            self.mistakes = []
        }
    }

    public func getMistakeItems() async -> [MistakeVaultItem] {
        mistakes
    }

    public func recordMistake(
        question: SprintQuestion,
        selectedOption: QuestionOption,
        date: Date = Date()
    ) async {
        upsert(
            question: question,
            selectedId: selectedOption.id,
            selectedText: selectedOption.text,
            feedback: selectedOption.distractorCoachFeedback,
            date: date
        )
    }

    public func recordSkippedQuestion(question: SprintQuestion, date: Date = Date()) async {
        let correctFeedback = question.correctOption?.distractorCoachFeedback
        let feedback = DistractorExplanation(
            praiseTextTr: "Emin olmadığını fark ettin; şimdi kuralı öğrenme zamanı.",
            trapReasonTr: "Bu soruyu boş bıraktın. YÖKDİL'de yanlış doğruyu götürmez: boş bırakılan her soru ortalama 0.25 puan kaybettirir. Emin değilsen eleme yap ve mutlaka işaretle.",
            winningRuleTr: correctFeedback?.winningRuleTr ?? "",
            grammarRuleTag: correctFeedback?.grammarRuleTag ?? "SKIPPED_QUESTION"
        )
        upsert(question: question, selectedId: "", selectedText: "Hiçbir şık işaretlenmedi", feedback: feedback, date: date)
    }

    private func upsert(
        question: SprintQuestion,
        selectedId: String,
        selectedText: String,
        feedback: DistractorExplanation,
        date: Date
    ) {
        let correctOptionText = question.correctOption?.text ?? question.correctOptionId
        let existing = mistakes.firstIndex(where: { $0.questionId == question.id }).map { mistakes[$0] }
        let item = MistakeVaultItem(
            id: existing?.id ?? "mv-\(question.id)-\(Int(date.timeIntervalSince1970))",
            questionId: question.id,
            stemPreview: MistakeVaultItem.makeStemPreview(from: question.stemText),
            selectedWrongOptionId: selectedId,
            selectedWrongOptionText: selectedText,
            correctOptionId: question.correctOptionId,
            correctOptionText: correctOptionText,
            category: question.category,
            track: question.track,
            grammarRuleTag: feedback.grammarRuleTag,
            grammarRuleTitleTr: Self.ruleTitle(for: feedback.grammarRuleTag, category: question.category),
            praiseTextTr: feedback.praiseTextTr,
            trapReasonTr: feedback.trapReasonTr,
            winningRuleTr: feedback.winningRuleTr,
            failedCount: (existing?.failedCount ?? 0) + 1,
            masteredInReviewCount: 0,
            isResolved: false,
            lastMistakeDate: date
        )
        if let index = mistakes.firstIndex(where: { $0.questionId == question.id }) {
            mistakes[index] = item
        } else {
            mistakes.insert(item, at: 0)
        }
        persist()
    }

    public func markMistakeReviewed(mistakeId: String, answeredCorrectly: Bool) async {
        guard let index = mistakes.firstIndex(where: { $0.id == mistakeId }) else { return }
        let current = mistakes[index]
        let newMasteredCount = answeredCorrectly ? (current.masteredInReviewCount + 1) : 0
        let resolved = answeredCorrectly && newMasteredCount >= 1
        mistakes[index] = MistakeVaultItem(
            id: current.id,
            questionId: current.questionId,
            stemPreview: current.stemPreview,
            selectedWrongOptionId: current.selectedWrongOptionId,
            selectedWrongOptionText: current.selectedWrongOptionText,
            correctOptionId: current.correctOptionId,
            correctOptionText: current.correctOptionText,
            category: current.category,
            track: current.track,
            grammarRuleTag: current.grammarRuleTag,
            grammarRuleTitleTr: current.grammarRuleTitleTr,
            praiseTextTr: current.praiseTextTr,
            trapReasonTr: current.trapReasonTr,
            winningRuleTr: current.winningRuleTr,
            failedCount: answeredCorrectly ? current.failedCount : (current.failedCount + 1),
            masteredInReviewCount: newMasteredCount,
            isResolved: resolved,
            lastMistakeDate: current.lastMistakeDate
        )
        persist()
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(mistakes) {
            UserDefaults.standard.set(data, forKey: mistakeStorageKey)
        }
    }

    public static func ruleTitle(for tag: String, category: QuestionCategory) -> String {
        switch tag {
        case "CONJ_CLAUSE_VS_NP", "CONJ_PARTICIPLE_NP_TRAP":
            return "Tam cümle (although) ya da isim öbeği (despite, regardless of)"
        case "CONJ_CAUSE_VS_CONTRAST", "CONJ_POLARITY_CONTRAST":
            return "Bağlacın yönü: zıtlık mı, paralellik mi"
        case "PREP_TURKISH_AGAINST_TRAP", "PREP_SUSCEPTIBLE_TO_IN":
            return "Yatkınlık sıfatlarından sonra 'to' (susceptible to, vulnerable to)"
        case "TRANS_MAIN_VERB_MISMATCH", "TRANS_MAIN_VERB_AND_CONJ":
            return "Çeviride ana yüklem ve bağlaç eşleşmesi"
        case "TRANS_SINCE_CAUSE_VS_TIME":
            return "'Since' neden mi (-dığı için), zaman mı"
        case "RED_ACTIVE_VS_PASSIVE_PARTICIPLE":
            return "Cansız özneden sonra pasif kısaltma (V3)"
        case "IRRELEVANT_PRONOUN_CHAIN", "IRRELEVANT_TOPIC_SHIFT":
            return "Anlamı bozan cümlede zamir takibi (this, such, they)"
        default:
            return "\(category.shortTitleTr) sorusundaki tuzak"
        }
    }
}

// MARK: - 6. DefaultWeeklyCheckInRepository
public actor DefaultWeeklyCheckInRepository: WeeklyCheckInRepository {
    private let storageKey = "yds.app.weekly_check_in_reports.v1"
    private var reports: [CheckInReport]

    public init() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode([CheckInReport].self, from: data) {
            self.reports = decoded
        } else {
            self.reports = []
        }
    }

    public func getCheckInReports() async -> [CheckInReport] {
        reports
    }

    public func getLatestReport() async -> CheckInReport? {
        reports.last
    }

    public func saveCheckInReport(_ report: CheckInReport) async {
        reports.append(report)
        if let data = try? JSONEncoder().encode(reports) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }
}

// MARK: - 7. DefaultYokdilMockExamHistoryRepository
public actor DefaultYokdilMockExamHistoryRepository: YokdilMockExamHistoryRepository {
    /// Sınırsız büyümeyi önlemek için son kayıtlar tutulur.
    public static let maxStoredRecords = 50
    private let storageKey = "yds.app.yokdil_mock_exam_history.v1"
    private var records: [YokdilMockExamRecord]

    public init() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode([YokdilMockExamRecord].self, from: data) {
            self.records = decoded
        } else {
            self.records = []
        }
    }

    public func getRecords() async -> [YokdilMockExamRecord] {
        records
    }

    public func saveRecord(_ record: YokdilMockExamRecord) async {
        records.append(record)
        if records.count > Self.maxStoredRecords {
            records.removeFirst(records.count - Self.maxStoredRecords)
        }
        if let data = try? JSONEncoder().encode(records) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }
}

// MARK: - Dependency Container
public struct AppDependencyContainer: Sendable {
    public let userStudyRepository: any UserStudyRepository
    public let sentenceXRayRepository: any SentenceXRayRepository
    public let vocabularyRepository: any VocabularyRepository
    public let sprintQuestionRepository: any SprintQuestionRepository
    public let mistakeVaultRepository: any MistakeVaultRepository
    public let weeklyCheckInRepository: any WeeklyCheckInRepository
    public let examCalendarRepository: any ExamCalendarRepository
    public let mockExamHistoryRepository: any YokdilMockExamHistoryRepository

    public let calculateEstimatedScoreUseCase: CalculateEstimatedScoreUseCase
    public let evaluateVocab3DMasteryUseCase: EvaluateVocab3DMasteryUseCase
    public let evaluateDiagnosticTestUseCase: EvaluateDiagnosticTestUseCase
    public let generateDailyPrescriptionUseCase: GenerateDailyPrescriptionUseCase
    public let checkEntitlementUseCase: CheckEntitlementUseCase
    public let runAdaptiveOnboardingDiagnosticUseCase: RunAdaptiveOnboardingDiagnosticUseCase
    public let buildWeeklyCheckInUseCase: BuildWeeklyCheckInUseCase
    public let evaluateWeeklyCheckInUseCase: EvaluateWeeklyCheckInUseCase
    public let checkInEligibilityUseCase: CheckInEligibilityUseCase
    public let checkInReminderPolicy: CheckInReminderPolicy
    public let buildYokdilMockExamUseCase: BuildYokdilMockExamUseCase
    public let evaluateYokdilMockExamUseCase: EvaluateYokdilMockExamUseCase
    public let yokdilExamCountdownUseCase: YokdilExamCountdownUseCase
    public let yokdilMockExamTrendUseCase: YokdilMockExamTrendUseCase
    public let wordRaceUseCase: WordRaceUseCase
    public let studyReminderPolicy: StudyReminderPolicy
    public let pronunciationSpeaker: any PronunciationSpeaking
    public let studyReminderScheduler: any StudyReminderScheduling

    public init(
        userStudyRepository: any UserStudyRepository = DefaultUserStudyRepository(),
        sentenceXRayRepository: any SentenceXRayRepository = DefaultSentenceXRayRepository(),
        vocabularyRepository: any VocabularyRepository = DefaultVocabularyRepository(),
        sprintQuestionRepository: any SprintQuestionRepository = DefaultSprintQuestionRepository(),
        mistakeVaultRepository: any MistakeVaultRepository = DefaultMistakeVaultRepository(),
        weeklyCheckInRepository: any WeeklyCheckInRepository = DefaultWeeklyCheckInRepository(),
        examCalendarRepository: any ExamCalendarRepository = DefaultExamCalendarRepository(),
        mockExamHistoryRepository: any YokdilMockExamHistoryRepository = DefaultYokdilMockExamHistoryRepository(),
        runAdaptiveOnboardingDiagnosticUseCase: RunAdaptiveOnboardingDiagnosticUseCase = RunAdaptiveOnboardingDiagnosticUseCase(
            engine: AdaptiveDiagnosticEngine(randomness: SystemRandomnessProvider())
        ),
        pronunciationSpeaker: any PronunciationSpeaking = SystemPronunciationSpeaker(),
        studyReminderScheduler: any StudyReminderScheduling = LocalStudyReminderScheduler()
    ) {
        self.pronunciationSpeaker = pronunciationSpeaker
        self.studyReminderScheduler = studyReminderScheduler
        self.wordRaceUseCase = WordRaceUseCase()
        self.studyReminderPolicy = StudyReminderPolicy()
        self.userStudyRepository = userStudyRepository
        self.sentenceXRayRepository = sentenceXRayRepository
        self.vocabularyRepository = vocabularyRepository
        self.sprintQuestionRepository = sprintQuestionRepository
        self.mistakeVaultRepository = mistakeVaultRepository
        self.weeklyCheckInRepository = weeklyCheckInRepository
        self.examCalendarRepository = examCalendarRepository
        self.mockExamHistoryRepository = mockExamHistoryRepository

        self.calculateEstimatedScoreUseCase = CalculateEstimatedScoreUseCase()
        self.evaluateVocab3DMasteryUseCase = EvaluateVocab3DMasteryUseCase()
        self.evaluateDiagnosticTestUseCase = EvaluateDiagnosticTestUseCase()
        self.generateDailyPrescriptionUseCase = GenerateDailyPrescriptionUseCase()
        self.checkEntitlementUseCase = CheckEntitlementUseCase()
        self.runAdaptiveOnboardingDiagnosticUseCase = runAdaptiveOnboardingDiagnosticUseCase
        self.buildWeeklyCheckInUseCase = BuildWeeklyCheckInUseCase()
        self.evaluateWeeklyCheckInUseCase = EvaluateWeeklyCheckInUseCase()
        self.checkInEligibilityUseCase = CheckInEligibilityUseCase()
        self.checkInReminderPolicy = CheckInReminderPolicy()
        self.buildYokdilMockExamUseCase = BuildYokdilMockExamUseCase()
        self.evaluateYokdilMockExamUseCase = EvaluateYokdilMockExamUseCase()
        self.yokdilExamCountdownUseCase = YokdilExamCountdownUseCase()
        self.yokdilMockExamTrendUseCase = YokdilMockExamTrendUseCase()
    }
}

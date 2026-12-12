import Foundation

/// Kullanıcı çalışma profili ve kategori bazlı ustalık karnesi erişim protokolü
public protocol UserStudyRepository: Sendable {
    func getUserProfile() async -> UserStudyProfile
    func saveUserProfile(_ profile: UserStudyProfile) async
    func getCategoryMasteries() async -> [CategoryMasteryRecord]
    func saveCategoryMasteries(_ records: [CategoryMasteryRecord]) async
    func appendScoreEvent(_ event: ScoreEvent) async
    func getScoreEvents(since date: Date?) async -> [ScoreEvent]
}

/// Cümle Röntgeni (Sentence X-Ray) veri erişim protokolü
public protocol SentenceXRayRepository: Sendable {
    func getXRayItems(for track: AcademicTrack) async -> [SentenceXRayItem]
    func getAllXRayItems() async -> [SentenceXRayItem]
}

/// 3 Boyutlu Kelime ve Edat Kartları veri erişim protokolü
public protocol VocabularyRepository: Sendable {
    func getVocabCards(for track: AcademicTrack) async -> [Vocab3DCard]
    func getAllVocabCards() async -> [Vocab3DCard]
    func updateVocabCardProgress(_ updatedCard: Vocab3DCard) async
}

/// Seviye Tespit ve Mikro-Sprint soruları veri erişim protokolü
public protocol SprintQuestionRepository: Sendable {
    /// Legacy 5 soruluk sabit onboarding teşhisi (adaptif havuz hariç)
    func getDiagnosticQuestions() async -> [SprintQuestion]
    /// Adaptif teşhis sorgusu: bant + kategori + track'e göre, `excluding` id'leri hariç tutarak.
    /// Track eşleşenler önce gelir; havuz boşalırsa track filtresi gevşetilir.
    func getDiagnosticQuestions(
        band: QuestionDifficultyBand,
        category: QuestionCategory?,
        track: AcademicTrack,
        excluding excludedQuestionIds: Set<String>
    ) async -> [SprintQuestion]
    func getQuestions(
        for track: AcademicTrack,
        mode: MicroSprintMode?,
        category: QuestionCategory?
    ) async -> [SprintQuestion]
    func getAllQuestions() async -> [SprintQuestion]
}

/// Hata Kumbarası (Mistake Vault) veri erişim protokolü
public protocol MistakeVaultRepository: Sendable {
    func getMistakeItems() async -> [MistakeVaultItem]
    func recordMistake(question: SprintQuestion, selectedOption: QuestionOption, date: Date) async
    /// Boş bırakılan soruyu, kullanıcı hiçbir şık seçmemiş gibi kaydeder (uydurma şık yazılmaz).
    func recordSkippedQuestion(question: SprintQuestion, date: Date) async
    func markMistakeReviewed(mistakeId: String, answeredCorrectly: Bool) async
}

/// Haftalık Check-In mini deneme sonuçları veri erişim protokolü
public protocol WeeklyCheckInRepository: Sendable {
    func getCheckInReports() async -> [CheckInReport]
    func getLatestReport() async -> CheckInReport?
    func saveCheckInReport(_ report: CheckInReport) async
}

/// YÖKDİL / e-YÖKDİL oturum takvimi erişim protokolü (ÖSYM takvimi, uzak senkronla güncellenebilir)
public protocol ExamCalendarRepository: Sendable {
    func getUpcomingSessions() async -> [YokdilExamSession]
}

// MARK: - YÖKDİL Deneme Geçmişi
public protocol YokdilMockExamHistoryRepository: Sendable {
    func getRecords() async -> [YokdilMockExamRecord]
    func saveRecord(_ record: YokdilMockExamRecord) async
}

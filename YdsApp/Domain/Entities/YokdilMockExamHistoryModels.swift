import Foundation

/// Tamamlanmış bir YÖKDİL denemesinin kalıcı özeti (soru içeriği saklanmaz; yalnızca puan izleri).
public struct YokdilMockExamRecord: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let completedAt: Date
    public let format: YokdilMockExamFormat
    public let track: AcademicTrack
    public let projectedScore: Double
    public let targetScore: Double
    public let correctCount: Int
    public let wrongCount: Int
    public let blankCount: Int
    public let elapsedSeconds: Int
    public let weakestSectionId: String?
    /// Bölüm kimliği → 80 soruluk ölçekte kazanılan puan.
    public let sectionPoints: [String: Double]
    /// Denemede sorulan soruların kimlikleri: sonraki denemede önce çözülmemiş sorular gelsin diye.
    /// Eski kayıtlarda yoktur (nil).
    public let questionIds: [String]?

    public init(
        id: String = UUID().uuidString,
        completedAt: Date,
        format: YokdilMockExamFormat,
        track: AcademicTrack,
        projectedScore: Double,
        targetScore: Double,
        correctCount: Int,
        wrongCount: Int,
        blankCount: Int,
        elapsedSeconds: Int,
        weakestSectionId: String?,
        sectionPoints: [String: Double],
        questionIds: [String]? = nil
    ) {
        self.id = id
        self.completedAt = completedAt
        self.format = format
        self.track = track
        self.projectedScore = projectedScore
        self.targetScore = targetScore
        self.correctCount = correctCount
        self.wrongCount = wrongCount
        self.blankCount = blankCount
        self.elapsedSeconds = elapsedSeconds
        self.weakestSectionId = weakestSectionId
        self.sectionPoints = sectionPoints
        self.questionIds = questionIds
    }

    public init(
        result: YokdilMockExamResult,
        track: AcademicTrack,
        completedAt: Date,
        questionIds: [String] = [],
        id: String = UUID().uuidString
    ) {
        self.init(
            id: id,
            completedAt: completedAt,
            format: result.format,
            track: track,
            projectedScore: result.projectedScore,
            targetScore: result.targetScore,
            correctCount: result.correctCount,
            wrongCount: result.wrongCount,
            blankCount: result.blankCount,
            elapsedSeconds: result.elapsedSeconds,
            weakestSectionId: result.weakestSectionId,
            sectionPoints: Dictionary(uniqueKeysWithValues: result.sectionResults.map { ($0.sectionId, $0.projectedPoints) }),
            questionIds: questionIds
        )
    }
}

/// Deneme geçmişinden türetilen puan trendi (ilerleme her zaman tahmini sınav puanıyla ifade edilir).
public struct YokdilMockExamTrend: Equatable, Sendable {
    public let attemptCount: Int
    public let latestScore: Double
    public let bestScore: Double
    /// Son deneme ile bir önceki arasındaki fark (ilk denemede nil).
    public let deltaFromPrevious: Double?
    /// Son en fazla 3 denemenin ortalaması: tek denemedeki şans etkisini yumuşatır.
    public let rollingAverage: Double
    /// Son denemelerde en sık "öncelik" çıkan bölüm.
    public let recurringWeakSectionId: String?
    /// Kronolojik sırada son en fazla 8 denemenin puanı (mini grafik için).
    public let recentScores: [Double]

    public var deltaTextTr: String? {
        guard let delta = deltaFromPrevious else { return nil }
        let sign = delta >= 0 ? "+" : "−"
        return "\(sign)\(String(format: "%.2f", abs(delta))) puan"
    }
}

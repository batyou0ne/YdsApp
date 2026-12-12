import Foundation

/// YÖKDİL deneme formatları. Bölüm oranları gerçek kitapçıkla aynıdır; süre soru sayısıyla orantılıdır.
public enum YokdilMockExamFormat: String, Codable, CaseIterable, Equatable, Sendable {
    case quarter = "QUARTER"   // 20 soru · 45 dk
    case half = "HALF"         // 40 soru · 90 dk
    case full = "FULL"         // 80 soru · 180 dk

    public var questionCount: Int {
        switch self {
        case .quarter: return 20
        case .half: return 40
        case .full: return YokdilExamBlueprint.totalQuestions
        }
    }

    public var durationMinutes: Int {
        YokdilExamBlueprint.totalMinutes * questionCount / YokdilExamBlueprint.totalQuestions
    }

    public var titleTr: String {
        switch self {
        case .quarter: return "Çeyrek Deneme"
        case .half: return "Yarım Deneme"
        case .full: return "Tam YÖKDİL Denemesi"
        }
    }

    public var subtitleTr: String {
        "\(questionCount) soru · \(durationMinutes) dk · gerçek bölüm sırası"
    }

    /// Bölüm başına soru sayıları (en büyük kalan yöntemiyle; toplam = `questionCount`).
    public var sectionQuestionCounts: [String: Int] {
        let sections = YokdilExamBlueprint.sections
        let total = Double(YokdilExamBlueprint.totalQuestions)
        let exact = sections.map { Double($0.questionCount) * Double(questionCount) / total }
        var counts = exact.map { Int($0.rounded(.down)) }
        var remaining = questionCount - counts.reduce(0, +)
        let order = exact.enumerated()
            .sorted { ($0.element - $0.element.rounded(.down)) > ($1.element - $1.element.rounded(.down)) }
            .map(\.offset)
        var cursor = 0
        while remaining > 0 && !order.isEmpty {
            counts[order[cursor % order.count]] += 1
            remaining -= 1
            cursor += 1
        }
        return Dictionary(uniqueKeysWithValues: zip(sections.map(\.id), counts))
    }
}

/// Deneme kâğıdındaki tek bir soru (sınav numarası + bölüm)
public struct YokdilMockExamItem: Identifiable, Codable, Equatable, Sendable {
    public let number: Int
    public let sectionId: String
    public let question: SprintQuestion

    public var id: String { question.id }

    public init(number: Int, sectionId: String, question: SprintQuestion) {
        self.number = number
        self.sectionId = sectionId
        self.question = question
    }
}

/// Oluşturulmuş deneme kâğıdı
public struct YokdilMockExamPaper: Codable, Equatable, Sendable {
    public let format: YokdilMockExamFormat
    public let track: AcademicTrack
    public let items: [YokdilMockExamItem]
    /// Havuz yetersizse eksik kalan soru sayısı (UI uyarısı için)
    public let missingQuestionCount: Int

    public init(format: YokdilMockExamFormat, track: AcademicTrack, items: [YokdilMockExamItem], missingQuestionCount: Int) {
        self.format = format
        self.track = track
        self.items = items
        self.missingQuestionCount = missingQuestionCount
    }

    public var isComplete: Bool { missingQuestionCount == 0 }

    /// Gerçek soru sayısına göre orantılanmış süre (saniye)
    public var durationSeconds: Int {
        YokdilExamBlueprint.totalMinutes * 60 * items.count / YokdilExamBlueprint.totalQuestions
    }
}

/// Bölüm karnesi
public struct YokdilSectionResult: Identifiable, Codable, Equatable, Sendable {
    public let sectionId: String
    public let titleTr: String
    public let totalQuestions: Int
    public let correctCount: Int
    public let wrongCount: Int
    public let blankCount: Int
    /// Gerçek 80 soruluk sınavda bu bölümün maksimum puan payı
    public let examMaxPoints: Double
    /// Bu doğruluk oranıyla gerçek sınavda bu bölümden tahmini puan
    public let projectedPoints: Double

    public var id: String { sectionId }

    public init(
        sectionId: String,
        titleTr: String,
        totalQuestions: Int,
        correctCount: Int,
        wrongCount: Int,
        blankCount: Int,
        examMaxPoints: Double,
        projectedPoints: Double
    ) {
        self.sectionId = sectionId
        self.titleTr = titleTr
        self.totalQuestions = totalQuestions
        self.correctCount = correctCount
        self.wrongCount = wrongCount
        self.blankCount = blankCount
        self.examMaxPoints = examMaxPoints
        self.projectedPoints = projectedPoints
    }

    public var accuracyRatio: Double {
        totalQuestions > 0 ? Double(correctCount) / Double(totalQuestions) : 0
    }

    /// Bölümde kaybedilen tahmini puan (gerçek sınav ölçeğinde)
    public var lostPoints: Double {
        max(0, examMaxPoints - projectedPoints)
    }
}

/// Deneme sonucu
public struct YokdilMockExamResult: Codable, Equatable, Sendable {
    public let format: YokdilMockExamFormat
    public let totalQuestions: Int
    public let correctCount: Int
    public let wrongCount: Int
    public let blankCount: Int
    public let elapsedSeconds: Int
    /// 80 soruluk ölçeğe taşınmış tahmini YÖKDİL puanı (0.00–100.00, 0.25 adımlı)
    public let projectedScore: Double
    public let targetScore: Double
    public let sectionResults: [YokdilSectionResult]
    /// Boşları rastgele işaretleseydin beklenen ek puan (yanlış doğruyu götürmez → 1/5 şans)
    public let expectedBlankGuessGain: Double
    public let weakestSectionId: String?
    public let recommendationTr: String

    public init(
        format: YokdilMockExamFormat,
        totalQuestions: Int,
        correctCount: Int,
        wrongCount: Int,
        blankCount: Int,
        elapsedSeconds: Int,
        projectedScore: Double,
        targetScore: Double,
        sectionResults: [YokdilSectionResult],
        expectedBlankGuessGain: Double,
        weakestSectionId: String?,
        recommendationTr: String
    ) {
        self.format = format
        self.totalQuestions = totalQuestions
        self.correctCount = correctCount
        self.wrongCount = wrongCount
        self.blankCount = blankCount
        self.elapsedSeconds = elapsedSeconds
        self.projectedScore = projectedScore
        self.targetScore = targetScore
        self.sectionResults = sectionResults
        self.expectedBlankGuessGain = expectedBlankGuessGain
        self.weakestSectionId = weakestSectionId
        self.recommendationTr = recommendationTr
    }

    public var isTargetReached: Bool { projectedScore >= targetScore }

    public var scoreGapToTarget: Double { max(0, targetScore - projectedScore) }

    /// "Gerçek sınavda ~44/80 doğru" gibi gösterim için
    public var projectedCorrectOutOf80: Int {
        Int((projectedScore / YokdilExamBlueprint.pointsPerQuestion).rounded())
    }
}

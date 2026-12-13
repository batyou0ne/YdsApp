import Foundation

/// 60 saniyelik kelime yarışı sorusu: İngilizce kelime → doğru Türkçe anlam
public struct WordRaceQuestion: Equatable, Sendable {
    public let cardId: String
    public let headword: String
    public let options: [String]
    public let correctOption: String

    public init(cardId: String, headword: String, options: [String], correctOption: String) {
        self.cardId = cardId
        self.headword = headword
        self.options = options
        self.correctOption = correctOption
    }
}

/// Yarış sonucu. Yarış puan kazandırmaz (puan 3 boyut testinden gelir); yalnızca hız ve anlam refleksini ölçer.
public struct WordRaceResult: Equatable, Sendable {
    public let correctCount: Int
    public let wrongCount: Int
    public let missedCardIds: [String]

    public init(correctCount: Int, wrongCount: Int, missedCardIds: [String]) {
        self.correctCount = correctCount
        self.wrongCount = wrongCount
        self.missedCardIds = missedCardIds
    }

    public var accuracy: Double {
        let total = correctCount + wrongCount
        return total == 0 ? 0 : Double(correctCount) / Double(total)
    }

    public var summaryTr: String {
        "\(correctCount) doğru · \(wrongCount) yanlış · %\(Int((accuracy * 100).rounded())) isabet"
    }
}

/// Dilci'deki "60 saniye kelime yarışı" fikrinin deterministik Domain karşılığı
public struct WordRaceUseCase: Sendable {
    public static let durationSeconds = 60
    public static let optionCount = 4

    public init() {}

    /// `round` sırasına göre kartı ve şık sırasını deterministik seçer; aynı girdi her platformda aynı soruyu üretir.
    public func question(cards: [Vocab3DCard], round: Int) -> WordRaceQuestion? {
        let usable = cards.filter { !$0.academicMeaningTr.isEmpty }
        guard !usable.isEmpty else { return nil }
        // 7 ile adım atarak aynı kartın art arda gelmesini engelle
        let step = usable.count > 7 && usable.count % 7 != 0 ? 7 : 1
        let card = usable[(round * step) % usable.count]

        var distractors = card.meaningDistractorsTr.filter { $0 != card.academicMeaningTr }
        if distractors.count < Self.optionCount - 1 {
            let pool = usable.map(\.academicMeaningTr).filter { $0 != card.academicMeaningTr && !distractors.contains($0) }
            distractors += pool.prefix(Self.optionCount - 1 - distractors.count)
        }
        var options = Array(distractors.prefix(Self.optionCount - 1))
        let slot = (round * 3 + card.headword.count) % (options.count + 1)
        options.insert(card.academicMeaningTr, at: slot)
        return WordRaceQuestion(cardId: card.id, headword: card.headword, options: options, correctOption: card.academicMeaningTr)
    }

    public func result(answers: [(cardId: String, isCorrect: Bool)]) -> WordRaceResult {
        let correct = answers.filter(\.isCorrect).count
        var missed: [String] = []
        for answer in answers where !answer.isCorrect && !missed.contains(answer.cardId) {
            missed.append(answer.cardId)
        }
        return WordRaceResult(correctCount: correct, wrongCount: answers.count - correct, missedCardIds: missed)
    }
}

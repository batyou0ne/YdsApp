import Foundation

/// Çeviri sorusunun yönü (YÖKDİL 42–47 EN→TR, 48–53 TR→EN)
public enum TranslationDirection: String, Codable, Equatable, Sendable {
    case englishToTurkish = "EN_TR"
    case turkishToEnglish = "TR_EN"
}

public extension SprintQuestion {
    /// Çeviri yönü: soru kökü Türkçe ise TR→EN, değilse EN→TR. Çeviri dışı kategorilerde nil.
    var translationDirection: TranslationDirection? {
        guard category == .translation else { return nil }
        let turkishLetters = CharacterSet(charactersIn: "çğıöşüÇĞİÖŞÜ")
        return stemText.unicodeScalars.contains { turkishLetters.contains($0) }
            ? .turkishToEnglish
            : .englishToTurkish
    }

    /// Okuma sorularında aynı metne ait soruları gruplamak için metin anahtarı (ilk satır)
    /// Aynı metne bağlı sorular (okuma parçası veya 5 boşluklu cloze metni) için ortak anahtar:
    /// metnin ilk satırı (başlık). Tek başına duran sorularda nil.
    var readingPassageKey: String? {
        guard category == .readingComprehension || category == .clozeTest,
              stemText.contains("\n") else { return nil }
        return stemText.split(separator: "\n", maxSplits: 1).first.map(String.init)
    }
}

// MARK: - BuildYokdilMockExamUseCase

/// Gerçek YÖKDİL bölüm sırası ve oranlarıyla deneme kâğıdı oluşturur.
///
/// Seçim kuralları (deterministik):
/// 1. Her bölüm için `format.sectionQuestionCounts` kadar soru seçilir; bölüm içi kategoriler round-robin dağıtılır.
/// 2. Önce daha önce sorulmamış sorular; bunlar arasında kullanıcının alanı (track), sonra Genel Akademik, sonra diğer alanlar.
/// 3. Daha önce çözülmemiş sorular önceliklidir.
/// 4. Okuma bölümünde aynı metnin soruları ardışık tutulur (gerçek sınavdaki gibi).
/// 5. Çeviri bölümleri yöne göre ayrılır; o yönde soru yoksa diğer yönden tamamlanır.
public struct BuildYokdilMockExamUseCase: Sendable {
    public init() {}

    public func execute(
        pool: [SprintQuestion],
        format: YokdilMockExamFormat,
        track: AcademicTrack,
        solvedQuestionIds: Set<String> = []
    ) -> YokdilMockExamPaper {
        let counts = format.sectionQuestionCounts
        var usedIds = Set<String>()
        var items: [YokdilMockExamItem] = []
        var missing = 0

        for section in YokdilExamBlueprint.sections {
            let need = counts[section.id] ?? 0
            guard need > 0 else { continue }

            let sectionCategories = section.categoryCounts.map(\.category)
            var candidates = pool.filter { sectionCategories.contains($0.category) && !usedIds.contains($0.id) }

            if let direction = Self.translationDirection(forSectionId: section.id) {
                let preferred = candidates.filter { $0.translationDirection == direction }
                let others = candidates.filter { $0.translationDirection != direction }
                candidates = rank(preferred, track: track, solved: solvedQuestionIds)
                    + rank(others, track: track, solved: solvedQuestionIds)
            } else {
                candidates = rank(candidates, track: track, solved: solvedQuestionIds)
            }

            let picked: [SprintQuestion]
            if section.id == "reading" {
                picked = pickReading(from: candidates, need: need)
            } else if section.id == "cloze" {
                picked = pickPassageGroups(from: candidates, need: need, orderByDifficulty: false)
            } else {
                picked = roundRobin(candidates, categories: sectionCategories, need: need)
            }

            for question in picked {
                usedIds.insert(question.id)
                items.append(YokdilMockExamItem(number: items.count + 1, sectionId: section.id, question: question))
            }
            missing += max(0, need - picked.count)
        }

        return YokdilMockExamPaper(format: format, track: track, items: items, missingQuestionCount: missing)
    }

    static func translationDirection(forSectionId id: String) -> TranslationDirection? {
        switch id {
        case "translation-en-tr": return .englishToTurkish
        case "translation-tr-en": return .turkishToEnglish
        default: return nil
        }
    }

    private func rank(_ questions: [SprintQuestion], track: AcademicTrack, solved: Set<String>) -> [SprintQuestion] {
        func trackRank(_ q: SprintQuestion) -> Int {
            if q.track == track { return 0 }
            if q.track == .generalAcademic { return 1 }
            return 2
        }
        return questions.enumerated().sorted { lhs, rhs in
            // Önce görülmemiş sorular (tekrar eden soru puanı şişirir), sonra kullanıcının alanı.
            let l = (solved.contains(lhs.element.id) ? 1 : 0, trackRank(lhs.element), lhs.offset)
            let r = (solved.contains(rhs.element.id) ? 1 : 0, trackRank(rhs.element), rhs.offset)
            return l < r
        }.map(\.element)
    }

    private func roundRobin(_ ranked: [SprintQuestion], categories: [QuestionCategory], need: Int) -> [SprintQuestion] {
        var buckets = categories.map { category in ranked.filter { $0.category == category } }
        var result: [SprintQuestion] = []
        var progressed = true
        while result.count < need && progressed {
            progressed = false
            for index in buckets.indices where result.count < need && !buckets[index].isEmpty {
                result.append(buckets[index].removeFirst())
                progressed = true
            }
        }
        return result
    }

    /// Okuma: metin gruplarını sıralı al; grup bütünlüğünü korurken `need` sınırını aşma.
    private func pickReading(from ranked: [SprintQuestion], need: Int) -> [SprintQuestion] {
        pickPassageGroups(from: ranked, need: need, orderByDifficulty: true)
    }

    /// Metin gruplarını bütün halinde seçer. Cloze'da boşluk sırası (seed sırası) korunur;
    /// okumada sorular kolaydan zora dizilir.
    private func pickPassageGroups(from ranked: [SprintQuestion], need: Int, orderByDifficulty: Bool) -> [SprintQuestion] {
        var groupOrder: [String] = []
        var groups: [String: [SprintQuestion]] = [:]
        for question in ranked {
            let key = question.readingPassageKey ?? question.id
            if groups[key] == nil { groupOrder.append(key) }
            groups[key, default: []].append(question)
        }
        if !orderByDifficulty {
            // Cloze: gerçek sınavdaki gibi önce 5 boşluklu metinler, sonra tek boşluklu yedekler.
            // Sıralama kararlıdır; alan önceliği (rank) korunur.
            let passages = groupOrder.filter { (groups[$0]?.count ?? 0) > 1 }
            let singles = groupOrder.filter { (groups[$0]?.count ?? 0) <= 1 }
            groupOrder = passages + singles
        }
        var result: [SprintQuestion] = []
        for key in groupOrder where result.count < need {
            let group = groups[key] ?? []
            // Metin sorularını zorluk sırasına koy (kolay → zor), sınavdaki gibi
            let ordered = orderByDifficulty ? group.sorted { $0.irtDifficulty < $1.irtDifficulty } : group
            result.append(contentsOf: ordered.prefix(need - result.count))
        }
        return result
    }
}

// MARK: - EvaluateYokdilMockExamUseCase

/// Denemeyi değerlendirir: doğru/yanlış/boş, bölüm karnesi, 80 soruluk ölçeğe taşınmış tahmini puan.
/// YÖKDİL'de yanlış doğruyu götürmez; boş bırakılan her soru için 1/5 olasılıkla kazanılabilecek puan raporlanır.
public struct EvaluateYokdilMockExamUseCase: Sendable {
    public static let optionCount = 5

    public init() {}

    public func execute(
        paper: YokdilMockExamPaper,
        answers: [String: String],
        elapsedSeconds: Int,
        targetScore: Double
    ) -> YokdilMockExamResult {
        var correct = 0, wrong = 0, blank = 0
        var sectionStats: [String: (total: Int, correct: Int, wrong: Int, blank: Int)] = [:]

        for item in paper.items {
            let answer = answers[item.question.id]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            var stats = sectionStats[item.sectionId] ?? (0, 0, 0, 0)
            stats.total += 1
            if answer.isEmpty {
                blank += 1; stats.blank += 1
            } else if answer == item.question.correctOptionId {
                correct += 1; stats.correct += 1
            } else {
                wrong += 1; stats.wrong += 1
            }
            sectionStats[item.sectionId] = stats
        }

        // Bölüm karnesi: her bölümün doğruluk oranı, gerçek sınavdaki puan payına uygulanır.
        let sectionResults: [YokdilSectionResult] = YokdilExamBlueprint.sections.compactMap { section in
            guard let stats = sectionStats[section.id], stats.total > 0 else { return nil }
            let accuracy = Double(stats.correct) / Double(stats.total)
            return YokdilSectionResult(
                sectionId: section.id,
                titleTr: section.titleTr,
                totalQuestions: stats.total,
                correctCount: stats.correct,
                wrongCount: stats.wrong,
                blankCount: stats.blank,
                examMaxPoints: section.maxScorePoints,
                projectedPoints: Self.roundToHundredths(accuracy * section.maxScorePoints)
            )
        }

        // Tahmini puan: denemede yer alan bölümlerin ağırlıklı doğruluğu (eksik bölümler genel doğrulukla tamamlanır).
        let total = paper.items.count
        let overallAccuracy = total > 0 ? Double(correct) / Double(total) : 0
        let coveredIds = Set(sectionResults.map(\.sectionId))
        let uncoveredMax = YokdilExamBlueprint.sections
            .filter { !coveredIds.contains($0.id) }
            .reduce(0.0) { $0 + $1.maxScorePoints }
        let rawProjected = sectionResults.reduce(0.0) { $0 + $1.projectedPoints } + overallAccuracy * uncoveredMax
        let projected = total > 0 ? Self.roundToQuarter(min(max(rawProjected, 0), 100)) : 0

        // Boş bırakılanlarda beklenen kayıp: her boş 1/5 şansla doğru olurdu → 80'lik ölçekte puan karşılığı
        let pointsPerItem = total > 0 ? 100.0 / Double(total) : 0
        let blankGain = Self.roundToHundredths(Double(blank) * pointsPerItem / Double(Self.optionCount))

        let weakest = sectionResults
            .filter { $0.totalQuestions > 0 }
            .max { $0.lostPoints < $1.lostPoints }

        return YokdilMockExamResult(
            format: paper.format,
            totalQuestions: total,
            correctCount: correct,
            wrongCount: wrong,
            blankCount: blank,
            elapsedSeconds: elapsedSeconds,
            projectedScore: projected,
            targetScore: targetScore,
            sectionResults: sectionResults,
            expectedBlankGuessGain: blankGain,
            weakestSectionId: weakest?.sectionId,
            recommendationTr: recommendation(projected: projected, target: targetScore, blank: blank, blankGain: blankGain, weakest: weakest)
        )
    }

    private func recommendation(
        projected: Double,
        target: Double,
        blank: Int,
        blankGain: Double,
        weakest: YokdilSectionResult?
    ) -> String {
        var parts: [String] = []
        if projected >= target {
            parts.append(String(format: "Hedefin %.2f; bu denemeyle %.2f puan bandındasın. Hedefi korumak için haftada bir tam deneme yeterli.", target, projected))
        } else {
            let needCorrect = YokdilExamBlueprint.requiredCorrectCount(forTargetScore: target)
            parts.append(String(format: "Hedefe %.2f puan var: gerçek sınavda en az %d/80 doğru gerekiyor.", target - projected, needCorrect))
        }
        if let weakest, weakest.lostPoints > 0 {
            parts.append(String(format: "En çok puan kaybettiğin bölüm: %@ (−%.2f puan). Önümüzdeki hafta önceliğin bu bölüm.", weakest.titleTr, weakest.lostPoints))
        }
        if blank > 0 {
            parts.append(String(format: "%d soruyu boş bıraktın. YÖKDİL'de yanlış doğruyu götürmez: rastgele işaretlemek bile ortalama +%.2f puan demekti. Asla boş bırakma!", blank, blankGain))
        }
        return parts.joined(separator: " ")
    }

    static func roundToQuarter(_ value: Double) -> Double {
        (value * 4).rounded() / 4
    }

    static func roundToHundredths(_ value: Double) -> Double {
        (value * 100).rounded() / 100
    }
}

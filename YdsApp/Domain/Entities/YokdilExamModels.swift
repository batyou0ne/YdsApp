import Foundation

/// YÖKDİL kitapçığındaki bir bölüm (soru aralığı + önerilen süre bütçesi).
public struct YokdilExamSection: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let titleTr: String
    /// Sınav kitapçığındaki ilk soru numarası (1 tabanlı)
    public let firstQuestionNumber: Int
    public let questionCount: Int
    /// Bölümü oluşturan kategoriler ve her birinin bu bölümdeki soru sayısı
    public let categoryCounts: [CategoryCount]
    /// 180 dakikalık sınavda önerilen süre (dakika)
    public let recommendedMinutes: Int
    public let strategyTipTr: String

    public struct CategoryCount: Codable, Equatable, Sendable {
        public let category: QuestionCategory
        public let count: Int

        public init(_ category: QuestionCategory, _ count: Int) {
            self.category = category
            self.count = count
        }
    }

    public init(
        id: String,
        titleTr: String,
        firstQuestionNumber: Int,
        categoryCounts: [CategoryCount],
        recommendedMinutes: Int,
        strategyTipTr: String
    ) {
        self.id = id
        self.titleTr = titleTr
        self.firstQuestionNumber = firstQuestionNumber
        self.categoryCounts = categoryCounts
        self.questionCount = categoryCounts.reduce(0) { $0 + $1.count }
        self.recommendedMinutes = recommendedMinutes
        self.strategyTipTr = strategyTipTr
    }

    public var lastQuestionNumber: Int {
        firstQuestionNumber + questionCount - 1
    }

    /// "1–20" biçiminde soru aralığı
    public var questionRangeTr: String {
        "\(firstQuestionNumber)–\(lastQuestionNumber)"
    }

    public var maxScorePoints: Double {
        Double(questionCount) * YokdilExamBlueprint.pointsPerQuestion
    }
}

/// Gerçek YÖKDİL kitapçık planı: 80 soru, 180 dakika, her doğru 1.25 puan, yanlış doğruyu götürmez.
public enum YokdilExamBlueprint {
    public static let totalQuestions = 80
    public static let totalMinutes = 180
    public static let pointsPerQuestion = 1.25
    /// YÖKDİL'de yanlış cevap doğruyu götürmez → boş bırakmak her zaman beklenen puan kaybıdır.
    public static let hasNegativeMarking = false
    /// Bölüm bütçeleri dışında son kontrol ve boşları rastgele işaretlemek için ayrılan süre (dakika)
    public static let reviewBufferMinutes = 10

    public static let sections: [YokdilExamSection] = [
        YokdilExamSection(
            id: "gap-fill",
            titleTr: "Cümlede boşluk (kelime ve dilbilgisi)",
            firstQuestionNumber: 1,
            categoryCounts: [.init(.academicVocab, 6), .init(.conjunction, 5), .init(.preposition, 4), .init(.reductionAndTense, 5)],
            recommendedMinutes: 20,
            strategyTipTr: "Soru başına ~1 dk. Bilmediğin kelimede takılma; boşluğun önü-arkasındaki edat ve zaman ipucuyla ele, işaretle, geç."
        ),
        YokdilExamSection(
            id: "cloze",
            titleTr: "Cloze test",
            firstQuestionNumber: 21,
            categoryCounts: [.init(.clozeTest, 10)],
            recommendedMinutes: 15,
            strategyTipTr: "Önce paragrafın tamamını hızla oku; zaman uyumu ve bağlaç kutbunu (+/-) paragraf bütününden belirle."
        ),
        YokdilExamSection(
            id: "sentence-completion",
            titleTr: "Cümle tamamlama",
            firstQuestionNumber: 31,
            categoryCounts: [.init(.sentenceCompletion, 11)],
            recommendedMinutes: 20,
            strategyTipTr: "Önce şıklardaki bağlaçlara ve zamanlara bak; verilen yarımla dilbilgisel uyumsuzları (tense, özne-zamir) anlam okumadan ele."
        ),
        YokdilExamSection(
            id: "translation-en-tr",
            titleTr: "İngilizce → Türkçe çeviri",
            firstQuestionNumber: 42,
            categoryCounts: [.init(.translation, 6)],
            recommendedMinutes: 12,
            strategyTipTr: "Tüm cümleyi çevirme: ana yüklemi ve bağlacı bul, şıklarda yüklemi/bağlacı bozanları ele."
        ),
        YokdilExamSection(
            id: "translation-tr-en",
            titleTr: "Türkçe → İngilizce çeviri",
            firstQuestionNumber: 48,
            categoryCounts: [.init(.translation, 6)],
            recommendedMinutes: 13,
            strategyTipTr: "Türkçe cümlenin sonundaki yüklemden başla; edilgen/etken, zaman ve 'rağmen/için' bağlaçlarını şıklarda kontrol et."
        ),
        YokdilExamSection(
            id: "paragraph-completion",
            titleTr: "Paragraf tamamlama",
            firstQuestionNumber: 54,
            categoryCounts: [.init(.paragraphCompletion, 6)],
            recommendedMinutes: 15,
            strategyTipTr: "Boşluğun hemen SONRASINDAKİ cümleyi oku: 'This/Such/However/For example' boşluğun görevini söyler."
        ),
        YokdilExamSection(
            id: "irrelevant-sentence",
            titleTr: "Anlam bütünlüğünü bozan cümle",
            firstQuestionNumber: 60,
            categoryCounts: [.init(.irrelevantSentence, 6)],
            recommendedMinutes: 15,
            strategyTipTr: "Zamir zincirini (this, these, such, they) takip et; zinciri kıran ve konuyu kaydıran cümleyi işaretle."
        ),
        YokdilExamSection(
            id: "reading",
            titleTr: "Okuma parçaları",
            firstQuestionNumber: 66,
            categoryCounts: [.init(.readingComprehension, 15)],
            recommendedMinutes: 60,
            strategyTipTr: "Önce soru kökünü oku, sonra metinde anahtar kelimeyi tara. 'only, always, never' gibi aşırı ifadeli şıklar genelde çeldiricidir."
        )
    ]

    /// Sınav numarasına (1...80) göre bölüm
    public static func section(forQuestionNumber number: Int) -> YokdilExamSection? {
        sections.first { number >= $0.firstQuestionNumber && number <= $0.lastQuestionNumber }
    }

    /// Doğru sayısından YÖKDİL puanı (0.00–100.00)
    public static func score(forCorrectCount correct: Int) -> Double {
        Double(min(max(correct, 0), totalQuestions)) * pointsPerQuestion
    }

    /// Hedef puana ulaşmak için gereken minimum doğru sayısı
    public static func requiredCorrectCount(forTargetScore target: Double) -> Int {
        let raw = Int((min(max(target, 0), 100) / pointsPerQuestion).rounded(.up))
        return min(raw, totalQuestions)
    }
}

/// YÖKDİL'e girme amaçları ve yaygın hedef puan ön ayarları (kurum yönetmeliklerine göre değişebilir).
public enum YokdilGoal: String, Codable, CaseIterable, Equatable, Sendable {
    case masters = "MASTERS"
    case doctorate = "DOCTORATE"
    case associateProfessor = "ASSOCIATE_PROFESSOR"
    case academicStaff = "ACADEMIC_STAFF"
    case languageAllowance = "LANGUAGE_ALLOWANCE"

    public var titleTr: String {
        switch self {
        case .masters: return "Yüksek lisans başvurusu"
        case .doctorate: return "Doktora başvurusu"
        case .associateProfessor: return "Doçentlik başvurusu"
        case .academicStaff: return "Akademik kadro (Arş. Gör., Öğr. Gör.)"
        case .languageAllowance: return "Yabancı dil tazminatı"
        }
    }

    /// Yaygın kullanılan ön ayar hedef puanı. Kullanıcı kendi kurumunun eşiğine göre değiştirebilir.
    public var suggestedTargetScore: Double {
        switch self {
        case .masters: return 55.0
        case .doctorate: return 55.0
        case .associateProfessor: return 55.0
        case .academicStaff: return 65.0
        case .languageAllowance: return 70.0
        }
    }

    public var disclaimerTr: String {
        "Eşik puanlar kurum ve yönetmeliğe göre değişir; başvuracağın kurumun güncel ilanını kontrol et."
    }
}

/// Alan bazlı tek bir e-YÖKDİL / YÖKDİL oturumu
public struct YokdilExamSession: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let track: AcademicTrack
    public let titleTr: String
    public let examDate: Date
    public let isElectronic: Bool

    public init(id: String, track: AcademicTrack, titleTr: String, examDate: Date, isElectronic: Bool) {
        self.id = id
        self.track = track
        self.titleTr = titleTr
        self.examDate = examDate
        self.isElectronic = isElectronic
    }
}

/// Alan kitapçıklarının konu kapsamı (içerik üretimi ve onboarding açıklamaları için)
public extension AcademicTrack {
    /// YÖKDİL'de seçilebilen alanlar (Genel Akademik YÖKDİL'de bir kitapçık değildir)
    static var yokdilTracks: [AcademicTrack] {
        [.naturalSciences, .healthSciences, .socialSciences]
    }

    var yokdilTopicsTr: [String] {
        switch self {
        case .naturalSciences:
            return ["Fizik & Astronomi", "Kimya & Malzeme", "Biyoloji & Ekoloji", "Matematik & Veri", "Mühendislik", "Teknoloji ve yapay zekâ", "Çevre & Enerji"]
        case .healthSciences:
            return ["Anatomi & Fizyoloji", "Hastalık & Tedavi", "Farmakoloji", "Beslenme", "Halk sağlığı", "Psikoloji", "Tıbbi araştırma"]
        case .socialSciences:
            return ["Tarih", "Sosyoloji", "Psikoloji", "Eğitim", "Ekonomi", "Siyaset bilimi", "Sanat & Kültür"]
        case .generalAcademic:
            return ["Disiplinlerarası akademik metinler"]
        }
    }
}

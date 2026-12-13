import Foundation

/// YÖKDİL'e özel Paragraf Tamamlama (54–59) ve Okuma Parçası (66–80) soruları.
/// Fen / Sağlık / Sosyal alan kitapçıklarına göre ayrılmıştır.
/// PEDAGOJİK KURAL: Her şıkta tam `DistractorExplanation` vardır; `winningRuleTr` sınavda tekrar kullanılabilir kuraldır.
public enum YokdilReadingSeedData {
    public static let allQuestions: [SprintQuestion] =
        paragraphCompletionDiagnostic +
        paragraphCompletionPractice +
        readingComprehensionQuestions

    // MARK: - Builder

    typealias Opt = (text: String, praise: String, trap: String)
    typealias Clue = (text: String, type: ClueHighlightType, note: String)

    static func make(
        _ id: String,
        _ category: QuestionCategory,
        _ track: AcademicTrack,
        _ band: QuestionDifficultyBand,
        irt: Double,
        diagnostic: Bool,
        time: Int? = nil,
        stem: String,
        clues: [Clue],
        rule: String,
        tag: String,
        correct: String,
        _ opts: [Opt]
    ) -> SprintQuestion {
        let letters = ["A", "B", "C", "D", "E"]
        let prefix = diagnostic ? SprintQuestionAdaptivePoolSeedData.idPrefix : "yk-"
        let defaultTime: Int
        switch category {
        case .readingComprehension: defaultTime = 120
        case .paragraphCompletion: defaultTime = 90
        default: defaultTime = 60
        }
        return SprintQuestion(
            id: "\(prefix)\(id)",
            category: category,
            sprintMode: diagnostic ? .diagnosticMiniTest : practiceMode(for: category),
            track: track,
            isDiagnosticOnboarding: diagnostic,
            difficultyBand: band,
            irtDifficulty: irt,
            timeLimitSeconds: time ?? defaultTime,
            stemText: stem,
            highlightedClues: clues.enumerated().map { index, clue in
                ClueSpan(
                    id: "\(prefix)\(id)-c\(index + 1)",
                    matchedSubstring: clue.text,
                    clueType: clue.type,
                    explanationTr: clue.note
                )
            },
            options: opts.enumerated().map { index, opt in
                QuestionOption(
                    id: letters[index],
                    text: opt.text,
                    distractorCoachFeedback: DistractorExplanation(
                        praiseTextTr: opt.praise,
                        trapReasonTr: opt.trap,
                        winningRuleTr: rule,
                        grammarRuleTag: tag
                    )
                )
            },
            correctOptionId: correct
        )
    }

    /// Kategoriye göre pratik modu: soru, ilgili Mikro-Sprint modunda da çıkar.
    static func practiceMode(for category: QuestionCategory) -> MicroSprintMode {
        switch category {
        case .translation: return .translation10SecHunt
        case .clozeTest, .sentenceCompletion: return .clozeAndDialogueSprint
        case .irrelevantSentence: return .irrelevantSentenceDetective
        case .conjunction: return .conjunctionPolarityRadar
        default: return .readingAndParagraphLab
        }
    }

    // MARK: - 1. Paragraf Tamamlama — Adaptif Teşhis (2 × EASY / MEDIUM / HARD)

    public static let paragraphCompletionDiagnostic: [SprintQuestion] = [
        make("pc-e1", .paragraphCompletion, .healthSciences, .easy, irt: -1.1, diagnostic: true,
             stem: "Regular physical activity offers numerous benefits for cardiovascular health. It strengthens the heart muscle and helps to lower blood pressure. ____ As a result, people who exercise regularly have a significantly lower risk of heart attack and stroke.",
             clues: [("As a result", .conjunction, "Boşluktan sonra SONUÇ geliyor: boşluk, kalp krizi riskini düşüren bir FAYDA daha söylemeli.")],
             rule: "Paragraf tamamlamada boşluğun hemen ardından gelen bağlaç (As a result, However, For example) boşluğun görevini söyler: önce SONRAKİ cümleyi oku.",
             tag: "PARAGRAPH_NEXT_SENTENCE_LINK", correct: "C", [
                ("However, many people find it difficult to exercise every day.", "Konuyla ilgili bir cümle seçtin.", "'However' zorluk anlatır; ardından gelen 'As a result ... lower risk' sonucuna bağlanamaz."),
                ("Heart disease was first described by ancient physicians.", "Kalp hastalığı kelimesini yakaladın.", "Tarihsel bilgi akışı koparır; fayda zinciri bölünür."),
                ("In addition, it improves cholesterol levels by raising 'good' HDL cholesterol.", "Ek fayda zincirini sürdürdün.", "'In addition' ile üçüncü faydayı ekledin; 'As a result' bu faydaların toplam sonucunu bağlıyor."),
                ("Some sports, such as boxing, can cause serious injuries.", "Spor kelimesine odaklandın.", "Olumsuz yön, sonraki olumlu sonuçla çelişir."),
                ("Therefore, doctors rarely recommend exercise to their patients.", "Bir sonuç bağlacı seçtin.", "Anlamı tersine çeviriyor; paragraf egzersizin faydasını savunuyor.")
             ]),
        make("pc-e2", .paragraphCompletion, .socialSciences, .easy, irt: -0.9, diagnostic: true,
             stem: "In many traditional societies, older people held a respected position within the family. ____ Today, however, rapid urbanisation and smaller household sizes have weakened this role, and many elderly people live alone.",
             clues: [("Today, however", .conjunction, "Sonraki cümle GEÇMİŞ ile BUGÜNÜ zıtlaştırıyor: boşluk geçmişteki saygın rolü desteklemeli.")],
             rule: "'Today, however' gibi zaman + zıtlık ifadesi, boşluğun geçmiş durumu destekleyen bir cümle olduğunu gösterir.",
             tag: "PARAGRAPH_PAST_PRESENT_CONTRAST", correct: "A", [
                ("Their experience was valued, and they often made important decisions for the household.", "Geçmişteki saygın rolü genişlettin.", "Bu cümle 'Today, however' zıtlığına zemin hazırlıyor."),
                ("Many young people today prefer to live in large cities.", "Kentleşme fikrini yakaladın.", "Bugüne ait bilgi, 'Today, however' cümlesinden ÖNCE gelirse zıtlık çöker."),
                ("Elderly people are now more isolated than ever before.", "Yalnızlık temasını gördün.", "Bu, sonraki cümlenin söyleyeceği sonucu erkenden verir; tekrar olur."),
                ("Urbanisation is mainly caused by industrial growth.", "Kentleşmeye odaklandın.", "Neden-sonuç detayı yaşlıların rolü konusundan sapar."),
                ("Families in modern societies have fewer children.", "Küçük aile fikrini yakaladın.", "Bugünü anlatıyor; geçmiş-bugün zıtlığı bozulur.")
             ]),
        make("pc-m1", .paragraphCompletion, .naturalSciences, .medium, irt: 0.0, diagnostic: true,
             stem: "Lithium-ion batteries power most of today's portable electronics and electric vehicles. ____ Researchers are therefore exploring alternatives such as sodium-ion and solid-state batteries, which could rely on more abundant materials and offer improved safety.",
             clues: [("therefore exploring alternatives", .conjunction, "Sonraki cümle 'bu yüzden alternatif arıyorlar' diyor: boşlukta lityum-iyonun bir SORUNU olmalı.")],
             rule: "Sonraki cümlede 'therefore' varsa boşluk NEDEN'dir: alternatif arayışını tetikleyen problemi içeren şıkkı seç.",
             tag: "PARAGRAPH_PROBLEM_SOLUTION", correct: "D", [
                ("They have a high energy density and a long cycle life.", "Teknik özelliği doğru okudun.", "Yalnızca avantaj sayıyor; 'therefore alternatives' için gerekçe olmaz."),
                ("The first commercial lithium-ion battery was released in 1991.", "Tarihsel bilgiyi değerlendirdin.", "Tarih, alternatif arayışını açıklamaz."),
                ("Electric vehicles are becoming increasingly popular worldwide.", "Elektrikli araç kelimesini yakaladın.", "Popülerlik bir sorun değil; 'therefore' bağı kurulamaz."),
                ("However, lithium is relatively scarce, and these batteries can overheat and catch fire.", "Problem-çözüm zincirini kurdun.", "Kıtlık ve güvenlik sorunu, 'more abundant materials' ve 'improved safety' ifadeleriyle birebir eşleşiyor."),
                ("Sodium is found in common table salt.", "Sodyum bağlantısını gördün.", "Çözüme ait detay; önce problem gelmeli.")
             ]),
        make("pc-m2", .paragraphCompletion, .healthSciences, .medium, irt: 0.2, diagnostic: true,
             stem: "Antibiotic resistance is one of the most serious threats to global public health. It occurs when bacteria evolve mechanisms that allow them to survive drugs designed to kill them. ____ For instance, using antibiotics to treat viral infections such as the common cold gives bacteria unnecessary opportunities to adapt.",
             clues: [("For instance", .conjunction, "Sonraki cümle bir ÖRNEK: boşluk, 'gereksiz antibiyotik kullanımı'nı genel olarak söyleyen bir cümle olmalı.")],
             rule: "'For instance / For example' ile başlayan cümleden önce, o örneğin GENEL ifadesi gelir. Örneği kapsayan genellemeyi seç.",
             tag: "PARAGRAPH_GENERAL_TO_EXAMPLE", correct: "B", [
                ("Viruses are much smaller than bacteria.", "Virüs-bakteri ayrımını yaptın.", "Genel kural değil; örnekteki 'yanlış kullanım' fikrini kapsamaz."),
                ("The misuse and overuse of antibiotics greatly accelerate this process.", "Genellemeden örneğe akışı yakaladın.", "Soğuk algınlığına antibiyotik vermek = 'misuse' kavramının örneği."),
                ("Penicillin was discovered by Alexander Fleming in 1928.", "Antibiyotik tarihini hatırladın.", "Tarih bilgisi örneğe bağlanmaz."),
                ("Some bacteria are beneficial for human digestion.", "Bakteri konusunu takip ettin.", "Faydalı bakteri, direnç ve yanlış kullanım konusundan sapar."),
                ("As a result, new antibiotics are developed every year.", "Sonuç bağlacı kurdun.", "Yanlış bilgi ve 'For instance' örneğiyle ilişkisiz.")
             ]),
        make("pc-h1", .paragraphCompletion, .socialSciences, .hard, irt: 1.1, diagnostic: true,
             stem: "Classical economic theory assumes that individuals make rational decisions that maximise their own utility. ____ Behavioural economists, by contrast, have documented systematic deviations from this ideal, showing that people are influenced by framing, loss aversion and social norms.",
             clues: [("by contrast", .conjunction, "Sonraki cümle klasik teoriyle zıtlaşıyor; boşluk klasik teorinin varsayımını açmalı, eleştirmemeli."),
                     ("this ideal", .pronounReference, "'this ideal' boşluktaki ideal karar vericiyi işaret ediyor.")],
             rule: "Sonraki cümlede 'this + isim' (this ideal) varsa, boşluk o ismin anlattığı kavramı tanımlamalıdır; zamirin göndergesini bul.",
             tag: "PARAGRAPH_PRONOUN_REFERENT", correct: "E", [
                ("Many economists now reject this assumption entirely.", "Eleştirel tonu sezdin.", "Eleştiriyi erken verip 'by contrast' zıtlığını boşa çıkarır."),
                ("Behavioural economics emerged in the late twentieth century.", "Davranışsal ekonomiyi tanıdın.", "Tarih bilgisi 'this ideal' göndergesi sağlamaz."),
                ("Loss aversion refers to the tendency to prefer avoiding losses to acquiring gains.", "Terimi doğru tanımladın.", "Sonraki cümlede geçen bir kavramı önceden açıklamak akışı ters çevirir."),
                ("Markets, therefore, always reach equilibrium quickly.", "Klasik teoriyle bağ kurdun.", "Konu bireysel karar; piyasa dengesi kapsam dışı ve 'this ideal' karşılıksız kalır."),
                ("According to this view, people carefully weigh all available information before choosing the best option.", "'this ideal' göndergesini kurdun.", "İdeal rasyonel karar vericiyi tanımlıyor; ardından gelen 'by contrast' sapmaları anlatıyor.")
             ]),
        make("pc-h2", .paragraphCompletion, .naturalSciences, .hard, irt: 1.3, diagnostic: true,
             stem: "Coral reefs occupy less than one percent of the ocean floor, yet they support roughly a quarter of all marine species. Rising sea temperatures cause corals to expel the symbiotic algae that provide them with nutrients, a process known as bleaching. ____ Unless global emissions are reduced substantially, scientists warn that most reefs could disappear by the end of the century.",
             clues: [("Unless global emissions are reduced", .conjunction, "Son cümle gelecek uyarısı: boşluk ağartmanın SONUCUNU / ciddiyetini vermeli."),
                     ("a process known as bleaching", .topicShift, "Boşluk 'bleaching' sürecini devam ettirmeli.")],
             rule: "Paragrafın son cümlesi bir uyarı/sonuç ise, boşluk önceki süreci o sonuca bağlayan köprü cümledir: süreç → sonucu → gelecek uyarısı.",
             tag: "PARAGRAPH_BRIDGE_PROCESS_OUTCOME", correct: "A", [
                ("If high temperatures persist, bleached corals starve and eventually die, leaving the reef ecosystem in collapse.", "Süreç → sonuç → uyarı köprüsünü kurdun.", "Ağartmanın ölümcül sonucu, 'most reefs could disappear' uyarısını doğrudan hazırlıyor."),
                ("Some coral species are brightly coloured, attracting tourists.", "Mercan kelimesini takip ettin.", "Turizm detayı ağartma sürecinden kopuyor."),
                ("The algae, however, can survive comfortably in warmer water.", "Alg bilgisine odaklandın.", "Belirsiz ve ilgisiz; uyarıya bağlanmıyor."),
                ("Coral reefs were first mapped in detail in the nineteenth century.", "Tarihsel bilgi denedin.", "Akış süreçten tarihe kayar."),
                ("Fortunately, bleaching has no lasting effect on coral health.", "Ağartmayı takip ettin.", "'Fortunately ... no lasting effect' sonraki uyarı cümlesiyle çelişir.")
             ])
    ]

    // MARK: - 2. Paragraf Tamamlama — Alan Pratiği (Fen / Sağlık / Sosyal × 2)

    public static let paragraphCompletionPractice: [SprintQuestion] = [
        make("pc-fen1", .paragraphCompletion, .naturalSciences, .medium, irt: 0.3, diagnostic: false,
             stem: "Machine learning models are increasingly used to support decisions in areas such as lending and hiring. ____ If the historical data reflect past discrimination, the model may simply learn and reproduce these unfair patterns.",
             clues: [("If the historical data reflect past discrimination", .conjunction, "Sonraki cümle 'veri' kaynaklı bir riski açıklıyor; boşluk modelin veriye bağımlılığını söylemeli.")],
             rule: "Sonraki cümle bir kavramı ('the historical data') belirli tanımlıkla (the) anıyorsa, o kavram boşlukta ilk kez tanıtılmış olmalıdır.",
             tag: "PARAGRAPH_DEFINITE_ARTICLE_INTRO", correct: "B", [
                ("Computers became widely available to the public in the 1980s.", "Teknoloji tarihini düşündün.", "'the historical data' ifadesi için bir tanıtım sağlamıyor."),
                ("However, these models learn from historical data, which are not always neutral.", "'the historical data' tanıtımını yakaladın.", "Veriyi ilk kez tanıtıp tarafsız olmadığını söylüyor; sonraki cümle bunu açıklıyor."),
                ("Many banks have closed their local branches in recent years.", "Banka/kredi bağlantısını kurdun.", "Şube kapanması model yanlılığıyla ilgisiz."),
                ("Machine learning is a branch of artificial intelligence.", "Doğru bir tanım seçtin.", "Tanım doğru ama veriye ve riske köprü kurmuyor."),
                ("As a result, these systems are always fairer than humans.", "Sonuç bağlacı kullandın.", "Mutlak iddia, sonraki risk cümlesiyle çelişir.")
             ]),
        make("pc-fen2", .paragraphCompletion, .naturalSciences, .hard, irt: 1.0, diagnostic: false,
             stem: "Gravitational waves are ripples in space-time produced by violent cosmic events such as the merger of two black holes. Although Einstein predicted their existence in 1916, he believed they would be too weak ever to be detected. ____ This historic observation opened an entirely new window onto the universe.",
             clues: [("This historic observation", .pronounReference, "'This historic observation' boşlukta anlatılan bir GÖZLEME işaret ediyor.")],
             rule: "Sonraki cümle 'This + isim' ile başlıyorsa boşluk tam olarak o ismi (burada bir gözlem/keşif) içermelidir.",
             tag: "PARAGRAPH_PRONOUN_REFERENT", correct: "D", [
                ("Black holes are regions where gravity is so strong that nothing can escape.", "Kara deliği doğru tanımladın.", "Bir gözlem anlatmıyor; 'This historic observation' karşılıksız kalır."),
                ("Einstein also made important contributions to quantum theory.", "Einstein'ı takip ettin.", "Konu kayar ve gözlem içermez."),
                ("Many physicists, therefore, abandoned the search for many years.", "Einstein'ın şüphesini devam ettirdin.", "Vazgeçmek bir 'tarihi gözlem' değildir."),
                ("Nearly a century later, in 2015, the LIGO detectors finally recorded such waves directly.", "'This historic observation' göndergesini kurdun.", "Einstein'ın şüphesinden ilk doğrudan tespite geçiş tam bir zıtlık-çözüm köprüsü."),
                ("Space-time is a four-dimensional concept.", "Kavramı açıklamaya çalıştın.", "Gözlem değil, tanım; akış kopuyor.")
             ]),
        make("pc-sag1", .paragraphCompletion, .healthSciences, .medium, irt: 0.1, diagnostic: false,
             stem: "Type 2 diabetes develops when the body becomes resistant to insulin or does not produce enough of it. ____ Consequently, public health campaigns emphasise maintaining a healthy weight, eating a balanced diet and staying physically active.",
             clues: [("Consequently, public health campaigns emphasise", .conjunction, "Sonraki cümle önleme yöntemleri veriyor: boşluk, hastalığın yaşam tarzıyla ilişkisini söylemeli.")],
             rule: "'Consequently' ile verilen öneriler, boşluktaki nedeni yansıtır: önerilen çözümlerle (kilo, beslenme, hareket) eşleşen nedeni seç.",
             tag: "PARAGRAPH_CAUSE_RECOMMENDATION", correct: "C", [
                ("Insulin was first used to treat patients in 1922.", "İnsülin tarihini hatırladın.", "Tarih bilgisi önleme kampanyalarını gerekçelendirmez."),
                ("Type 1 diabetes, on the other hand, usually appears in childhood.", "Tip 1 ile karşılaştırdın.", "Konu Tip 1'e kayar; 'Consequently' bağı kopar."),
                ("Research shows that obesity, poor diet and physical inactivity are major risk factors for the disease.", "Neden-öneri eşlemesini yaptın.", "Obezite-beslenme-hareketsizlik, kampanyadaki kilo-diyet-aktivite önerileriyle birebir örtüşüyor."),
                ("Diabetes can cause complications in the eyes and kidneys.", "Komplikasyonları bildin.", "Komplikasyon, yaşam tarzı önerilerinin nedeni olarak zayıf kalır."),
                ("Genetic factors cannot be changed by any intervention.", "Genetik etkeni düşündün.", "Değiştirilemeyen faktör, yaşam tarzı kampanyasını açıklamaz.")
             ]),
        make("pc-sag2", .paragraphCompletion, .healthSciences, .hard, irt: 0.9, diagnostic: false,
             stem: "Randomised controlled trials are considered the gold standard for evaluating new treatments. ____ In this way, any difference in outcomes can be attributed to the treatment itself rather than to pre-existing differences between the groups.",
             clues: [("In this way", .conjunction, "'In this way' boşluktaki YÖNTEMİ işaret ediyor: rastgele atama yöntemi anlatılmalı."),
                     ("pre-existing differences between the groups", .topicShift, "Boşluk 'groups' kavramını tanıtmalı.")],
             rule: "'In this way / By doing so' bir yöntemin sonucunu verir; boşluğa o yöntemi (nasıl yapıldığını) anlatan cümleyi koy.",
             tag: "PARAGRAPH_METHOD_RESULT", correct: "A", [
                ("Participants are randomly assigned either to a treatment group or to a control group.", "Yöntem → sonuç bağını kurdun.", "Rastgele atama, gruplar arası önceden var olan farkları dengeler; 'In this way' bunu işaret ediyor."),
                ("Such trials are often very expensive and time-consuming.", "Dezavantajı fark ettin.", "Maliyet bilgisi 'In this way' ile gelen sonucu açıklamaz."),
                ("Many patients refuse to take part in clinical research.", "Katılım sorununu düşündün.", "Yöntem değil; sonuçla bağ kurulamaz."),
                ("Observational studies, by contrast, cannot prove causation.", "Karşılaştırma yaptın.", "Konu başka çalışma tipine kayar ve 'groups' kavramı tanıtılmaz."),
                ("The first such trial tested streptomycin for tuberculosis in 1948.", "Tarih bilgisini hatırladın.", "Tarih, yöntemin işleyişini açıklamaz.")
             ]),
        make("pc-sos1", .paragraphCompletion, .socialSciences, .medium, irt: 0.2, diagnostic: false,
             stem: "The printing press, introduced in Europe in the fifteenth century, dramatically reduced the cost of producing books. ____ This wider access to texts, in turn, contributed to rising literacy rates and the rapid spread of new ideas during the Reformation.",
             clues: [("This wider access to texts", .pronounReference, "Boşluk kitaplara ERİŞİMİN arttığını söylemeli.")],
             rule: "Sonraki cümlenin öznesi bir özet ismi ise (This wider access), boşluk o özetin ayrıntısını vermelidir.",
             tag: "PARAGRAPH_SUMMARY_NOUN", correct: "D", [
                ("Johannes Gutenberg was born in Mainz around 1400.", "Gutenberg'i hatırladın.", "Biyografi 'wider access' ifadesine karşılık gelmez."),
                ("Before this, monks copied manuscripts by hand.", "Öncesini anlattın.", "Erişimin arttığını değil, eski durumu söylüyor; 'This wider access' göndergesi yok."),
                ("The Reformation began in Germany in 1517.", "Reformu bağladın.", "Sonraki cümlenin sonucunu erken veriyor."),
                ("As a result, books became affordable to a much larger proportion of the population.", "Özet isminin ayrıntısını verdin.", "Ucuzlayan kitap → daha geniş erişim; 'This wider access' tam olarak bunu özetliyor."),
                ("Many governments tried to censor printed materials.", "Sansür konusunu düşündün.", "Erişimi kısıtlayan bilgi, 'wider access' ile çelişir.")
             ]),
        make("pc-sos2", .paragraphCompletion, .socialSciences, .hard, irt: 1.1, diagnostic: false,
             stem: "Children who grow up bilingual must constantly select one language while suppressing the other. Some researchers argue that this continual practice strengthens executive functions such as attention and task switching. ____ Consequently, the so-called 'bilingual advantage' remains a matter of considerable debate.",
             clues: [("remains a matter of considerable debate", .conjunction, "Son cümle 'tartışmalı' diyor: boşluk, iddiaya karşı kanıt/şüphe getirmeli.")],
             rule: "Paragraf 'bir iddia → sonuç: tartışmalı' akışındaysa boşluk karşı görüşü sunar; iddiayı destekleyen şıklar sonuca bağlanmaz.",
             tag: "PARAGRAPH_CLAIM_COUNTERCLAIM", correct: "B", [
                ("Bilingual children also tend to have larger vocabularies overall.", "Olumlu bulgu ekledin.", "Destekleyici bilgi 'debate' sonucunu açıklamaz; üstelik genelde yanlış."),
                ("Other studies, however, have failed to replicate these findings in large samples.", "İddia-karşı iddia akışını kurdun.", "Tekrarlanamayan bulgular, 'bilingual advantage'ın tartışmalı olmasının nedeni."),
                ("Learning a second language is easier in early childhood.", "Dil edinimi bilgisini kullandın.", "Konu yönetici işlevlerden kritik döneme kayar."),
                ("Executive functions are controlled by the prefrontal cortex.", "Beyin bölgesini bildin.", "Tanımsal bilgi tartışmayı gerekçelendirmez."),
                ("Therefore, all children should be raised bilingually.", "Bir sonuç önerdin.", "Kesin öneri, 'tartışmalı' sonucuyla çelişir.")
             ])
    ]

    // MARK: - 3. Okuma Parçaları (her alan için 1 metin × 3 soru)

    static let fenPassage = """
    Passage — Urban Heat Islands
    Cities are often several degrees warmer than the surrounding countryside, a phenomenon known as the urban heat island effect. Dark surfaces such as asphalt and roofing absorb solar radiation during the day and release it slowly at night, while the scarcity of vegetation reduces the cooling provided by evaporation. Waste heat from vehicles, air conditioners and industry adds further to the problem. The consequences are not merely a matter of comfort: higher temperatures increase energy demand for cooling, worsen air quality and raise the risk of heat-related illness, particularly among the elderly. Mitigation strategies include planting trees, installing reflective 'cool roofs' and creating green corridors. Nevertheless, experts caution that such measures are most effective when they are integrated into long-term urban planning rather than applied piecemeal.
    """

    static let sagPassage = """
    Passage — The Gut Microbiome
    The human gut hosts trillions of microorganisms, collectively known as the gut microbiome. Once regarded simply as passengers, these microbes are now known to play an active role in digestion, vitamin synthesis and the training of the immune system. Disruptions to the microbiome, for instance after a course of broad-spectrum antibiotics, have been associated with conditions ranging from obesity to inflammatory bowel disease. However, much of the evidence comes from animal studies or from observational research in humans, which can reveal associations but not establish cause and effect. Researchers therefore stress that, although probiotic supplements are widely marketed, claims about their benefits often go well beyond what current data can support.
    """

    static let sosPassage = """
    Passage — Oral History
    Oral history is the collection and study of historical information through recorded interviews with people who witnessed past events. Its advocates argue that it gives a voice to groups who are often absent from official written records, such as workers, women and minority communities. Critics, on the other hand, point out that memory is selective and may be shaped by later experiences, so that interviews reveal as much about the present as about the past. Rather than dismissing oral sources for this reason, many historians now treat the very distortions of memory as valuable evidence of how communities make sense of their history. Oral testimony is therefore best used alongside documentary sources, each method compensating for the limitations of the other.
    """

    public static let readingComprehensionQuestions: [SprintQuestion] = [
        // Fen — Urban Heat Islands
        make("rc-fen-1", .readingComprehension, .naturalSciences, .easy, irt: -0.8, diagnostic: false,
             stem: fenPassage + "\n\nQuestion: According to the passage, one reason cities are warmer than rural areas is that ____.",
             clues: [("Dark surfaces such as asphalt and roofing absorb solar radiation", .mainVerb, "Detay sorusu: cevap metinde neredeyse aynen geçer; eş anlamlı ifadeyi ara.")],
             rule: "'According to the passage' detay sorusudur: metindeki cümleyi bul, eş anlamlısıyla (paraphrase) yazılmış şıkkı seç; metinde olmayan bilgiyi ele.",
             tag: "READING_DETAIL_PARAPHRASE", correct: "C", [
                ("cities receive more sunlight than the countryside", "Güneş ışığını fark ettin.", "Metin daha FAZLA ışık aldığını değil, koyu yüzeylerin ışığı EMDİĞİNİ söylüyor."),
                ("rural areas have more air conditioners", "Klima detayını hatırladın.", "Klimalar şehirdeki atık ısı kaynağı; köyle ilgili bilgi yok."),
                ("urban materials store heat during the day and release it at night", "Paraphrase'i yakaladın.", "'absorb ... release it slowly at night' = 'store heat ... release it at night'."),
                ("evaporation is stronger in cities", "Buharlaşmayı yakaladın.", "Tam tersi: bitki azlığı buharlaşmalı serinlemeyi AZALTIR."),
                ("cities are usually built at lower altitudes", "Mantıklı bir neden ürettin.", "Metinde yükseklikten hiç söz edilmiyor; dış bilgiye kapılma.")
             ]),
        make("rc-fen-2", .readingComprehension, .naturalSciences, .medium, irt: 0.2, diagnostic: false,
             stem: fenPassage + "\n\nQuestion: It is stated in the passage that the urban heat island effect ____.",
             clues: [("The consequences are not merely a matter of comfort", .topicShift, "Yazar etkinin konforun ötesinde ciddi sonuçları olduğunu vurguluyor.")],
             rule: "'It is stated' sorularında aşırı genelleme (always, only, completely) içeren şıklar genelde çeldiricidir; metnin ölçülü ifadesini koruyan şıkkı seç.",
             tag: "READING_STATED_FACT", correct: "B", [
                ("affects only people's comfort levels", "Konfor kelimesini gördün.", "'not merely a matter of comfort' tam tersini söylüyor; 'only' tuzağı."),
                ("can pose a health risk, especially to older people", "Ölçülü ifadeyi korudun.", "'raise the risk of heat-related illness, particularly among the elderly' ile birebir."),
                ("has been completely solved by cool roofs", "Çözüm önerisini hatırladın.", "Metin çözümleri önerir ama 'completely solved' demez."),
                ("reduces energy demand in summer", "Enerji talebini gördün.", "Metin enerji talebinin ARTTIĞINI söylüyor."),
                ("is caused mainly by industrial pollution", "Sanayiye odaklandın.", "Sanayi atık ısısı ek etken; 'mainly' metinde yok.")
             ]),
        make("rc-fen-3", .readingComprehension, .naturalSciences, .hard, irt: 1.0, diagnostic: false,
             stem: fenPassage + "\n\nQuestion: The author's main point in the last sentence is that mitigation measures ____.",
             clues: [("Nevertheless, experts caution", .conjunction, "'Nevertheless' önlemlerin sınırlılığını getiriyor."),
                     ("rather than applied piecemeal", .mainVerb, "'piecemeal' = parça parça, dağınık.")],
             rule: "Ana fikir/son cümle sorularında 'Nevertheless / However' sonrası yazarın asıl vurgusudur; 'rather than' yapısında tercih edilen taraf cevabı verir.",
             tag: "READING_AUTHOR_EMPHASIS", correct: "E", [
                ("are too expensive for most cities", "Uygulanabilirliği sorguladın.", "Metinde maliyetten söz edilmiyor."),
                ("should be avoided until more research is done", "Temkinli tonu sezdin.", "Yazar önlemlere karşı değil; nasıl uygulanacağına dair uyarıyor."),
                ("work best when applied in small, separate projects", "'piecemeal' kelimesini gördün.", "Ters anlam: 'rather than piecemeal' küçük dağınık projeleri REDDEDİYOR."),
                ("have no measurable effect on temperatures", "Şüpheci yorumu seçtin.", "Metin etkisiz demiyor; 'most effective when ...' etkili olduklarını kabul ediyor."),
                ("are most useful as part of comprehensive long-term planning", "'rather than' tercihini doğru okudun.", "'integrated into long-term urban planning' = 'part of comprehensive long-term planning'.")
             ]),

        // Sağlık — Gut Microbiome
        make("rc-sag-1", .readingComprehension, .healthSciences, .easy, irt: -0.7, diagnostic: false,
             stem: sagPassage + "\n\nQuestion: According to the passage, gut microbes ____.",
             clues: [("play an active role in digestion, vitamin synthesis and the training of the immune system", .mainVerb, "Detay: mikropların aktif görevleri sayılıyor.")],
             rule: "Detay sorularında metindeki listeyi bul ve listeden en az bir öğeyi doğru aktaran şıkkı seç; listede olmayanı ele.",
             tag: "READING_DETAIL_PARAPHRASE", correct: "A", [
                ("help the body produce certain vitamins", "Listeden doğru öğeyi aktardın.", "'vitamin synthesis' = 'help produce vitamins'."),
                ("are merely passive passengers in the gut", "'passengers' kelimesini gördün.", "'Once regarded' = eskiden öyle sanılıyordu; artık aktif oldukları biliniyor."),
                ("always cause inflammatory bowel disease", "Hastalık bağlantısını hatırladın.", "Metin 'associated with' der, 'always cause' demez."),
                ("are completely destroyed by probiotics", "Probiyotik ile ilişkilendirdin.", "Metinde böyle bir bilgi yok; antibiyotik ile karıştırma."),
                ("were discovered only recently", "Yenilik vurgusunu sezdin.", "Keşif tarihi değil, rollerinin yeni anlaşıldığı söyleniyor.")
             ]),
        make("rc-sag-2", .readingComprehension, .healthSciences, .medium, irt: 0.4, diagnostic: false,
             stem: sagPassage + "\n\nQuestion: The author mentions animal studies and observational research in order to ____.",
             clues: [("can reveal associations but not establish cause and effect", .conjunction, "Yazar kanıtın SINIRINI gösteriyor.")],
             rule: "'in order to / The author mentions X to ...' amaç sorusudur: X'in paragraftaki işlevini (destek, sınırlama, örnek, karşı görüş) belirle.",
             tag: "READING_AUTHOR_PURPOSE", correct: "D", [
                ("prove that the microbiome causes obesity", "Obezite bağlantısını hatırladın.", "Tam tersi: bu çalışmalar nedenselliği KANITLAYAMAZ."),
                ("praise the quality of recent research", "Araştırmalara değinildiğini gördün.", "Yazar övmüyor, sınırlılık vurguluyor."),
                ("recommend that people take probiotics", "Probiyotik önerisini düşündün.", "Yazar probiyotik iddialarına şüpheyle yaklaşıyor."),
                ("point out the limitations of the existing evidence", "Amacı doğru belirledin.", "'However ... associations but not cause and effect' = kanıtın sınırları."),
                ("explain how antibiotics work", "Antibiyotiği hatırladın.", "Antibiyotik yalnızca bir örnek; amaç sorusuyla ilgisiz.")
             ]),
        make("rc-sag-3", .readingComprehension, .healthSciences, .hard, irt: 1.1, diagnostic: false,
             stem: sagPassage + "\n\nQuestion: It can be inferred from the passage that the author's attitude towards probiotic supplements is one of ____.",
             clues: [("claims about their benefits often go well beyond what current data can support", .mainVerb, "Yazarın tutumu: abartılı iddialara şüphe.")],
             rule: "Tutum (attitude) sorularında yazarın kelime seçimine bak: 'go well beyond what data can support' = temkinli şüphe; aşırı uçları (hostility, enthusiasm) ele.",
             tag: "READING_AUTHOR_ATTITUDE", correct: "C", [
                ("enthusiastic support", "Pazarlama vurgusunu gördün.", "'widely marketed' yazarın değil pazarlamacıların tutumu."),
                ("complete indifference", "Nötr ton aradın.", "Yazar açıkça değerlendirme yapıyor; kayıtsız değil."),
                ("cautious scepticism", "Tutumu doğru tarttın.", "İddiaların verinin ötesine geçtiğini söylemek = temkinli şüphecilik."),
                ("open hostility", "Eleştiriyi sezdin.", "Aşırı uç: yazar düşmanca değil, kanıt temelli temkinli."),
                ("strong confidence", "Bilimsel tonu sezdin.", "Yazar güvenmiyor, tam tersine kanıt eksikliğini vurguluyor.")
             ]),

        // Sosyal — Oral History
        make("rc-sos-1", .readingComprehension, .socialSciences, .easy, irt: -0.6, diagnostic: false,
             stem: sosPassage + "\n\nQuestion: According to supporters of oral history, its main value is that it ____.",
             clues: [("gives a voice to groups who are often absent from official written records", .mainVerb, "Destekçilerin argümanı.")],
             rule: "Görüş sahibi belirtilen sorularda (supporters / critics) yalnızca o grubun cümlesine bak; diğer grubun görüşünü taşıyan şıkları ele.",
             tag: "READING_VIEWPOINT_ATTRIBUTION", correct: "B", [
                ("is more accurate than written documents", "Sözlü tarihi savundun.", "Destekçiler doğruluk iddiasında bulunmuyor."),
                ("includes the experiences of people neglected by official records", "Destekçilerin görüşünü doğru aktardın.", "'gives a voice to groups ... absent from official records' ile birebir."),
                ("shows that memory is selective", "Bellek seçiciliğini hatırladın.", "Bu, ELEŞTİRMENLERİN görüşü."),
                ("can replace documentary sources entirely", "Güçlü bir rol biçtin.", "Metin ikisinin BİRLİKTE kullanılmasını öneriyor."),
                ("is cheaper than archival research", "Pratik avantaj düşündün.", "Maliyetten hiç söz edilmiyor.")
             ]),
        make("rc-sos-2", .readingComprehension, .socialSciences, .medium, irt: 0.3, diagnostic: false,
             stem: sosPassage + "\n\nQuestion: The word 'compensating' in the last sentence is closest in meaning to ____.",
             clues: [("each method compensating for the limitations of the other", .mainVerb, "Bağlam: her yöntem diğerinin eksiğini ...")],
             rule: "Bağlamda kelime sorularında boşluğu kendi cümlenle doldur ('eksiğini kapatarak'), sonra şıkları cümleye yerleştirip anlamı test et.",
             tag: "READING_VOCAB_IN_CONTEXT", correct: "E", [
                ("paying", "Kelimenin 'tazminat' anlamını bildin.", "Sözlük anlamı, bu bağlamda 'para ödemek' değil."),
                ("criticising", "Eleştiri bağlamını hatırladın.", "Yöntemler birbirini eleştirmiyor, tamamlıyor."),
                ("ignoring", "Zıt anlam denedin.", "'ignoring the limitations' cümlenin mantığını bozar."),
                ("increasing", "Etkiyi düşündün.", "Sınırlılıkları artırmak önerinin tersidir."),
                ("making up", "Bağlamsal anlamı yakaladın.", "'compensate for' = 'make up for' (eksiği kapatmak).")
             ]),
        make("rc-sos-3", .readingComprehension, .socialSciences, .hard, irt: 1.2, diagnostic: false,
             stem: sosPassage + "\n\nQuestion: Which of the following best describes how many historians now respond to the criticism that memory is selective?",
             clues: [("Rather than dismissing oral sources for this reason", .conjunction, "'Rather than' reddetmek yerine ne yaptıklarını söylüyor."),
                     ("treat the very distortions of memory as valuable evidence", .mainVerb, "Zayıflığı veriye dönüştürüyorlar.")],
             rule: "'Rather than A, B' yapısında yazarın/aktörün tercihi B'dir; A'yı tekrar eden şıklar çeldiricidir.",
             tag: "READING_RATHER_THAN_PREFERENCE", correct: "A", [
                ("They see the distortions themselves as a useful source of insight.", "'Rather than' tercihini doğru okudun.", "Bellekteki çarpıtmaları değerli kanıt saymak = yararlı içgörü kaynağı."),
                ("They reject oral sources as unreliable.", "Eleştiriyi ciddiye aldın.", "Metin 'Rather than dismissing' diyor; reddetmiyorlar."),
                ("They argue that memory is never selective.", "Eleştiriye karşı çıktın.", "Tarihçiler seçiciliği inkâr etmiyor, onu kullanıyor."),
                ("They rely only on interviews with minority groups.", "Azınlık vurgusunu hatırladın.", "'only' aşırı sınırlama; metinle ilgisiz."),
                ("They avoid interviewing elderly witnesses.", "Bellek sorununa çözüm ürettin.", "Metinde böyle bir öneri yok.")
             ])
    ]
}

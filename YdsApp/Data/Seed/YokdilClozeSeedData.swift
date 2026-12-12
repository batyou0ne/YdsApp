import Foundation

/// YÖKDİL Cloze Test (21–30) ve Cümle Tamamlama (31–41) soruları, alan kitapçığına göre.
/// Cloze, gerçek sınavdaki gibi 5 boşluklu metinlerdir: aynı metnin soruları ilk satırdaki başlıkla gruplanır
/// ve deneme sınavında bütün olarak, boşluk sırasıyla gelir.
/// PEDAGOJİK KURAL: Her şıkta tam `DistractorExplanation` vardır.
public enum YokdilClozeSeedData {
    public static let allQuestions: [SprintQuestion] =
        healthClozePassage +
        scienceClozePassage +
        socialClozePassage +
        sentenceCompletionQuestions

    private typealias B = YokdilReadingSeedData

    /// Cloze soru kökü: başlık satırı + metin + hangi boşluğun sorulduğu.
    static func clozeStem(_ passage: String, blank: Int) -> String {
        passage + "\n\nQuestion: Choose the best option for blank (\(blank))."
    }

    // MARK: - 1. Sağlık — Sleep and Memory

    static let healthPassage = """
    Cloze — Sleep and Memory
    Sleep plays a crucial role (1) ____ memory consolidation. During deep sleep, the brain replays information acquired during the day, (2) ____ strengthens the neural connections that store it. Studies (3) ____ that students who sleep well after learning recall more than those who stay awake. (4) ____, chronic sleep deprivation impairs attention and decision-making. Health authorities therefore recommend that adults (5) ____ at least seven hours of sleep per night.
    """

    public static let healthClozePassage: [SprintQuestion] = [
        B.make("cz-sag-1", .clozeTest, .healthSciences, .easy, irt: -0.9, diagnostic: false,
               stem: clozeStem(healthPassage, blank: 1),
               clues: [("plays a crucial role (1)", .prepositionTrigger, "'play a role' kalıbı her zaman 'in' ile tamamlanır.")],
               rule: "Cloze'da edat boşluğu gelince önce boşluktan ÖNCEKİ isme bak: 'role in, effect on, interest in, access to' gibi kalıplar ezber puanıdır.",
               tag: "CLOZE_COLLOCATION_PREPOSITION", correct: "A", [
                ("in", "'play a role in' kalıbını tanıdın!", "Kalıp tam oturuyor: rol oynanan alan 'in' ile verilir."),
                ("on", "Edatın gerekli olduğunu gördün.", "'on' 'effect on / impact on' ile gelir; 'role' ile kullanılmaz."),
                ("at", "Kısa edatlara baktın.", "'at' yer/zaman noktası içindir; 'role' ile kalıp kurmaz."),
                ("with", "Birliktelik anlamı düşündün.", "'role with' YÖKDİL'de karşına çıkmaz; 'role in' tek doğru kalıp."),
                ("for", "Amaç anlamını denedin.", "'for' cümleyi 'hafıza için rol' gibi Türkçe düşünmeye iter: Türkçe kalıp tuzağı.")
               ]),
        B.make("cz-sag-2", .clozeTest, .healthSciences, .medium, irt: 0.1, diagnostic: false,
               stem: clozeStem(healthPassage, blank: 2),
               clues: [("during the day, (2)", .pronounReference, "Virgülden sonra gelen boşluk, önceki cümlenin TAMAMINI (beynin bilgiyi tekrar oynatmasını) niteliyor.")],
               rule: "Virgülden sonra boşluk + fiil ('____ strengthens') varsa ve önceki cümlenin tamamına gönderme yapılıyorsa 'which' seç; 'that' virgülden sonra gelmez.",
               tag: "CLOZE_RELATIVE_WHICH_CLAUSE", correct: "B", [
                ("what", "Bir bağlaç gerektiğini gördün.", "'what' kendi içinde isim içerir ('the thing that'); virgülden sonra cümleyi nitelemez."),
                ("which", "Cümleyi niteleyen 'which'i yakaladın!", "Beynin bilgiyi tekrar oynatması bağlantıları güçlendiriyor: virgül + which tüm cümleyi işaret eder."),
                ("who", "İlgi zamiri aradın.", "'who' insanlar için; burada işaret edilen bir süreç."),
                ("where", "Yer anlamı düşündün.", "'where' yer bildiren isimden sonra gelir; ardından tam cümle ister, 'strengthens' öznesiz kalır."),
                ("whose", "İlgi zamirleri arasında seçim yaptın.", "'whose' ardından isim ister ('whose connections'); burada doğrudan fiil geliyor.")
               ]),
        B.make("cz-sag-3", .clozeTest, .healthSciences, .medium, irt: 0.3, diagnostic: false,
               stem: clozeStem(healthPassage, blank: 3),
               clues: [("Studies (3)", .mainVerb, "Özne 'Studies' (araştırmalar): araştırma bulguları geçmişten bugüne geçerli olduğu için Present Perfect ile verilir.")],
               rule: "Bilimsel metinde 'Studies / Research / Experts' öznesinden sonra bugün hâlâ geçerli bulgu anlatılıyorsa Present Perfect ('have shown') ilk adayındır.",
               tag: "CLOZE_TENSE_PRESENT_PERFECT_FINDINGS", correct: "A", [
                ("have consistently shown", "Bulgu anlatımında Present Perfect'i seçtin!", "Araştırmalar geçmişte yapıldı, sonuç bugün geçerli: 'have shown that'."),
                ("had been shown", "Edilgen ve geçmiş zamanı denedin.", "Araştırmalar bir şeyi GÖSTERİR (etken); ayrıca Past Perfect için önce gelen bir geçmiş olay yok."),
                ("are shown", "Geniş zamanı düşündün.", "Edilgen yapı 'araştırmalar gösterilir' anlamına gelir; ardından gelen 'that' cümlesiyle uyuşmaz."),
                ("would show", "Varsayım kipini denedin.", "Metin varsayım değil kesin bulgu anlatıyor; 'would' dayanaksız kalır."),
                ("were showing", "Geçmişte süreklilik düşündün.", "Bulgular süreç değil sonuçtur; Past Continuous akademik bulguda kullanılmaz.")
               ]),
        B.make("cz-sag-4", .clozeTest, .healthSciences, .medium, irt: 0.5, diagnostic: false,
               stem: clozeStem(healthPassage, blank: 4),
               clues: [("recall more than those who stay awake", .topicShift, "Önceki cümle: iyi uyku = iyi hafıza (olumlu)."),
                       ("chronic sleep deprivation impairs", .topicShift, "Sonraki cümle: uykusuzluk = zarar (olumsuz). Yön değişiyor.")],
               rule: "Cloze'da bağlaç boşluğu için iki cümlenin YÖNÜNÜ karşılaştır: olumlu → olumsuz geçişte zıtlık bağlacı (In contrast, However) seçilir.",
               tag: "CLOZE_TRANSITION_CONTRAST", correct: "B", [
                ("Likewise", "Bağlaç gerektiğini gördün.", "'Likewise' aynı yönde benzerlik ister; iyi uyku ile uykusuzluk zıt durumlar."),
                ("In contrast", "Olumlu → olumsuz geçişi yakaladın!", "İyi uyuyanların faydası ile uykusuzluğun zararı karşılaştırılıyor: zıtlık bağlacı."),
                ("For instance", "Örnekleme düşündün.", "Uykusuzluk, iyi uykunun örneği değil; tam karşıtı."),
                ("Therefore", "Sonuç ilişkisi aradın.", "Hafızanın güçlenmesi, uykusuzluğun dikkat bozmasının nedeni değil."),
                ("Otherwise", "Koşul anlamını denedin.", "'Otherwise' (aksi halde) önceki cümlede bir öneri/şart ister; burada bir bulgu var.")
               ]),
        B.make("cz-sag-5", .clozeTest, .healthSciences, .hard, irt: 0.9, diagnostic: false,
               stem: clozeStem(healthPassage, blank: 5),
               clues: [("recommend that adults (5)", .mainVerb, "'recommend that + özne' yapısından sonra fiil yalın hâlde gelir (subjunctive).")],
               rule: "'recommend / suggest / insist / require that + özne' sonrası fiil YALIN gelir (should düşmüş hâli): 'that adults get', 'that he be'.",
               tag: "CLOZE_SUBJUNCTIVE_AFTER_RECOMMEND", correct: "A", [
                ("get", "Subjunctive kuralını uyguladın!", "'recommend that adults (should) get': fiil yalın kalır."),
                ("gets", "Özne-fiil uyumu düşündün.", "Özne 'adults' çoğul; üstelik subjunctive'de -s takısı hiç gelmez."),
                ("will get", "Gelecek zamanı denedin.", "Öneri yapısında 'will' kullanılmaz; 'should' ya da yalın fiil gerekir."),
                ("got", "Geçmiş zamana baktın.", "Önerinin içeriği zaman bildirmez; yalın fiil gerekir."),
                ("getting", "-ing hâlini denedin.", "'recommend getting' mümkün ama 'that adults' cümlesinden sonra çekimli/yalın fiil gerekir.")
               ])
    ]

    // MARK: - 2. Fen — Microplastics

    static let sciencePassage = """
    Cloze — Microplastics
    Microplastics are plastic fragments smaller than five millimetres. They are produced (1) ____ larger plastic items break down under sunlight and wave action. Because they are so small, they (2) ____ in almost every environment on Earth, from deep ocean trenches to mountain snow. Marine organisms often mistake them (3) ____ food, which allows the particles to enter the food chain. (4) ____ the long-term effects on human health remain uncertain, researchers have detected microplastics in human blood and lung tissue. Reducing single-use plastics is (5) ____ the most effective ways to limit further contamination.
    """

    public static let scienceClozePassage: [SprintQuestion] = [
        B.make("cz-fen-1", .clozeTest, .naturalSciences, .easy, irt: -0.8, diagnostic: false,
               stem: clozeStem(sciencePassage, blank: 1),
               clues: [("They are produced (1)", .conjunction, "Boşluktan sonra tam bir cümle var ('larger plastic items break down'): bir zaman bağlacı gerekiyor.")],
               rule: "Boşluktan sonra özne + fiil geliyorsa bağlaç (conjunction) ararsın; anlam 'ne zaman oluşur' ise 'when' en doğal seçimdir.",
               tag: "CLOZE_TIME_CONJUNCTION", correct: "A", [
                ("when", "Zaman bağlacını yerleştirdin!", "Mikroplastikler büyük plastikler parçalandığında oluşur: 'are produced when ... break down'."),
                ("unless", "Koşul bağlacı denedin.", "'unless' (-medikçe) anlamı tersine çevirir: parçalanmazsa oluşur gibi okunur."),
                ("so that", "Amaç bağlacına baktın.", "Plastikler mikroplastik üretmek AMACIYLA parçalanmaz; amaç anlamı yok."),
                ("whereas", "Zıtlık bağlacını denedin.", "İki cümle arasında karşılaştırma yok; süreç anlatılıyor."),
                ("as if", "Benzetme yapısını denedin.", "'as if' (sanki) gerçek bir süreci anlatırken kullanılmaz.")
               ]),
        B.make("cz-fen-2", .clozeTest, .naturalSciences, .medium, irt: 0.2, diagnostic: false,
               stem: clozeStem(sciencePassage, blank: 2),
               clues: [("they (2) ____ in almost every environment", .mainVerb, "'they' = microplastics. Mikroplastikler bir şeyi tespit edemez; TESPİT EDİLİRLER → edilgen yapı.")],
               rule: "Fiil boşluğunda önce özne yapıyı mı yapıyor, yapılan mı diye sor: cansız özne + 'detect, find, observe' gibi fiiller çoğunlukla edilgen (passive) ister.",
               tag: "CLOZE_PASSIVE_VOICE", correct: "A", [
                ("have been detected", "Edilgen + Present Perfect'i seçtin!", "Mikroplastikler (bugüne kadar) her yerde tespit EDİLDİ: passive gerekli."),
                ("detected", "Geçmiş zamanı düşündün.", "Etken yapı 'mikroplastikler tespit etti' demek olur; anlam çöker."),
                ("are detecting", "Süreklilik düşündün.", "Mikroplastikler bir şeyi tespit etmiyor; etken yapı yanlış."),
                ("had detected", "Past Perfect denedin.", "Hem etken hem de öncesinde bir geçmiş olay yok."),
                ("detect", "Geniş zamanı seçtin.", "Etken anlam: 'onlar tespit eder' — özne eylemi yapamaz.")
               ]),
        B.make("cz-fen-3", .clozeTest, .naturalSciences, .easy, irt: -0.4, diagnostic: false,
               stem: clozeStem(sciencePassage, blank: 3),
               clues: [("mistake them (3)", .prepositionTrigger, "'mistake A for B' = A'yı B sanmak. Fiil kalıbı edatı belirliyor.")],
               rule: "Fiil + nesne + edat kalıplarını ezberle: 'mistake A for B, blame A for B, protect A from B, provide A with B'. Boşluktan önceki fiil cevabı verir.",
               tag: "CLOZE_VERB_PREPOSITION_PATTERN", correct: "A", [
                ("for", "'mistake ... for' kalıbını tanıdın!", "Deniz canlıları mikroplastikleri yiyecek SANIYOR: 'mistake them for food'."),
                ("as", "'as' ile rol bildirmeyi düşündün.", "'regard/see A as B' kalıbıyla karışıyor; 'mistake' her zaman 'for' alır."),
                ("with", "'with' denedin.", "'provide A with B' kalıbıyla karıştırma; anlam 'sanmak' değil."),
                ("by", "Edilgen 'by' düşündün.", "Cümle etken; 'by' yapan kişiyi gösterir, burada yeri yok."),
                ("into", "Dönüşüm anlamını denedin.", "'turn A into B' kalıbı; mikroplastik yiyeceğe dönüşmüyor.")
               ]),
        B.make("cz-fen-4", .clozeTest, .naturalSciences, .medium, irt: 0.4, diagnostic: false,
               stem: clozeStem(sciencePassage, blank: 4),
               clues: [("remain uncertain", .topicShift, "Birinci yan cümle: etkiler belirsiz."),
                       ("researchers have detected microplastics in human blood", .topicShift, "Ana cümle: yine de kanda tespit edildi → beklenti zıtlığı.")],
               rule: "Cümle başı bağlaçta iki yarının ilişkisine bak: 'belirsiz AMA yine de tespit edildi' → zıtlık (Although / Even though / While).",
               tag: "CLOZE_CONCESSION_ALTHOUGH", correct: "A", [
                ("Although", "Beklenti zıtlığını yakaladın!", "Etkiler belirsiz OLSA DA mikroplastikler kanda bulundu: zıtlık bağlacı."),
                ("Because", "Neden-sonuç düşündün.", "Belirsizlik, tespit edilmenin nedeni değil."),
                ("Once", "Zaman bağlacı denedin.", "'Once' (-dığı anda) zaman sırası ister; burada bir zıtlık var."),
                ("Provided that", "Şart bağlacına baktın.", "'Etkiler belirsiz kalırsa tespit ettiler' mantıksız bir koşul olur."),
                ("Since", "'Since' ile neden kurdun.", "'Since' burada 'çünkü' anlamına gelir; ilişki neden değil zıtlık.")
               ]),
        B.make("cz-fen-5", .clozeTest, .naturalSciences, .medium, irt: 0.3, diagnostic: false,
               stem: clozeStem(sciencePassage, blank: 5),
               clues: [("the most effective ways", .topicShift, "Çoğul + üstünlük ('the most ... ways'): 'birçok yoldan biri' yapısı gerekiyor.")],
               rule: "'____ the most + sıfat + çoğul isim' görünce 'one of' ara: 'one of the most effective ways' YÖKDİL'in kalıp sorularındandır.",
               tag: "CLOZE_ONE_OF_THE_SUPERLATIVE", correct: "A", [
                ("one of", "'one of the most ...' kalıbını kurdun!", "Tekil özne ('Reducing single-use plastics is') + en etkili yollardan BİRİ."),
                ("a few", "Miktar belirleyicisi denedin.", "'is a few the most' dil bilgisel olarak kurulamaz."),
                ("much of", "'much of' denedin.", "Sayılamayan isimlerle kullanılır; 'ways' sayılabilir çoğul."),
                ("most of", "Çoğunluk anlamı düşündün.", "'is most of the ways' tekil özneyle anlamsız: bir eylem yolların çoğu olamaz."),
                ("each of", "'each of' denedin.", "'Plastikleri azaltmak yolların her biridir' anlamsız; 'each of' tekil bir öğeyi seçmez.")
               ])
    ]

    // MARK: - 3. Sosyal — Remote Work

    static let socialPassage = """
    Cloze — Remote Work
    The shift to remote work, (1) ____ accelerated dramatically during the pandemic, has transformed the way organisations operate. Many employees report greater flexibility and save considerable time (2) ____ no longer commuting. (3) ____, managers worry that remote arrangements weaken team cohesion and make mentoring new staff more difficult. Some companies have (4) ____ hybrid models in which employees spend part of the week in the office. Whether these models will become permanent (5) ____ largely on how productivity is measured in the coming years.
    """

    public static let socialClozePassage: [SprintQuestion] = [
        B.make("cz-sos-1", .clozeTest, .socialSciences, .medium, irt: 0.2, diagnostic: false,
               stem: clozeStem(socialPassage, blank: 1),
               clues: [("remote work, (1)", .pronounReference, "Virgülle ayrılmış ek bilgi (non-defining) + ardından fiil ('accelerated'): ilgi zamiri gerekli.")],
               rule: "Virgülden sonra gelen ilgi zamiri boşluğunda 'that' ELENİR. Şey ise 'which', kişi ise 'who' seç.",
               tag: "CLOZE_NON_DEFINING_WHICH", correct: "A", [
                ("which", "Virgül + which kuralını uyguladın!", "'The shift to remote work' bir şey; virgüllü ek bilgi 'which' ile verilir."),
                ("that", "Anlam olarak doğru ilgi zamirini düşündün.", "Klasik tuzak: 'that' virgülden sonra (non-defining) kullanılmaz."),
                ("what", "Bağlaç ihtiyacını gördün.", "'what' önünde isim olmadan kullanılır; burada 'remote work' zaten var."),
                ("where", "Yer anlamı denedin.", "'where' sonrası tam cümle ister; 'accelerated' öznesiz kalır."),
                ("who", "İlgi zamiri seçtin.", "'who' insanlar içindir; özne bir değişim (shift).")
               ]),
        B.make("cz-sos-2", .clozeTest, .socialSciences, .easy, irt: -0.6, diagnostic: false,
               stem: clozeStem(socialPassage, blank: 2),
               clues: [("save considerable time (2) ____ no longer commuting", .prepositionTrigger, "Boşluktan sonra -ing var ve zaman kazanmanın YOLU anlatılıyor: 'by + V-ing'.")],
               rule: "Bir sonucun YÖNTEMİNİ anlatan '-ing' öncesinde 'by' kullanılır: 'save time by working from home', 'improve results by practising'.",
               tag: "CLOZE_BY_GERUND_METHOD", correct: "A", [
                ("by", "Yöntem bildiren 'by + V-ing'i buldun!", "Zamanı nasıl kazanıyorlar? İşe gidip gelmeyerek: 'by no longer commuting'."),
                ("in", "'in + V-ing' denedin.", "'in doing' alanı/süreci anlatır ('difficulty in'); yöntem bildirmez."),
                ("on", "'on + V-ing' düşündün.", "'on arriving' = varır varmaz; anlam yöntem değil zaman."),
                ("at", "'at' denedin.", "'good at doing' gibi sıfat kalıbı ister; burada yok."),
                ("from", "Kaynak anlamı düşündün.", "'save from' (kurtarmak) kalıbıyla karışıyor; 'save time from commuting' doğal değil.")
               ]),
        B.make("cz-sos-3", .clozeTest, .socialSciences, .medium, irt: 0.3, diagnostic: false,
               stem: clozeStem(socialPassage, blank: 3),
               clues: [("greater flexibility", .topicShift, "Önceki cümle: çalışanlar açısından faydalar (olumlu)."),
                       ("managers worry", .topicShift, "Boşluktan sonra: yöneticilerin kaygıları (olumsuz).")],
               rule: "Fayda anlatan cümleden sonra endişe/sorun cümlesi geliyorsa zıtlık geçişi (Nevertheless, However, On the other hand) seç.",
               tag: "CLOZE_TRANSITION_NEVERTHELESS", correct: "A", [
                ("Nevertheless", "Olumlu → olumsuz geçişi yakaladın!", "Faydalara RAĞMEN yöneticiler endişeli: zıtlık geçişi."),
                ("Likewise", "Geçiş ifadesi aradın.", "'Likewise' aynı yönde devam ister; fayda → kaygı zıt yönde."),
                ("As a result", "Sonuç bağlacı denedin.", "Esneklik, yöneticilerin kaygısının sonucu değil; neden-sonuç kurulamaz."),
                ("In other words", "Açıklama geçişi denedin.", "Sonraki cümle öncekini başka sözlerle söylemiyor; yeni ve zıt fikir."),
                ("For example", "Örnekleme düşündün.", "Yönetici kaygısı, çalışan faydasının örneği değil.")
               ]),
        B.make("cz-sos-4", .clozeTest, .socialSciences, .medium, irt: 0.5, diagnostic: false,
               stem: clozeStem(socialPassage, blank: 4),
               clues: [("hybrid models in which employees spend part of the week in the office", .mainVerb, "Nesne 'hybrid models': şirketler bu modelleri BENİMSEDİ/UYGULADI.")],
               rule: "Kelime boşluğunda fiili NESNESİYLE birlikte oku: 'adopt a model / a policy / an approach' sık geçen akademik eşdizimdir.",
               tag: "CLOZE_VOCAB_COLLOCATION_ADOPT", correct: "A", [
                ("adopted", "'adopt a model' eşdizimini buldun!", "Şirketler hibrit modelleri benimsedi: anlam ve eşdizim tam."),
                ("resigned", "Akademik bir fiil seçtin.", "'resign' (istifa etmek) nesne almaz; 'resigned hybrid models' kurulamaz."),
                ("deprived", "Güçlü bir fiil denedin.", "'deprive someone of something' kalıbı ister; anlam da 'mahrum bırakmak'."),
                ("postponed", "Zaman anlamı düşündün.", "Erteledilerse sonraki 'in which employees spend...' gerçek uygulamayı anlatamaz."),
                ("dismissed", "'dismiss' denedin.", "'dismiss' reddetmek/kovmak: sonraki cümle modellerin kalıcı olup olmayacağını tartışıyor, reddedilen bir şey değil.")
               ]),
        B.make("cz-sos-5", .clozeTest, .socialSciences, .hard, irt: 1.0, diagnostic: false,
               stem: clozeStem(socialPassage, blank: 5),
               clues: [("Whether these models will become permanent", .mainVerb, "Özne 'Whether ...' ile başlayan tek bir isim cümlesi: TEKİL fiil ister."),
                       ("largely on", .prepositionTrigger, "'depend on' kalıbı: 'on' edatı fiili ele veriyor.")],
               rule: "'Whether / What / That' ile başlayan cümle özne olduğunda TEKİL sayılır: 'Whether it works depends on...'. Ardından gelen edat (on) fiili doğrular.",
               tag: "CLOZE_NOUN_CLAUSE_SUBJECT_AGREEMENT", correct: "A", [
                ("depends", "İsim cümlesi özne → tekil fiil kuralını uyguladın!", "'Whether ... permanent' tek bir özne; 'depends on' kalıbı tamam."),
                ("depend", "Doğru fiili seçtin.", "Çoğul çekim: 'models' kelimesine kanıp özneyi yanlış belirledin; gerçek özne 'Whether' cümlesi."),
                ("depending", "-ing denedin.", "Ana cümlenin çekimli fiili eksik kalır; cümle yüklemsiz olur."),
                ("will be depended", "Gelecek zamanı denedin.", "'depend' edilgen yapılmaz; 'be depended on' anlamsız."),
                ("have depended", "Present Perfect denedin.", "Hem çoğul çekim hem de gelecekten söz eden bağlamla uyumsuz.")
               ])
    ]

    // MARK: - 4. Cümle Tamamlama (31–41)

    public static let sentenceCompletionQuestions: [SprintQuestion] = [
        B.make("sc-sag-1", .sentenceCompletion, .healthSciences, .easy, irt: -0.7, diagnostic: false,
               stem: "Unless antibiotics are taken for the full prescribed period, ____.",
               clues: [("Unless", .conjunction, "'Unless' = if not: 'tam süre alınmazsa' → olumsuz bir SONUÇ gelmeli."),
                       ("are taken", .mainVerb, "Yan cümle geniş zaman: ana cümle 'may / will' ile gelecek/olasılık bildirir (Type 1).")],
               rule: "Cümle tamamlamada önce bağlacın anlamını, sonra zaman uyumunu kontrol et: 'Unless + geniş zaman' → ana cümlede will/may/can.",
               tag: "SC_UNLESS_TYPE1", correct: "C", [
                ("patients recover more quickly than expected", "Hastalık bağlamını yakaladın.", "Tedaviyi yarıda kesmek hızlı iyileşme getirmez; anlam ters."),
                ("doctors had prescribed them to millions of patients", "Akademik bir cümle seçtin.", "Past Perfect, Type 1 koşulla uyumsuz; anlam bağı da yok."),
                ("some bacteria may survive and develop resistance", "Koşul → olumsuz sonuç bağını kurdun!", "Tam süre alınmazsa bakteriler hayatta kalıp direnç kazanabilir: mantık + zaman uyumu tam."),
                ("which is why they are effective against viruses", "Bağlantı kurmaya çalıştın.", "Antibiyotikler virüslere etkili değildir; ayrıca 'which' ana cümle kuramaz."),
                ("the infection would have been cured completely", "Koşul cümlesi kurdun.", "Type 3 sonuç ('would have been') Type 1 yan cümleyle karışmaz.")
               ]),
        B.make("sc-sag-2", .sentenceCompletion, .healthSciences, .medium, irt: 0.4, diagnostic: false,
               stem: "____, the vaccine was approved only after it had been tested on thousands of volunteers.",
               clues: [("only after it had been tested", .topicShift, "Ana cümle: aşı ancak kapsamlı testten SONRA onaylandı (temkin)."),
                       ("was approved", .mainVerb, "Ana cümle Past Simple: yan cümle de geçmiş olmalı.")],
               rule: "Ana cümle bir 'temkin/gecikme' anlatıyorsa, boşlukta onunla çelişen bir beklenti (Although + umut verici sonuç) zıtlığı ara.",
               tag: "SC_CONCESSION_EXPECTATION", correct: "B", [
                ("Since the disease had already disappeared", "Neden bağlacı kurdun.", "Hastalık yok olduysa aşıya gerek kalmaz; mantık çöker."),
                ("Although early results were highly promising", "Beklenti zıtlığını kurdun!", "İlk sonuçlar umut verici OLSA DA onay ancak binlerce gönüllüden sonra geldi."),
                ("As soon as the trials will begin", "Zaman bağlacı seçtin.", "Zaman bağlacından sonra 'will' gelmez; ayrıca ana cümle geçmiş zamanda."),
                ("Because the vaccine was entirely untested", "Neden-sonuç düşündün.", "Ana cümle aşının test edildiğini söylüyor; 'tamamen test edilmemiş' çelişir."),
                ("Unless researchers had reported side effects", "Koşul bağlacı denedin.", "'Yan etki bildirmedikçe onaylandı' anlamsız; koşul ile 'only after' çatışır.")
               ]),
        B.make("sc-fen-1", .sentenceCompletion, .naturalSciences, .easy, irt: -0.5, diagnostic: false,
               stem: "The more carbon dioxide the oceans absorb, ____.",
               clues: [("The more", .conjunction, "'The more ..., the more ...' paralel karşılaştırma yapısı: ikinci yarı da 'the + karşılaştırma' ile başlar.")],
               rule: "'The + comparative ..., the + comparative ...' yapısında ikinci yarı da AYNI kalıpla ve aynı zamanda gelir: 'the more ..., the warmer ...'.",
               tag: "SC_THE_MORE_THE_MORE", correct: "D", [
                ("the less important climate change was", "Paralel yapıyı gördün.", "Zaman uyumsuz (absorb → was) ve anlam bilimsel olarak yanlış."),
                ("so that coral reefs can grow faster", "Amaç bağlacı denedin.", "'The more ...' yapısı ikinci yarıda 'the + comparative' ister; 'so that' kalıbı bozar."),
                ("although marine life benefits greatly", "Zıtlık kurdun.", "Kalıp bozuluyor; ayrıca asitlenme deniz canlılarına fayda sağlamaz."),
                ("the more acidic their waters become", "'The more ..., the more ...' paralelliğini kurdun!", "Daha çok CO₂ → daha asidik su: yapı, zaman ve bilimsel anlam uyumlu."),
                ("the most acidic waters had become", "Karşılaştırma aradın.", "Üstünlük (most) ve Past Perfect paralel yapıyı bozar.")
               ]),
        B.make("sc-fen-2", .sentenceCompletion, .naturalSciences, .hard, irt: 1.0, diagnostic: false,
               stem: "Had the engineers tested the bridge under extreme wind conditions, ____.",
               clues: [("Had the engineers tested", .mainVerb, "Devrik yapı: 'If the engineers had tested' = Type 3 (geçmişte gerçekleşmemiş koşul).")],
               rule: "Cümle 'Had + özne + V3' ile başlıyorsa 'if' düşmüş Type 3 koşuldur: ana cümlede 'would/could/might have + V3' ara.",
               tag: "SC_INVERTED_TYPE3", correct: "A", [
                ("they would have discovered the structural flaw before construction", "Devrik Type 3'ü çözdün!", "'If they had tested → they would have discovered': geçmişteki kaçırılmış fırsat."),
                ("they will discover the flaw soon", "Mühendislik bağlamını korudun.", "'will' Type 1 sonucudur; devrik 'Had' ile uyuşmaz."),
                ("the bridge collapses every winter", "Sonuç düşündün.", "Geniş zaman genel gerçek bildirir; koşul cümlesine bağlanmaz."),
                ("they would discover the flaw if they test it", "Koşul yapısı kurdun.", "Type 2 ve Type 1 karışımı; ayrıca ikinci bir 'if' cümleyi bozar."),
                ("since the design was approved quickly", "Neden bağlacı denedin.", "Devrik koşul cümlesi bir ana cümle ister; yan cümleyle tamamlanamaz.")
               ]),
        B.make("sc-sos-1", .sentenceCompletion, .socialSciences, .medium, irt: 0.3, diagnostic: false,
               stem: "Not only did the reform increase school enrolment, ____.",
               clues: [("Not only did", .conjunction, "'Not only + devrik yapı' → ikinci yarıda 'but (it) also' beklenir.")],
               rule: "'Not only ... ' ile başlayan cümle ikinci yarıda 'but also' ister; ikinci bilgi birinciyle AYNI yönde (iki olumlu ya da iki olumsuz) olmalı.",
               tag: "SC_NOT_ONLY_BUT_ALSO", correct: "C", [
                ("and therefore enrolment decreased", "Sonuç bağlacı kurdun.", "Kayıtlar arttı dedikten sonra 'azaldı' çelişki; 'but also' da yok."),
                ("the reform had been rejected by parliament", "Siyasi bağlamı yakaladın.", "Reddedilen reform kayıtları artıramaz; paralel yapı da yok."),
                ("but it also reduced the gap between rural and urban students", "'Not only ... but also' yapısını kurdun!", "İki olumlu etki aynı yönde: kayıt artışı + fırsat eşitsizliğinin azalması."),
                ("whereas it increased enrolment considerably", "Zıtlık bağlacı denedin.", "İlk yarıyı tekrar ediyor; 'whereas' zıtlık ister ama aynı bilgi veriliyor."),
                ("so that teachers will be paid more", "Amaç bağlacı denedin.", "Zaman uyumsuz (geçmiş → will) ve 'but also' kalıbı yok.")
               ]),
        B.make("sc-sos-2", .sentenceCompletion, .socialSciences, .medium, irt: 0.5, diagnostic: false,
               stem: "Historians are cautious about using personal diaries as evidence ____.",
               clues: [("are cautious about", .topicShift, "Tarihçiler TEMKİNLİ: boşluk bu temkinin NEDENİNİ vermeli.")],
               rule: "Ana cümle bir tutum (cautious, reluctant, sceptical) bildiriyorsa boşlukta o tutumun nedenini veren bağlaç (since, because, as) ara.",
               tag: "SC_REASON_FOR_ATTITUDE", correct: "B", [
                ("so that diaries are written every day", "Amaç bağlacı denedin.", "Tarihçilerin temkini günlüklerin her gün yazılmasını amaçlamaz."),
                ("since such sources often reflect the writer's own biases", "Tutum → neden bağını kurdun!", "Günlükler yazarın önyargısını yansıttığı İÇİN tarihçiler temkinli."),
                ("although diaries are subjective and biased", "Öznellik fikrini yakaladın.", "'although' zıtlık kurar: 'öznel OLMASINA RAĞMEN temkinliler' mantıksız; bu bir neden."),
                ("unless the diaries had been lost", "Koşul bağlacı denedin.", "Kaybolan günlük kanıt olarak kullanılamaz; koşul anlamsız."),
                ("which they have never read", "İlgi cümlesi kurdun.", "'which' 'evidence'ı niteliyor gibi okunur; hiç okumadıkları kanıta temkin göstermeleri anlamsız.")
               ])
    ]
}

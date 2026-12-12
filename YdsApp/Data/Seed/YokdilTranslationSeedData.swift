import Foundation

/// YÖKDİL 48–53: Türkçe → İngilizce çeviri soruları (alan bazlı).
/// Strateji: Türkçe cümlenin SONUNDAKİ yüklemden başla, sonra bağlaç / zaman / etken-edilgen uyumunu kontrol et.
public enum YokdilTranslationSeedData {
    private typealias B = YokdilReadingSeedData

    public static let turkishToEnglishQuestions: [SprintQuestion] = [
        B.make("tr-en-sag1", .translation, .healthSciences, .medium, irt: 0.1, diagnostic: false, time: 75,
               stem: "Erken teşhis edildiğinde birçok kanser türü başarıyla tedavi edilebilmesine rağmen, hastaların önemli bir kısmı ancak ileri evrede doktora başvurmaktadır.",
               clues: [("rağmen", .conjunction, "Zıtlık bağlacı: 'although / even though' ile karşılanmalı."),
                       ("başvurmaktadır", .mainVerb, "Ana yüklem: geniş zaman → 'seek medical help / consult'.")],
               rule: "TR→EN çeviride önce ana yüklemi (cümle sonu) ve bağlacı eşleştir: '-mesine rağmen' = although; '-diğinde' = when. İkisini birden koruyan şık doğrudur.",
               tag: "TRANSLATION_TR_EN_CONCESSION", correct: "B", [
                ("Because many types of cancer can be treated successfully when diagnosed early, most patients consult a doctor at an advanced stage.", "Yüklemi doğru yakaladın.", "'rağmen' zıtlığını 'because' (neden) ile çevirmiş; anlam bozulur."),
                ("Although many types of cancer can be treated successfully when diagnosed early, a significant proportion of patients consult a doctor only at an advanced stage.", "Bağlaç + yüklem + 'ancak' kısıtını korudun!", "'rağmen' = although, '-diğinde' = when, 'ancak ileri evrede' = only at an advanced stage."),
                ("Many types of cancer are diagnosed early, so a significant proportion of patients are successfully treated.", "Olumlu tablo kurdun.", "Zıtlık ve ileri evre bilgisi kaybolmuş."),
                ("Although a significant proportion of patients consult a doctor early, many types of cancer cannot be treated.", "Zıtlık bağlacını korudun.", "Önermeler yer değiştirmiş ve anlam tersine dönmüş."),
                ("Unless they are diagnosed early, many types of cancer are treated at an advanced stage by doctors.", "Koşul kurdun.", "'unless' koşul bildirir; 'rağmen' zıtlığı yok, özne de değişmiş.")
               ]),
        B.make("tr-en-fen1", .translation, .naturalSciences, .medium, irt: 0.3, diagnostic: false, time: 75,
               stem: "Yenilenebilir enerji kaynaklarının maliyeti son on yılda önemli ölçüde düşmüş olsa da, bu kaynakların depolanması hâlâ büyük bir teknik sorun oluşturmaktadır.",
               clues: [("düşmüş olsa da", .conjunction, "'-se de' = although / even though: zıtlık."),
                       ("son on yılda", .mainVerb, "Zaman ifadesi: 'over the last decade' → present perfect (has fallen).")],
               rule: "'son ... yılda / -den beri' ifadeleri İngilizcede present perfect ister; şıklarda zamanı yanlış olanları (simple past + 'over the last decade') hemen ele.",
               tag: "TRANSLATION_TR_EN_PRESENT_PERFECT", correct: "D", [
                ("The cost of renewable energy sources fell sharply ten years ago, so storing them is no longer a technical problem.", "Maliyet düşüşünü yakaladın.", "'son on yılda' ≠ 'ten years ago'; ayrıca zıtlık 'so' ile sonuca çevrilmiş."),
                ("Since storing renewable energy is a major technical problem, its cost has fallen over the last decade.", "Teknik sorunu korudun.", "Neden-sonuç ilişkisi uydurulmuş; asıl cümle zıtlık kuruyor."),
                ("Renewable energy sources have become cheaper, and their storage has been solved technically.", "Ucuzlamayı doğru verdin.", "'hâlâ büyük bir sorun' bilgisi tersine çevrilmiş."),
                ("Although the cost of renewable energy sources has fallen considerably over the last decade, storing these sources still poses a major technical problem.", "Zıtlık + present perfect + 'still' hepsini korudun!", "'-se de' = although, 'son on yılda' = has fallen over the last decade, 'hâlâ' = still."),
                ("Even though storing renewable energy is still a technical problem, its cost will fall considerably over the next decade.", "Zıtlık bağlacını gördün.", "Zaman geleceğe çevrilmiş ve önermeler yer değiştirmiş.")
               ]),
        B.make("tr-en-sos1", .translation, .socialSciences, .hard, irt: 0.9, diagnostic: false, time: 80,
               stem: "Tarihçiler, Sanayi Devrimi'nin yalnızca ekonomik yapıyı değil, aynı zamanda aile ilişkilerini ve gündelik yaşamı da köklü biçimde dönüştürdüğünü ileri sürmektedir.",
               clues: [("yalnızca ... değil, aynı zamanda", .conjunction, "'not only ... but also' yapısı."),
                       ("ileri sürmektedir", .mainVerb, "Ana yüklem: 'argue / claim' — özne 'Tarihçiler'.")],
               rule: "'yalnızca ... değil, aynı zamanda ...' = 'not only ... but also'. Ana yüklem 'ileri sürmek' (argue) ve öznesi (historians) korunmalı; yan cümle 'that' ile bağlanır.",
               tag: "TRANSLATION_TR_EN_NOT_ONLY_BUT_ALSO", correct: "A", [
                ("Historians argue that the Industrial Revolution radically transformed not only the economic structure but also family relations and daily life.", "Özne + yüklem + 'not only ... but also' hepsini korudun!", "'ileri sürmektedir' = argue; 'köklü biçimde' = radically."),
                ("The Industrial Revolution transformed the economy, and historians changed family relations and daily life.", "Dönüşümü yakaladın.", "Özne-yüklem ilişkisi bozulmuş: tarihçiler aileyi değiştirmiş gibi."),
                ("Historians claim that the Industrial Revolution only affected the economic structure rather than family relations.", "'ileri sürmek' fiilini doğru verdin.", "'yalnızca ... değil' yapısını 'only ... rather than' ile tersine çevirmişsin."),
                ("According to historians, family relations and daily life transformed the economic structure during the Industrial Revolution.", "Kaynak gösterme yapısını kullandın.", "Neden-sonuç yönü ters: dönüştüren Sanayi Devrimi."),
                ("Historians have never argued that the Industrial Revolution changed daily life as much as the economy.", "Karşılaştırma kurdun.", "Olumsuzluk ve karşılaştırma anlamı uydurulmuş.")
               ])
    ]
}

# YÖKDİL Yol Haritası

Hedef kitle: Türkiye'de lisansüstü (yüksek lisans / doktora), doçentlik başvurusu, akademik kadro ve
yabancı dil tazminatı için **YÖKDİL / e-YÖKDİL** puanı arayan kişiler. Uygulama klasörü `YdsApp` adını
taşısa da ürün YÖKDİL'e özel konumlanır; YDS içeriği yalnızca geriye dönük uyumluluk için tutulur.

## 1. Sınavın Gerçek Yapısı (araştırma özeti, Aralık 2026)

| Soru No | Bölüm | Soru | Uygulamadaki kategori |
|---|---|---|---|
| 1–20 | Cümlede boşluk (kelime 6 + dilbilgisi 14) | 20 | `academicVocab` 6, `conjunction` 5, `preposition` 4, `reductionAndTense` 5 |
| 21–30 | Cloze Test | 10 | `clozeTest` |
| 31–41 | Cümle Tamamlama | 11 | `sentenceCompletion` |
| 42–47 | İngilizce → Türkçe Çeviri | 6 | `translation` (EN_TR) |
| 48–53 | Türkçe → İngilizce Çeviri | 6 | `translation` (TR_EN) |
| 54–59 | Paragraf Tamamlama | 6 | `paragraphCompletion` (yeni) |
| 60–65 | Anlam Bütünlüğünü Bozan Cümle | 6 | `irrelevantSentence` |
| 66–80 | Okuma Parçaları | 15 | `readingComprehension` (yeni) |

- 80 soru, 180 dakika, her doğru **1.25 puan**, yanlış doğruyu götürmez → boş bırakmak her zaman kayıptır.
- **Diyalog ve yakın anlam (restatement) soruları YÖKDİL'de yoktur.** YDS'den gelen `dialogueAndRestatement`
  kategorisi puan ağırlığı 0 olan "eski / YDS" kategorisi olarak kalır.
- Üç alan kitapçığı: **Fen**, **Sağlık**, **Sosyal** Bilimler. Soru yapısı aynı; kelime, cümle ve metin konuları alana göre değişir.
- e-YÖKDİL (bilgisayar tabanlı) aynı formatta, sonuç aynı gün açıklanır. 2027 takvimi (hazırlık sitelerinden,
  ÖSYM'den doğrulanmalı): Sosyal 29.05.2027, Sağlık 30.05.2027, Fen 05.06.2027.
- Kullanım amaçları: lisansüstü başvuru (çoğu programda 55), doçentlik (55), akademik kadro/ yabancı dil tazminatı.
  Eşikler kurum yönetmeliğine göre değişir; uygulama hedef puanı kullanıcı seçimine bırakır, ön ayar olarak sunar.

Kaynaklar: sinavtime.com, rehberpanda.com, posta.com.tr, ÖSYM sınav takvimi.

## 2. Rakip Analizi

| Uygulama | Güçlü yan | Eksik |
|---|---|---|
| YDS Forge, YDS Kelime Kartları, YDS Pro | Aralıklı tekrar, binlerce kelime | Alan ayrımı zayıf, puan odaklı değil |
| YDS+ | ÖSYM dokümanları, AI kişiselleştirme | YDS ağırlıklı, çeldirici analizi yok |
| YDS/e-YDS Çıkmış Sorular | Gerçek sorular | Sadece cevap anahtarı + çeviri |
| MODADİL YÖKDİL Sosyal, UzmanYÖKDİL | Alan bazlı içerik | Eski arayüz, adaptif değil |
| Quiz – YDT YDS YÖKDİL | AI soru üretimi | Pedagojik geri bildirim sığ |

**Fark yaratacağımız yer:** (1) Alan bazlı (Fen/Sağlık/Sosyal) içerik, (2) her şık için "neden yanlış"
çeldirici koçu, (3) her şeyin tahmini YÖKDİL puanı ile ifade edilmesi, (4) gerçek 80 soru / 180 dk
formatına birebir uyan deneme ve zaman stratejisi, (5) e-YÖKDİL tarihine göre geri sayım ve plan.

## 3. Aşamalar

### Faz 1 — YÖKDİL format çekirdeği ✅ tamamlandı
- `QuestionCategory` ağırlıkları YÖKDİL dağılımına (toplam 80) çekilir; `paragraphCompletion` ve
  `readingComprehension` eklenir; `dialogueAndRestatement` YÖKDİL dışı işaretlenir.
- `YokdilExamBlueprint`: bölümler, soru aralıkları, önerilen süre bütçesi (180 dk).
- `YokdilExamCalendar` + `CalculateDaysUntilExamUseCase`: alana göre e-YÖKDİL tarihine geri sayım.
- Adaptif teşhis ve haftalık check-in, diyalog yerine paragraf tamamlama / okuma kullanır.

### Faz 2 — Alan bazlı içerik 🟡 devam ediyor
- Her alan için paragraf tamamlama ve okuma parçası soruları (tam çeldirici açıklamalı).
- Çeviri soruları yön etiketi (EN→TR / TR→EN).
- Alan kelime listeleri (Fen / Sağlık / Sosyal), 3D kelime kartlarına bağlı.
- ✅ Paragraf tamamlama + okuma parçaları (alan başına 1 metin), TR→EN çeviri soruları.
- ✅ Her alan için 5 boşluklu Cloze metni (deneme sınavında bütün ve sıralı gelir) + alan başına 2 cümle tamamlama.
- ⏳ Sıradaki: alan başına 2. cloze metni, anlam bütünlüğünü bozan cümle ve okuma parçası çoğaltma, alan kelime listeleri.

### Faz 3 — YÖKDİL Deneme Sınavı ✅ tamamlandı
- Blueprint'e göre 80 soruluk tam deneme ve 20 soruluk "çeyrek deneme" (orantılı).
- Bölüm bazlı süre takibi; sınav sonrası bölüm karnesi ve "boş bırakma kaybı" (yanlış götürmez kuralı).
- Contract + ViewModel + Screen (MVI/UDF).
- ✅ Deneme geçmişi (son 50 kayıt), puan trendi (önceki denemeye göre fark, en iyi, son 3 ortalaması, mini grafik); Pano kartında son puan.
- ✅ Gerçek uygulama kabuğu (RootContainerView): onboarding → 5 sekme (Pano / Röntgen / Kelime / Sprint / Hatalar).

### Faz 4 — Sınav stratejisi ve hedef 🟡 kısmen
- Hedef ön ayarları (Lisansüstü 55, Doçentlik 55, Akademik kadro 65, Tazminat 70+…) ve puan açığına göre günlük reçete.
- ✅ Hedef ön ayarları onboarding'de; hedef, kullanıcının seçtiği amaca göre korunur (artık otomatik yükseltilmez).
- Okuma stratejisi kartları: soru tipine göre (main idea, inference, detail, vocabulary in context).

### Faz 5 — Sonraki adımlar (backlog)
- Uzak içerik senkronu (JSON DTO), Android Compose eşleniği, bildirim planlayıcı, abonelik (StoreKit).

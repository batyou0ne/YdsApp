# YÖKDİL Uygulaması: Hata Taraması ve Geliştirme Analizi

Tarih: 12 Aralık 2026 · Kapsam: `main` (deneme sınavı, deneme geçmişi ve cloze içeriği merge edildikten sonra)

## 1. Bu turda bulunan ve düzeltilen hatalar

| # | Hata | Etkisi | Düzeltme |
|---|------|--------|----------|
| 1 | **Tekrar denemelerde hep aynı sorular geliyordu.** `BuildYokdilMockExamUseCase` "çözülmemiş önce" kuralını destekliyordu ama ViewModel çözülen soruları hiç iletmiyordu. Haftalık check-in'de de aynı durum vardı. | Kullanıcı ikinci denemede aynı soruları ezberden çözüyor, tahmini puan şişiyordu. | Deneme ve check-in kayıtları artık soru kimliklerini saklıyor (`questionIds`, eski kayıtlarla uyumlu, isteğe bağlı alan). Seçimde önce **görülmemiş** sorular, sonra kullanıcının alanı geliyor. |
| 2 | **Sınav süresi arka planda donuyordu.** Sayaç her saniye 1 azaltılıyordu; uygulama arka plana alınınca süre durdu. | Gerçek sınav temposu bozuluyordu, süre kolayca uzatılabiliyordu. | `ExamDeadline`: kalan süre **bitiş anından** hesaplanıyor (deneme + haftalık check-in). Süre arka planda dolduysa ilk tick'te otomatik teslim ediliyor. |
| 3 | **Boş bırakılan sorular, kullanıcı seçmediği bir şıkla kaydediliyordu.** Deneme ve check-in, boş soruyu "ilk çeldiriciyi seçmiş" gibi Hata Kumbarası'na yazıyordu. | Kumbarada "YANLIŞ ŞIK (A)" gibi gerçek olmayan bilgi; yanlış tuzak açıklaması. | Yeni `recordSkippedQuestion`. Kumbara "BOŞ BIRAKILDI" gösteriyor, açıklama boş bırakmanın puan maliyetini (ortalama 0.25 puan) anlatıyor. Günlük reçete metni de ayrıldı. |
| 4 | **Yeni kullanıcı 4 sahte hatayla başlıyordu.** Seed hatalar gerçek kumbaraya yükleniyordu; kumbara boşalınca da geri geliyordu. | Hiç soru çözmemiş kullanıcıya "4 hata" gösteriliyordu; puan geri kazanım hesabı yanlıştı. | Kumbara boş başlıyor, eski sürümden kalan seed kayıtları temizleniyor. ViewState varsayılanı da boş. |
| 5 | **Yeni kelime kartları mevcut kullanıcılara hiç gelmiyordu.** Kayıtlı kart listesi seed'in tamamını eziyordu. | İçerik güncellemeleri ve düzeltmeleri eski kullanıcılara ulaşmıyordu. | `DefaultVocabularyRepository.merge`: güncel seed içeriği + kayıtlı ustalık ilerlemesi. |
| 6 | Deneme sonucu çift teslimde iki kez kaydedilebiliyordu (süre bitişi + dokunuş aynı anda). | Geçmiş ve trend bozuluyordu. | Teslim için yeniden giriş koruması (önceki turda). |
| 7 | Hata Kumbarası başlığı kesiliyordu ("Hata Kumbarası & Tuz…"). | Görsel. | Başlık iki satıra izin veriyor. |

Test kapsamı: 98 → **105 test**. MicroSprint, SentenceXRay ve Vocab3D presentation katmanları SwiftPM test paketine eklendi; daha önce hiç derlenip test edilemiyorlardı.

## 2. Açık bulgular (öncelik sırasıyla)

### P0: Yayın öncesi zorunlu
1. **Ödeme gerçek değil.** "Pro'ya geç" düğmeleri (`upgradeSubscription`, 16 çağrı noktası) aboneliği doğrudan profile yazıyor; StoreKit yok. Herkes ücretsiz Pro olabiliyor. → StoreKit 2 + `EntitlementRepository` (Domain protokolü), makbuz doğrulama, geri yükleme.
2. **İçerik hacmi yetersiz.** Havuz 115 soru (72'si pratik). Tam denemede her alan için yalnızca ~34 soru kendi alanından geliyor, **6 soru eksik**. 2 tam denemeden sonra sorular tekrar ediyor. Gerçekçi hedef: alan başına en az 3 tam deneme, yani ~240 soru/alan.
   - Öncelikli açıklar: TR→EN çeviri (alan başına 1), okuma (alan başına 3 soru / 1 metin), anlam bütünlüğünü bozan cümle (alan başına 2), cloze (alan başına 1 metin).
   - Kelime kartı 36, Cümle Röntgeni 20 öğe.
3. **Sınav takvimi tahmini.** e-YÖKDİL 2026/2027 tarihleri hazırlık sitelerinden alındı. ÖSYM ile doğrulanmalı ve uzaktan güncellenebilir olmalı.

### P1: Mimari ve veri
4. **Tüm kalıcı veri UserDefaults'ta JSON olarak tutuluyor.** Puan olayları (`score_events`) sınırsız büyüyor. → SwiftData/SQLite (repository protokollerinin arkasında; Domain değişmez), olaylara saklama sınırı.
5. **Kullanılmayan kod: yaklaşık 3.700 satır.** Glow* mock kabuğu (`GlowAppShellView`, `GlowHomeScreen`, `GlowLessonsListScreen`, `LessonDetailScreen`, `PracticeQuizScreen`, `GlowMockData`) artık uygulamadan erişilemiyor. → Kaldırılmalı.
6. **Eski veri göçü yok.** Düzeltmeden önce kaydedilmiş "boş" hatalar uydurma şıkla kalmaya devam ediyor. Eski onboarding'den kalan şişirilmiş hedef puan (ör. 92.75) da düzeltilmiyor. → Bir defalık göç adımı veya profilde "hedefi yeniden seç" önerisi.
7. **Domain'de doğrudan `Date()` varsayılanları var** (skor motoru, check-in). Test edilebilirlik için saat enjeksiyonu (`now`) yaygınlaştırılmalı.

### P2: Ürün ve UX
8. **Okuma stratejisi kartları** (main idea / inference / detail / vocabulary in context) henüz yok. Okuma, puanın %23'ünü taşıyan bölüm.
9. **Erişilebilirlik:** 131 yerde `.font(.system(size:))` sabit boyut kullanılıyor; Dynamic Type'a uymuyor.
10. **Bildirimler** yalnızca haftalık check-in için var. Sınav geri sayımı (30/7/1 gün) ve günlük reçete hatırlatması eksik.
11. **Pano:** "Puan Sıçraması 82.75 ➔ 82.75 (+0.00)" ile "+0.25 puan" yan yana duruyor. İkisi farklı ölçüm (başlangıç → bugün ile bugünkü kazanç) ama etiketler bunu anlatmıyor.
12. **Sheet animasyonu sırasında yapılan dokunuşlar** (soru haritasında "Denemeyi Bitir") boşa gidiyor. Sistem davranışı, ama süre baskısı altında kullanıcıyı şaşırtabilir.

### P3: Platform
13. Android (Jetpack Compose) eşleniği başlamadı. Domain ve Contract'lar 1:1 taşınabilir durumda.
14. Uzak içerik senkronu (`RemoteSyncClient`) var ama gerçek bir uç noktaya bağlı değil.

## 3. Önerilen sıradaki adımlar
1. Glow* kodunu temizle (P1-5): risksiz, derleme süresini ve kafa karışıklığını azaltır.
2. İçerik: alan başına 2. cloze metni, 2. okuma metni, +3 TR→EN çeviri, +2 anlam bütünlüğünü bozan cümle (P0-2).
3. Okuma stratejisi kartları + okuma sorularına strateji etiketi (P2-8).
4. StoreKit 2 entegrasyonu (P0-1).
5. SwiftData'ya geçiş ve veri göçü (P1-4, P1-6).

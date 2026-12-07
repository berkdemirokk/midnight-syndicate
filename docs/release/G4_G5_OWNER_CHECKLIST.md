# G4/G5: Sahibin tarihli yayın listesi (Street Empire 1.0)

Plan: `docs/superpowers/plans/2026-12-07-release-to-90.md` Track G ve bölüm 3 (hafta takvimi).
Adım numaraları `RELEASE_CHECKLIST.md` tablosundaki numaralardır. Hazırlandı: 2026-12-07. Hiçbir adım ajan tarafından
yapılmadı. Tarihler planın varsayımıdır; cihaz verisi veya Apple incelemesi gecikirse sadece G kayar.

Değişmeyen kurallar: bağımsız puan 90 altındaysa mağazaya gönderim yok. "App Store'a hazır" ancak imzalı gerçek iOS
build + gerçek iPhone testinden sonra söylenir. Bundle id `com.berkdemirok.midnightsyndicate` ve kayıt klasörü
değişmez. Para, sözleşme, yayın, tag push ve "Submit" sadece sende.

## Hafta 1 (8-14 Aralık)

- [ ] **Adım 3 / G1**: Marka araması (TURKPATENT, TMview/EUIPO, USPTO, WIPO), sınıf 9 ve 41. Rehber ve kayıt tablosu:
      `docs/release/G1_NAME_TRADEMARK_SEARCH.md`. Mağaza adını seç (en çok 30 karakter).
- [x] **Adım 33**: IAP kararı verildi (2026-12-07): "Ücretsiz, buton kalksın". 1.0 ücretsiz, uygulama içi satın alma
      yok; mağaza butonunu ui-polish oturumu tüm build'lerden kaldırıyor (G2 bölüm 0, BLOCKERS B24).
- [x] Gelir modeli kararı (2026-12-07, "Evet, B olsun"): 1.0 ücretsiz, satın alma yok; 1.1'de sadece görsel satın
      alımlar (boya, jant, araba paketi; asla güç satılmaz). Reklam yok, gizlilik etiketi "Data Not Collected" kalır.
      ROADMAP.md "After 1.0".
- [ ] **Adım 6**: App Store Connect'te uygulama kaydını aç (adı ayırır). Alanlar: G2 bölüm 1.
- [ ] **Adım 4**: Mac yolu kararını yaz (şu an fiilen GitHub macOS runner; tek satır not yeter).
- [ ] PR #18'i incele/birleştir (planın 1. hafta hedefi).

## Hafta 2 (15-21 Aralık)

- [ ] **Adım 19**: Son build-ios çalışmasının logunda `xcodebuild -version` satırına bak (Xcode 26 / iOS 26 SDK kuralı).
- [ ] **Adım 36 (build 2)**: Lead "aday hazır" deyince `ios-release-N` tag'ini sen push'la; TestFlight'a düşsün.
- [ ] **Adım 22**: Test edeceğin iPhone(lar)ın listesi: model, iOS sürümü, boş alan.
- [ ] **Adım 29, 31, 32**: Yaş derecelendirme, App Privacy (Data Not Collected), export compliance formlarını G2
      bölüm 2-4'e göre doldur. Çıkan yaş sınırını ve tarihi G2'ye yaz.
- [ ] Fiyat: Free. In-App Purchases sayfasında ürün açma; Paid Apps sözleşmesi bu sürüm için gerekmez.

## Hafta 3 (22-28 Aralık)

- [ ] **Adım 23**: 20+ dakikalık ısınma oturumları (Low, sonra Medium), şarjsız, ekran açık; JSON'u lead'e ver.
      Prosedür: RELEASE_CHECKLIST "Real-device test procedure". (Adım 24'ü ajan yazar.)
- [ ] Build 2'de ana menüde mağaza butonu olmadığını telefonda gör.

## Hafta 4 (29 Aralık - 4 Ocak)

- [ ] Checkpoint 2 puanını gör (hedef >= 80). 90 altı kalan maddeler listesi gelir; karar sende.

## Hafta 5 (5-11 Ocak)

- [ ] Build 3'ü telefonda dene, ikinci cihaz raporu.
- [ ] **Adım 26 / G3**: Son build'den çekilen TR+EN ekran görüntülerini onayla (`G3_STORE_SCREENSHOT_SHOTLIST.md`),
      App Store Connect'e yükle. Adım 28: 1024 ikon.
- [ ] **Adım 25**: Mağaza metinlerini (TR+EN) onayla: `docs/store/APP_STORE_METADATA.md`. Araç adları yeni (wave 10)
      adlarla uyuşuyor mu bak.
- [ ] **Adım 37 / G4**: Internal TestFlight: kendini ve en çok birkaç kişiyi ekle, geri bildirimleri topla.

## Hafta 6 (12-18 Ocak)

- [ ] Checkpoint 3 bağımsız puan. **90 altındaysa burada dur**; aşağıdaki adımlar beklemeye geçer.
- [ ] **Adım 38 / G4**: External TestFlight grubu; ilk build Beta App Review'a gider (sen gönderirsin).
- [ ] **Adım 39**: TestFlight build tarihlerine bak (90 günde dolar).
- [ ] **Adım 40 / G5**: Son kanıt incelemesi: RELEASE_CHECKLIST'teki her satırın kanıtı var mı; git/no-go kararı.
- [ ] **Adım 41**: Submit for Review (sadece sen).
- [ ] **Adım 42**: Onaydan sonra yayınla (manuel yayın seçeneği önerilir).

## Hazır olanlar (tekrar yapma)

- Gizlilik ve destek sayfaları yayında (B22): privacy.html, support.html.
- Apple Developer üyeliği ve imzalama sırları var; ios-release-1 imzalı build başarılı (adım 5, 20, 21, 36).
- İkon (adım 14), mağaza metin taslakları (adım 25), eski ekran görüntüsü seti (yenilenecek).

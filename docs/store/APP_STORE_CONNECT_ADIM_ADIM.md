# App Store Connect: adım adım giriş rehberi (Street Empire 1.0)

Hazırlayan: Claude, 2026-11-29. Bu dosya sadece rehberdir; App Store Connect'e hiçbir şey girilmedi, hiçbir sözleşme
kabul edilmedi. Hesap açma, sözleşme kabulü, fiyat, banka/vergi bilgisi ve "Submit" düğmesi sahibine aittir.
Metinlerin tamamı: `docs/store/APP_STORE_METADATA.md` (EN + TR). Ekran görüntüleri: `docs/release/screenshots/iphone_6_9/`.

## 0. Başlamadan önce gerekenler (sahibin elinde olmalı)

| Gereken | Durum | Not |
|---|---|---|
| Apple Developer Program üyeliği (yıllık ücretli) | sahip | Üyelik olmadan uygulama kaydı ve TestFlight olmaz. |
| Team ID | boş | Developer hesabında "Membership" sayfasında yazar. `game/export_presets.cfg` içindeki `application/app_store_team_id` alanına girilecek (gizli değil, imza dosyaları repoya girmez). |
| Mağaza adı | karar verilmedi | Aday: **Street Empire Racing** (20 karakter). Yedek: **Street Empire: Istanbul Racing** (30). "Street Empire" tek başına dolu olabilir (docs/brand/NAME_CHECK.md). Marka araştırması yapılmadı. |
| Gizlilik politikası URL'si | yok | Zorunlu. Metin hazır: `docs/store/PRIVACY.md` bölüm 2. Herkese açık bir adreste yayınlanmalı (seçenek: repo zaten açık, GitHub Pages ile yayınlanabilir; yayınlama kararı sahibin). |
| Destek URL'si | yok | Zorunlu. Metin hazır: `docs/store/SUPPORT.md` (iletişim e-postasını sahibin eklemesi gerekiyor). |
| Telif satırı | yok | Örnek: `2026 <yasal ad soyad veya şirket>` |

## 1. Bundle ID kaydı (developer.apple.com → Certificates, Identifiers & Profiles → Identifiers → +)

- Tür: **App IDs** → **App**
- Description: `Street Empire`
- Bundle ID: **Explicit** → `com.berkdemirok.midnightsyndicate`
  (Değiştirme: eski adla kaldı çünkü iOS kayıtları bu kimliğe bağlı. Oyunda ve export ayarında bu kimlik var.)
- Capabilities: hiçbir şey işaretleme (Game Center, push, iCloud yok).

## 2. Yeni uygulama (App Store Connect → Apps → + → New App)

| Alan | Gir |
|---|---|
| Platforms | iOS |
| Name | seçtiğin mağaza adı (öneri: `Street Empire Racing`) |
| Primary Language | English (U.S.) — sonra Türkçe yerelleştirme eklenecek |
| Bundle ID | `com.berkdemirok.midnightsyndicate` |
| SKU | `STREETEMPIRE001` (sadece senin için iç kod, istediğin olabilir) |
| User Access | Full Access |

Ad "zaten kullanılıyor" derse yedek adı dene.

## 3. App Information (sol menü)

| Alan | EN | TR (Localization: Turkish ekle) |
|---|---|---|
| Subtitle | `Offline night street racing` | `Çevrimdışı gece sokak yarışı` |
| Primary Category | Games → Racing | |
| Secondary Category | Games → Action | |
| Content Rights | "Yes, it contains third-party content" → "I have the rights" | Oyunda CC0 ve CC BY 4.0 lisanslı modeller/sesler var; hepsi `THIRD_PARTY_LICENSES.md` içinde, CC BY isimleri oyunun Ayarlar → Hakkında ekranında. |
| Age Rating | aşağıdaki bölüm 4 | |
| Privacy Policy URL | yayınladığın gizlilik adresi | |

## 4. Age Rating anketi (önerilen cevaplar, son karar senin)

Not: `docs/store/AGE_RATING.md` içindeki "polis kovalamacası yok" cümlesi yanlış; oyunda polis kovalamacası var.

| Soru (form ifadesi farklı olabilir) | Cevap |
|---|---|
| Cartoon or Fantasy Violence | None |
| Realistic Violence | Infrequent/Mild (araba çarpışmaları ve kurgusal polis kovalamacası; yaralanan insan, kan, silah yok) |
| Prolonged Graphic or Sadistic Violence | None |
| Profanity or Crude Humor | None |
| Mature/Suggestive Themes | None |
| Horror/Fear Themes | None |
| Medical/Treatment Information | None |
| Alcohol, Tobacco, or Drug Use | None |
| Simulated Gambling | None |
| Sexual Content or Nudity | None |
| Contests | None |
| Unrestricted Web Access | No |
| User-Generated Content / Messaging | No |
| Advertising | No |
| In-App Purchases | No (1.0 ücretsiz, satın alma yok) |
| Loot Boxes | No |

Çıkan yaş sınırını not al (`docs/store/AGE_RATING.md` sonundaki TODO satırı).

## 5. Pricing and Availability

- Fiyat: **Free** (sahip kararı 2026-12-07: "Ücretsiz, buton kalksın"). Uygulama içi satın alma yok, In-App Purchases sayfasında ürün açılmaz; "Paid Apps" sözleşmesi, vergi ve banka bilgisi bu sürüm için gerekmez. IAP ileride bir sürümde dönebilir.
- Availability: tüm ülkeler veya seçtiklerin.

## 6. App Privacy (Privacy Nutrition Label)

- "Do you or your third-party partners collect data from this app?" → **No, we do not collect data from this app**
- Sonuç: **Data Not Collected**. Tracking: **No**.
- Gerekçe: oyun çevrimdışı, hesap, reklam, analitik yok (`docs/store/PRIVACY.md` bölüm 1).
- 1.0'da satın alma yok, "Purchases" toplanmıyor. IAP ileride eklenirse bu etiketi yeniden yanıtla; güncel formu oku, tahmin etme.

## 7. Sürüm sayfası (iOS App → 1.0 Prepare for Submission)

Her iki dil için (EN ve TR) metinleri `docs/store/APP_STORE_METADATA.md` dosyasındaki kod bloklarından kopyala:

| Alan | Nereden |
|---|---|
| Screenshots → iPhone 6.9" Display | `docs/release/screenshots/iphone_6_9/01…07.png` (2868x1320, yatay). İlk 3'ü en önemlisi: 01, 02, 03. |
| Promotional Text | "Promotional text" / "Tanıtım metni" |
| Description | "Description" / "Açıklama" |
| Keywords | "Keywords" / "Anahtar kelimeler" |
| Support URL | destek adresin |
| Marketing URL | https://berkdemirokk.github.io/midnight-syndicate/ (15 Aralık 2026'da girildi) |
| Version | `1.0` |
| Copyright | `2026 <yasal ad>` |
| What's New | ilk sürümde istenmez; isterse "What's new in 1.0" metni |

**Build:** henüz yüklenmedi. Build için Team ID girildikten sonra `ios-release-*` etiketiyle CI (build-ios.yml) veya bir Mac'te Xcode ile yüklenir; önce TestFlight'ta kendi iPhone'unda denemen gerekir.

**App Review Information:**
- Sign-in required: **No**
- Contact: ad, telefon, e-posta (senin)
- Notes: `The game is fully offline and needs no account. Landscape only. Touch controls: the car accelerates by itself; steer with the left pads, brake/nitro/drift on the right.`

**Export Compliance** (build yüklenince sorulur): "Does your app use encryption?" → **No** (özel şifreleme yok; Info.plist'te `ITSAppUsesNonExemptEncryption = false`).

## 8. Göndermeden önce son kontrol (sıra önemli)

1. Team ID'yi export ayarına gir → build al → TestFlight'a yükle.
2. Kendi iPhone'unda 10 dakika oyna: akıcılık, ısınma, dokunmatik his, ses (`docs/research/lookdev/PRODUCTION_PLAN.md` bölüm 5 listesi).
3. Mağaza adı ve marka kontrolü.
4. Gizlilik ve destek sayfaları yayında mı?
5. Ekran görüntüleri son sürümle aynı mı?
6. Ancak sonra **Add for Review → Submit**.

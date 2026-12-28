# Privacy policy: 1.3.0 additions (draft for the owner)

The published page (`docs/pages/privacy.html`, live at the address in `docs/release/G2_APP_STORE_CONNECT_SHEET.md`) covers 1.1.0 and 1.2.0 and says "no analytics" and "no purchases". 1.3.0 changes two things. The owner reviews this text, adds it to the page and publishes it; nothing here is published by the build.

## English

**Version 1.3.0**

Career, daily race, quick race and free drive work without a connection. Online racing, invitations and the ranking use Apple's Game Center as in 1.2.0.

Optional one-time purchases (cars and paint colours) go through Apple. Apple takes the payment and keeps the purchase record. We receive no payment details. The game saves which packs you own on your device.

*Only if anonymous usage data is switched on in a later build:* the game can send anonymous usage data: when a race starts, ends or is left, when the shop opens, how far the career has got (races run, chapter, days since the first start) and short error reports (the error message and where in the game's code it happened). It contains no name, Game Center id, number plate text, device id or advertising id, and it is not used for tracking or advertising. It is sent to [service name, e.g. PostHog, EU servers] and kept for [period]. You can turn it off in Settings > Share anonymous data.

## Türkçe

**Sürüm 1.3.0**

Kariyer, günün yarışı, hızlı yarış ve serbest sürüş bağlantısız çalışır. Online yarış, davet ve sıralama 1.2.0'daki gibi Apple'ın Game Center hizmetini kullanır.

İsteğe bağlı tek seferlik satın almalar (arabalar ve boya renkleri) Apple üzerinden yapılır. Ödemeyi Apple alır ve satın alma kaydını saklar. Bize ödeme bilgisi gelmez. Oyun, sahip olduğunuz paketleri cihazınızda saklar.

*Yalnızca sonraki bir derlemede anonim kullanım verisi açılırsa:* oyun anonim kullanım verisi gönderebilir: yarışın başladığı, bittiği veya bırakıldığı an, mağazanın açılması, kariyerin ne kadar ilerlediği (koşulan yarış, bölüm, ilk açılıştan bu yana gün) ve kısa hata kayıtları (hata mesajı ve oyunun kodunda nerede olduğu). İçinde ad, Game Center kimliği, plaka yazısı, cihaz kimliği veya reklam kimliği yoktur; takip ya da reklam için kullanılmaz. [Servis adı, ör. PostHog, AB sunucuları] hizmetine gönderilir ve [süre] saklanır. Ayarlar > Anonim veri paylaş ile kapatabilirsiniz.

## App Store Connect privacy answers once data is sent

- Usage Data > Product Interaction: collected, not linked to the user, not used for tracking, purpose Analytics.
- Diagnostics > Crash Data and Other Diagnostic Data: collected, not linked, not used for tracking, purpose App Functionality / Analytics.
- `ios/PrivacyInfo.xcprivacy` then needs the same two types (NSPrivacyCollectedDataTypeProductInteraction, NSPrivacyCollectedDataTypeCrashData / OtherDiagnosticData), linked false, tracking false.
- While `COLLECT` in `src/measure.ts` is empty (as in this branch), nothing is collected and the 1.2.0 answers stand.

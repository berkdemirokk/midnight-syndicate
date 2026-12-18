# Privacy: App Privacy label, policy text and privacy manifest

[The public page](https://berkdemirokk.github.io/midnight-syndicate/privacy.html) still describes an offline game with a store. The replacement below is a draft for review. The four in-game summaries cover the store and optional multiplayer.

## 1. App Privacy "nutrition label" answers

Recheck the privacy answers before submitting this build. The old offline-only answers predate multiplayer.

Reasons, from the code as it stands (a code search, not a network capture):

- Optional multiplayer uses ENet for peer-hosted races. Internet hosting also requests a router port via UPnP. See game/net/net_session.gd.
- Support and privacy links open in the system browser.
- StoreKit handles purchases. The local save records entitlements and recent transaction identifiers. Check the final privacy answers against the signed build.
- Save and settings data stay on the device. game/core/game_state.gd and game/core/settings.gd write local files; they do not send anything.
- The multiplayer flow still needs an iPhone network trace.

Before submission

- Review the public policy and App Store Connect answers against the current build, including purchases and multiplayer.



## 2. Draft for the public privacy page

Keep the current device permissions notice and contact links. Set the effective date when publishing.

### English

Street Empire lets you play Career offline. It does not require an account and contains no advertising or analytics. The store and optional online races use network connections.

On iOS, Apple handles one-time purchases and retains the purchase record. The game stores pack ownership and transaction identifiers on this device to restore access and prevent duplicate rewards. The developer does not receive your payment details.

Career progress, garage choices and settings are stored locally. Removing the app removes its local data. You can restore eligible purchases with the same Apple Account.

Online racing is optional. When you host or join, devices exchange IP addresses, nicknames, car positions and results. Race data is unencrypted. Internet hosting requests a temporary port on your router. The invite code contains your IP address. Share it only with people you trust.

[Contact support](https://github.com/berkdemirokk/midnight-syndicate/issues)

### Turkish

Kariyeri çevrimdışı oynayabilirsiniz. Oyunda hesap, reklam veya analiz hizmeti yoktur. Mağaza ve isteğe bağlı çevrimiçi yarışlar ağ bağlantısı kullanır.

iOS’ta tek seferlik satın alımları Apple işler ve satın alma kaydını tutar. Oyun, erişimi geri yüklemek ve aynı ödülün iki kez verilmesini önlemek için paket sahipliğinizi ve işlem kimliklerini cihazda saklar. Ödeme bilgileriniz geliştiriciye iletilmez.

Kariyer ilerlemeniz, garaj tercihleriniz ve ayarlarınız cihazda saklanır. Uygulamayı sildiğinizde yerel veriler de silinir. Uygun satın alımları aynı Apple Hesabı ile geri yükleyebilirsiniz.

Çevrimiçi yarış isteğe bağlıdır. Oda kurunca veya katılınca cihazlar IP adresi, takma ad, araç konumu ve sonuçları paylaşır. Yarış verileri şifrelenmez. İnternette oda kurarken oyun yönlendiriciden geçici bir bağlantı noktası ister. Davet kodu IP adresinizi içerir. Kodu yalnızca güvendiğiniz kişilerle paylaşın.

[Destek](https://github.com/berkdemirokk/midnight-syndicate/issues)

## 3. Privacy manifest (PrivacyInfo.xcprivacy): what is checked and what is not verified

### What game/export_presets.cfg contains now (checked by reading the file)

The file has two presets: "Windows Desktop" and "iOS" (preset.1). The checklist (step 13) says the iOS preset is drafted. It exists in the file, and a dry export ran on Windows (docs/release/IOS_EXPORT_NOTES.md section 7). The owner should check it on the Mac.

The iOS preset's privacy block holds only:

- `privacy/camera_usage_description=""`
- `privacy/microphone_usage_description=""`
- `privacy/photolibrary_usage_description=""`

All three are empty. The game requests no camera, microphone or photo library access, so empty strings match.

Searching the file for "privacy" finds nothing else. The preset does not set:

- `privacy/tracking_enabled`
- `privacy/tracking_domains`
- `privacy/collected_data/*`
- any `*_access_reasons` key

Other iOS preset values present in the file, for reference: bundle identifier `com.berkdemirok.midnightsyndicate`, minimum iOS 16.0, arm64, `application/app_store_team_id=""` (empty, owner must fill it). The export path is `../build/ios/StreetEmpire.ipa`. The template writes `ITSAppUsesNonExemptEncryption` = false; the duplicate in the preset was removed on 2026-11-28 (IOS_EXPORT_NOTES.md section 7).

### What Godot iOS exports typically need (not verified here)

docs/research/07-ios-release-and-ci.md records that Godot 4.7 exposes `privacy/` keys for tracking, tracking domains, collected data and five required-reason API groups. The five groups are believed to be: file timestamp, system boot time, disk space, active keyboard, and user defaults. The exact key names and which of them the engine itself needs must be read from the Godot 4.7 iOS preset UI. The research file says it could not confirm whether Godot writes PrivacyInfo.xcprivacy itself.

Reason codes for each group come from Apple's required-reason API list. They were not checked in this work because the Apple page could not be read.

### Owner or lead to verify in the exported Xcode project (NOT verified here)

1. Export the iOS project on a Mac (RELEASE_CHECKLIST.md step 18). Godot writes PrivacyInfo.xcprivacy from the preset. The build-ios.yml workflow adds the two keys Godot leaves out (NSPrivacyTrackingDomains and NSPrivacyCollectedDataTypes, both empty) and runs plutil -lint.
2. Read the file: the declared tracking flag (expected No), the collected data types (expected none), and the required-reason API entries (IOS_EXPORT_NOTES.md section 7).
3. Compare the declared reason codes with what the engine and game actually call. Apple rejects uploads that use a listed API category without a declared reason.
4. Confirm the key ITSAppUsesNonExemptEncryption appears exactly once in the exported Info.plist, with the value false (the Godot template writes it).
5. Note: the Xcode build and upload checks are the real test. Nothing in this document is an upload result.

No claim is made here that the privacy manifest is complete or correct. Status: not verified.

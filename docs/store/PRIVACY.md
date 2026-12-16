# Privacy: App Privacy label, policy text and privacy manifest

Status: DRAFT for owner approval. Nothing is published. The privacy policy must be hosted at a public URL by the owner (RELEASE_CHECKLIST.md step 30).

## 1. App Privacy "nutrition label" answers

Recheck the privacy answers before submitting this build. The old offline-only answers predate multiplayer.

Reasons, from the code as it stands (a code search, not a network capture):

- Optional multiplayer uses ENet for peer-hosted races. Internet hosting also requests a router port via UPnP. See game/net/net_session.gd.
- Support and privacy links open in the system browser.
- No accounts, sign-in or ads. One-time purchases go through Apple (StoreKit) since 2026-12-15: Apple takes the payment and keeps the purchase record; the game only stores on the device which pack is owned, and nothing reaches us. The answer stays Data Not Collected; the owner confirms it when the build with the store is submitted.
- Save and settings data stay on the device. game/core/game_state.gd and game/core/settings.gd write local files; they do not send anything.
- The multiplayer flow still needs an iPhone network trace.

Before submission

- Review the public policy and App Store Connect answers against the current build, including purchases and multiplayer.



## 2. Privacy policy text (for the owner to host)

Owner: publish these two texts at one public URL, for example as one page with an English and a Turkish section. Replace the contact placeholder before publishing.

### English

Career races work offline. The store uses Apple for one-time purchases. The game saves your pack entitlements on this device. There are no accounts, ads or analytics.

Online races are optional. When you host or join, the devices exchange network addresses, nicknames, car positions and results to run the race. Race traffic is unencrypted. Only share invites with people you trust. Internet hosting asks the router to open a temporary port.

Your progress (career results, cash, garage choices and settings) is saved only on your device, in the app's own storage. We cannot see that data, and deleting the app deletes it.

Questions about this policy: `TODO(owner): contact e-mail address`.

Last updated: `TODO(owner): date`.

### Turkish

Kariyer yarışları çevrimdışı çalışır. Tek seferlik satın alımları Apple işler. Oyun satın aldığınız paketleri cihazınıza kaydeder. Hesap, reklam ve analitik yoktur.

Çevrimiçi yarış isteğe bağlıdır. Oda kurduğunuzda veya bir odaya katıldığınızda cihazlar yarış için ağ adreslerini, takma adları, araç konumlarını ve sonuçları paylaşır. Yarış trafiği şifrelenmez. Daveti yalnızca güvendiğiniz kişilerle paylaşın. İnternetten oda kurduğunuzda oyun yönlendiriciden geçici bir bağlantı noktası açmasını ister.

İlerlemeniz (kariyer sonuçları, nakit, garaj seçimleri ve ayarlar) yalnızca cihazınızda, uygulamanın kendi depolama alanında saklanır. Bu verilere biz erişemeyiz; uygulamayı silmek bu verileri de siler.

Bu politika hakkında sorularınız için: `TODO(owner): iletişim e-posta adresi`.

Son güncelleme: `TODO(owner): tarih`.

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

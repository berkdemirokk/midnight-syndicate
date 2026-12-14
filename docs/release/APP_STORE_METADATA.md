# App Store Connect fields: Street Empire (1.0)

Status: DRAFT for owner approval. Nothing is entered in App Store Connect, published or submitted.
The full store texts (description, promotional text, keywords, "what's new") in English and Turkish live in
docs/store/APP_STORE_METADATA.md. This file does not copy them. It holds the fields that file lacks and the
corrections found while checking the build.

## 1. Names and categories

| Field | English (en-US) | Turkish (tr) | Limit | Note |
|---|---|---|---|---|
| App name | TODO(owner): store name, Street Empire is the in-game brand | same as EN | 30 | "Street Empire" alone may be blocked or confusing next to "Street Empire Life Simulator" on the App Store (docs/brand/NAME_CHECK.md). Candidates: "Street Empire Racing" (20 characters), "Street Empire: Istanbul Racing" (30 characters). Trademark and availability check not done (RELEASE_CHECKLIST.md step 3). |
| Subtitle | Offline night street racing | Çevrimdışı gece sokak yarışı | 30 | Text in docs/store/APP_STORE_METADATA.md. |
| Primary category | Games > Racing | same | | |
| Secondary category | Games > Action | same | | |

Platform: iPhone, landscape only (`UISupportedInterfaceOrientations` = LandscapeLeft, LandscapeRight, verified in the
dry export). iPad is not decided (RELEASE_CHECKLIST.md step 27).

## 2. URLs (owner fills in; nothing is hosted by this repository)

- Support URL: `TODO(owner): public support page or contact page`
- Marketing URL (optional): `TODO(owner): URL or leave empty`
- Privacy policy URL: `TODO(owner): public URL that hosts the policy text in docs/store/PRIVACY.md, section 2`
- Copyright line: `TODO(owner): 2026 <legal name of the copyright holder>`

## 3. Age rating questionnaire: corrections to docs/store/AGE_RATING.md

An older version of docs/store/AGE_RATING.md said "No police pursuit is in the 1.0 feature list". That was wrong for this build and is corrected there. Facts:

- The main menu shows a POLICE PURSUIT button (`menu.pursuit`, ui/menus/main_menu.gd).
- Career events with `"pursuit": true` run the basic police mode: police cars chase the player, the player escapes or
  is busted, and some events ask the player to survive for a set time (race/events.gd). Store copy must not promise
  roadblocks, heat levels, interceptor or SUV units or helicopters.
- Answer the questionnaire with police chases included: fictional police cars chase the player, and a bust ends
  the race with no reward. No weapons and no injury are shown.

Suggested answers (owner confirms each in App Store Connect; the form wording may differ):

| Question | Answer | Basis |
|---|---|---|
| Realistic or cartoon violence | Infrequent or mild | Car collisions and police chases only. No people shown hurt, no blood, no weapons. |
| Prolonged graphic or sadistic violence | None | No gore. |
| Fear or horror themes | None | Night setting is atmosphere only. |
| Simulated gambling, real gambling, contests | None | No wagers, no real-money play. Cash is earned by racing. |
| Unrestricted web access | No | No web view or browser. LAN online code exists but stays off unless `NetConfig.ENABLED` (net/net_config.gd:7, false) is true or the app is launched with `--experimental-online`; iOS users cannot pass that flag. |
| User-generated content, messaging, ads, loot boxes | No | None. |
| In-app purchases | No | Owner decision 2026-12-07: 1.0 is free, no in-app purchases, store button removed from all builds (BLOCKERS B24). |
| Profanity, sexual content, alcohol, tobacco, drugs, medical | None | None found in i18n strings or assets. Owner confirms. |

Expected tier: the result shown by App Store Connect after the owner answers is the only one that counts.
Record it: `TODO(owner): resulting tier and date answered`. The tier names used in AGE_RATING.md are from memory and
unverified.

## 4. App Privacy ("nutrition label")

Answer: Data Not Collected. Tracking: No. Full reasons and conditions are in docs/store/PRIVACY.md, section 1.

Additional facts from the dry export (see docs/release/IOS_EXPORT_NOTES.md, section 7):
- The generated PrivacyInfo.xcprivacy says `NSPrivacyTracking` = false.
- Required-reason API declarations are file timestamp, system boot time and disk space (engine defaults). None is a
  data collection item, so the label is unaffected.
- LAN online is OFF in 1.0. If `NetConfig.ENABLED` is turned on, the label, the policy and
  NSLocalNetworkUsageDescription must all change before that build is submitted.

## 5. Export compliance

`ITSAppUsesNonExemptEncryption` = false is written by the Godot template in the exported Info.plist (verified in the
dry export). The game has no custom cryptography and its LAN code is off in 1.0 (see section 3), so it uses no non-exempt encryption (verify on the exported project). Owner confirms this in App Store
Connect's export compliance questions (RELEASE_CHECKLIST.md step 32).

## 6. Owner checks before any of this is entered

- The store copy in docs/store/APP_STORE_METADATA.md names police pursuits (promotional text, description and what's new, EN and TR). Keep it to what the basic mode shows. Apple expects the description to match the game.
- Interface languages are Turkish, English, Spanish and Catalan (game/core/settings.gd LANGUAGES). The store listing text exists in English and Turkish only; the owner decides whether to add Spanish and Catalan listings.
- The screenshots in docs/release/screenshots/ are outdated and must not be uploaded (README in that folder).
- Bundle ID is `com.berkdemirok.midnightsyndicate` (game/export_presets.cfg:75). It was kept on purpose after the rename to Street Empire, because the iOS save sandbox is tied to the bundle id. Do not change it. Use the same ID in App Store Connect.
- Team ID (`application/app_store_team_id`) is empty. The Godot editor refuses to export the iOS preset until it is
  set, even for an Xcode-project-only export. Owner sets it; it is not a secret, but keep signing files out of git.

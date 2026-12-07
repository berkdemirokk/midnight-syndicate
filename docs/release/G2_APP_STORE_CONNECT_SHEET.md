# G2: App Store Connect fill-in sheet (owner)

Track G2 of `docs/superpowers/plans/2026-12-07-release-to-90.md`. RELEASE_CHECKLIST steps 6, 29, 31, 32, 33 (closed: no IAP).
Prepared 2026-12-07 against main `401e9dca` / this branch. Nothing was entered in App Store Connect, no agreement was
accepted. Click-by-click Turkish walkthrough: `docs/store/APP_STORE_CONNECT_ADIM_ADIM.md`. Store texts:
`docs/store/APP_STORE_METADATA.md`. Field notes: `docs/release/APP_STORE_METADATA.md`. Apple's form wording changes;
where it differs, answer the facts in the "Basis" column, not the wording here.

## 0. IAP decision: CLOSED, free with no in-app purchases (step 33)

Owner decision 2026-12-07, in the owner's words: "Ücretsiz, buton kalksın" (free, remove the button).
- Monetization model (owner decision 2026-12-07, "Evet, B olsun"): 1.0 is free with no in-app purchases; 1.1 adds cosmetic one-time purchases only (paints, rims, car packs; never pay-to-win). No ads in any version, so the App Privacy label stays "Data Not Collected" (re-check the "Purchases" item when 1.1 ships). ROADMAP.md "After 1.0".
- 1.0 is a free app. No in-app purchase products are created in App Store Connect; steps 34-35 are not needed.
- The ui-polish session removes the store button from all builds (BLOCKERS B24). Until that lands, an iOS build from
  CI still shows it: `.github/workflows/build-ios.yml` lines 127-162 add the InAppStore plugin and `main_menu.gd:437`
  shows the button when `IAPService.store_visible()`. Check the next build has no store button before submitting.
- The in-game privacy text (`game/ui/i18n.gd:103`) and the published privacy page already say "no in-app purchases";
  they now match the build and need no change.
- The IAP code in `game/store/` and the products in `iap_catalog.gd` stay in the repository for a later version.
  Turning IAP on later means re-answering App Privacy and the age rating, the privacy text, and `STOREKIT_SANDBOX_TEST.md`.

## 1. App record (step 6)

| Field | Value |
|---|---|
| Platform | iOS |
| Name | from G1 (`docs/release/G1_NAME_TRADEMARK_SEARCH.md`); max 30 characters |
| Primary language | English (U.S.); add Turkish as a localization |
| Bundle ID | `com.berkdemirok.midnightsyndicate` (never change) |
| SKU | any private string, e.g. `streetempire-ios-1` |
| User access | Full access |
| Category | Games > Racing; secondary Games > Action |
| Privacy policy URL | https://berkdemirokk.github.io/midnight-syndicate/privacy.html (B22, live since 2026-12-01) |
| Support URL | https://berkdemirokk.github.io/midnight-syndicate/support.html |
| Copyright | `2026 <owner legal name>` |
| Price | Free (tier 0). No Paid Apps agreement, bank or tax forms needed for 1.0 |
| In-App Purchases | None. Create no products |
| Devices | iPhone only (preset `targeted_device_family=0`); no iPad screenshots then (step 27) |

## 2. App Privacy (step 31): checked against the code on 2026-12-07

Answer: **"No, we do not collect data from this app"** (Data Not Collected). Tracking: **No**.

Code check (grep of `game/` excluding tests):
- No `HTTPRequest`, `HTTPClient`, `WebSocket`, TLS stream, analytics, ads or crash-reporter SDK.
- No device id read (`OS.get_unique_id` not used).
- Online/LAN code is off: `game/net/net_config.gd:8` `ENABLED = false`; only `--experimental-online` turns it on, and
  an iOS user cannot pass command-line flags.
- `OS.shell_open` opens Safari for the support, privacy and Apple terms pages (`settings_menu.gd:239,245`,
  `store_menu.gd:129,132`). The app itself sends nothing.
- Save data stays on the device (`user://`).
- No purchases in 1.0: answer "Purchases" as not collected (no in-app purchases exist).
- `PrivacyInfo.xcprivacy` from the export: `NSPrivacyTracking` false; required-reason APIs are engine defaults (file
  timestamp, boot time, disk space), not data collection (IOS_EXPORT_NOTES.md section 7).

Re-answer before any build that adds analytics, crash reporting, cloud save, leaderboards, sign-in or online play.

## 3. Age rating questionnaire (step 29)

Police chases ARE in 1.0 (`menu.pursuit` in the main menu; career events with `"pursuit": true`). A bust ends the race
with no reward. No weapons, no people hurt, no blood.

| Topic | Answer | Basis |
|---|---|---|
| Cartoon or fantasy violence | Infrequent / mild (or None, if the form treats car crashes as non-violent; pick the milder honest one) | Car collisions and police cars ramming/boxing in the player |
| Realistic violence | Infrequent / mild | Realistic-looking cars and police; no injury shown |
| Prolonged graphic or sadistic violence | None | |
| Violent themes / fear / horror | None | Night setting is atmosphere only |
| Profanity or crude humour | None | Checked i18n strings (owner confirms) |
| Sexual content or nudity | None | |
| Alcohol, tobacco, drugs | None | Owner glances at billboards and shop signs in the city (the Shato Steak House sign is a restaurant) |
| Medical or treatment info | None | |
| Simulated gambling | None | Cash only from racing; no wagers |
| Contests | None | |
| Loot boxes / paid random items | None | All products have fixed contents |
| Unrestricted web access | No | No web view; links open Safari |
| User-generated content, chat, messaging | No | |
| In-app purchases | No | Section 0: free, no purchases, store button removed |
| Parental controls / age assurance (new 2025 form items) | None | |

Record the tier App Store Connect computes: `Tier ____ answered on ____`. Only that result counts; nothing here
predicts it. The store copy already names police pursuits (`docs/store/APP_STORE_METADATA.md` lines 37, 49, 73).

## 4. Export compliance (step 32)

- Exported Info.plist has `ITSAppUsesNonExemptEncryption = false` once (Godot template; checked in the dry export,
  RELEASE_CHECKLIST step 17). With this key Apple does not ask the question per build.
- If asked: "Does your app use encryption?" -> **No** / "only exempt encryption". Basis: no custom cryptography, no
  network code active in 1.0; HTTPS links are opened by Safari, not the app; StoreKit (if on) is Apple's own system
  encryption, which is exempt. The engine contains a TLS library (mbedTLS) that 1.0 never uses for a connection.
- France / documentation upload: not needed with the answers above.

## 5. In-app purchases: not in 1.0

Nothing to do. Do not open the In-App Purchases page, do not accept the Paid Apps agreement for this release.
If a later version sells products, the old plan is in `docs/release/STOREKIT_SANDBOX_TEST.md` and BLOCKERS B24/B26.

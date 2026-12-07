# G2: App Store Connect fill-in sheet (owner)

Track G2 of `docs/superpowers/plans/2026-12-07-release-to-90.md`. RELEASE_CHECKLIST steps 6, 29, 31, 32, 33 (34-35 if IAP).
Prepared 2026-12-07 against main `401e9dca` / this branch. Nothing was entered in App Store Connect, no agreement was
accepted. Click-by-click Turkish walkthrough: `docs/store/APP_STORE_CONNECT_ADIM_ADIM.md`. Store texts:
`docs/store/APP_STORE_METADATA.md`. Field notes: `docs/release/APP_STORE_METADATA.md`. Apple's form wording changes;
where it differs, answer the facts in the "Basis" column, not the wording here.

## 0. Decide first: IAP on or off for 1.0 (step 33)

What the code does today:
- `game/store/` (IAPService, five products in `iap_catalog.gd`: `starter_pack`, `premium_car_collection`,
  `legendary_collection`, `exclusive_paint_pack`, `vip_collection`; plus `city_barcelona`, not sold while Barcelona is
  unfinished, B27). Product ids are `com.berkdemirok.midnightsyndicate.<sku>`.
- `.github/workflows/build-ios.yml` lines 127-162 always build the InAppStore plugin and set `plugins/InAppStore=true`
  in the exported preset. So **every iOS build from CI has the store button** (`main_menu.gd:437`,
  `IAPService.store_visible()`), unless that step is changed.
- Never proven: a StoreKit call, a sandbox purchase, restore on a real iPhone (`docs/release/STOREKIT_SANDBOX_TEST.md`).

| | IAP ON in 1.0 | IAP OFF in 1.0 (free, no purchases) |
|---|---|---|
| Revenue | Five one-time products | None in 1.0; IAP can come in 1.1 |
| Extra owner work | Accept the Paid Apps agreement, bank and tax forms; create 5 products with price tier, TR+EN name/description and a review screenshot each; sandbox tester; sandbox purchase + restore on a real iPhone | None |
| Extra code work | Fix the in-game privacy text: `game/ui/i18n.gd:103` `settings.privacy_text` says "no in-app purchases" in all 4 languages, and the published privacy page says the same (comment on line 101). Both must change before an IAP build is submitted | Gate the plugin step in `build-ios.yml` (or skip `plugins/InAppStore=true`) so the store button is hidden; check `docs/store/*` lines that mention purchases |
| Review risk | Higher: Apple tests every product; StoreKit 1 plugin is deprecated; no receipt validation (B26, jailbreak can grant packs) | Lower |
| Age rating / privacy | "In-app purchases: yes"; privacy label still expected Data Not Collected (section 2) | Simplest answers |
| Matches ROADMAP | No (ROADMAP line 29 leans "free with no ads and no purchases for 1.0") | Yes |

Recommendation (owner decides): **OFF for 1.0**, ship IAP in 1.1 after one real sandbox purchase. Reason: the sandbox
path is unproven and the privacy text contradiction would need a fix and a re-publish anyway.
Record: `Decision: ____ (date ____)`.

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
| Price | Free (if IAP off, also no Paid Apps agreement needed) |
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
- If IAP is on: the save keeps only product ids and Apple transaction ids, on the device. Apple processes payment; the
  developer receives no personal data, so this is not "collected" in Apple's sense (data sent off the device to the
  developer or partners). Owner confirms against the current form, which lists "Purchases" as a data type.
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
| In-app purchases | Yes if IAP on, No if off | Section 0 |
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

## 5. Only if IAP is ON (steps 34-35, B24)

1. Agreements, Tax and Banking: Paid Apps agreement + bank + tax (owner accepts; money/legal).
2. In-App Purchases > create 5 **Non-Consumable** products with the exact ids above; TR + EN display name and
   description (texts from the `store.*` i18n keys); price tier; a review screenshot of the store screen
   (take it from TestFlight on a device: the harness scenario `ui_store` uses mock prices and is not a store image).
3. Users and Access > Sandbox testers: one tester Apple ID.
4. Device test from `docs/release/STOREKIT_SANDBOX_TEST.md`: buy one product, delete app, reinstall, Restore.
5. Fix the privacy text (section 0) and re-publish the privacy page before submitting.
6. Attach the products to the version before "Submit for Review".

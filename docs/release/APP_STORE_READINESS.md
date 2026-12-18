# App Store readiness check (2026-11-30, agent/release-qa; refreshed 2026-12-01 at build 3230e15e)

Checked against docs/store/*, docs/release/*, RELEASE_CHECKLIST.md and the code at f4ca1a6d. This is a document check. Nothing was uploaded, entered in App Store Connect or tested on an iPhone. Legal and account steps are NOT done by an agent.

Legend: READY = file/evidence exists in the repo. DRAFT = text exists, owner must approve. OWNER = only the account owner can do it. OPEN = not done.

| item | state | note |
|---|---|---|
| Bundle id `com.berkdemirok.midnightsyndicate` | READY | in game/export_presets.cfg:75; do not change; register the same id in App Store Connect (OWNER) |
| Team ID | OWNER | `application/app_store_team_id` is empty in the preset by design |
| Version 1.0 build 1, min iOS 16.0, iPhone only, landscape | READY | preset; iPad is not decided (checklist step 27) |
| App icon 1024, RGB, no alpha | READY | game/assets/branding/icon_1024.png; owner uploads icon in ASC (step 28) |
| Metadata TR/EN (name, subtitle, promo, keywords, description, what's new) | DRAFT | docs/store/APP_STORE_METADATA.md; owner approval line missing |
| App name "Street Empire Racing" | OWNER | no trademark or availability check done (step 3). Do not claim it is cleared |
| Support URL | READY (owner enters it) | published 2026-12-01: https://berkdemirokk.github.io/midnight-syndicate/support.html (EN/TR, contact via GitHub issues, no e-mail published); owner enters it in ASC |
| Privacy policy URL | READY (owner enters it) | published 2026-12-01: https://berkdemirokk.github.io/midnight-syndicate/privacy.html; the in-game About page shows the text and both buttons (B22) |
| Marketing URL, copyright holder | OWNER | placeholders |
| Privacy manifest (PrivacyInfo.xcprivacy) | PARTLY VERIFIED | Godot writes it from the preset (dry export on Windows, IOS_EXPORT_NOTES.md section 7): tracking false, API reasons for file timestamp, boot time, disk space. NSPrivacyTrackingDomains and NSPrivacyCollectedDataTypes: build-ios.yml adds both; confirm in a real archive on a Mac (step 16). Reason codes not checked against Apple's list |
| App Privacy label "Data Not Collected" | OWNER | draft answer only (step 31). Code has no analytics, ads, crash reporter or network (NetConfig.ENABLED=false) |
| Export compliance | OWNER | `ITSAppUsesNonExemptEncryption=false` written by the Godot template; owner answers in ASC (step 32) |
| Age rating | OWNER | police chases are in the game; draft in docs/store/AGE_RATING.md; owner answers the questionnaire (step 29). No rating is claimed |
| In-app purchases | BLOCKED (owner, only if agent/monetization is merged) | five products on that branch; store copy, App Privacy and age rating notes updated to say so; the owner must create the products in App Store Connect and re-answer both forms; the StoreKit plugin is proven to compile only if the build-iap-plugin workflow is green (docs/release/IAP_AUDIT.md). Without the merge: none, and the old copy applies |
| Licences | READY | THIRD_PARTY_LICENSES.md generated from ASSET_MANIFEST.json; CC BY credits shown in game via game/ui/credits_third_party.txt and credits_panel.gd. `py -3.10 tools/asset_factory.py validate` must stay at 0 failing (run in CI) |
| Brand names | READY by search | no real car make or racing-game name found in game/, docs/store or docs/release outside the banned-name test (game/tests/test_car_brands.gd); the old maker name "Noctra" and the old city name "Arden Bay" were removed from everything a player sees on 2026-12-08; the maker and model names shown now are the display names of game/vehicles/car_brands.gd. The store name itself is unchecked (above) |
| Screenshots 6.9 and 6.1 inch TR and EN | DRAFT | docs/release/screenshots/* : 36 of 36 files from round 3 or the head build 3230e15e (B21 closed); frame 05 garage has known defects (round 4); owner approves before upload (step 26) |
| Preview video | DRAFT | optional for 1.0 (step 43). docs/release/STREET_EMPIRE_gameplay_60s.mp4 (1080p30, 60 s, not in git) is a gameplay reel, not cut to Apple's preview length or size rules |
| Real iPhone test | OPEN | procedure in docs/release/TESTFLIGHT_TEST.md; no iPhone number exists |
| Signed TestFlight build | OWNER | ios-release-1 predates the Street Empire rename; a new `ios-release-N` tag is the owner's call |
| Apple Developer enrollment, agreements, certificates | OWNER | implied by the signed ios-release-1 run; owner confirms |

## Fix suggested to the lead (outside this lane's files)
- docs/store/SUPPORT.md "How to start again" says there is no reset option in menus. Re-check against the current Settings screen before publishing; if a reset exists the text is stale. Not changed here (unverified).
- Claims not allowed yet: "App Store ready", any iPhone fps, any age rating, "trademark cleared", "privacy complete" (RELEASE_CHECKLIST.md "Claims we may NOT make yet").

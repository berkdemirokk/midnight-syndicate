# STREET EMPIRE - iOS release checklist

Status key: **not started** | **drafted** (file exists, never run) | **done** (evidence exists).
Cost key: **free** | **paid** (Apple program $99/yr [S]) | **uses free quota** (GitHub Actions or Codemagic minutes).
macOS: needs macOS for the step (yes/no). Export needs macOS [S]. Preset creation on Windows is unverified.
Tags: [S] = in docs/research/07-ios-release-and-ci.md. [E] = estimate or search snippet. unverified = not in that file.
Bundle identifier: `com.berkdemirok.midnightsyndicate` (fixed; kept after the Street Empire rename, do not change).

## Steps only the account owner can do

- Choose repo visibility (public or private). It changes Actions cost [E].
- Choose the Mac path: GitHub macOS runner, Codemagic (500 min/mo [S]), or a borrowed Mac.
- Choose the app name (Street Empire is the in-game brand; the store name is open). Run the trademark and name check (not done, unverified). The bundle identifier is fixed: com.berkdemirok.midnightsyndicate.
- Enroll in the Apple Developer Program ($99/yr [S]) and accept the agreement [S].
- Create the App Store Connect app record, API keys and any sandbox testers.
- Create the distribution certificate, App Store provisioning profile and GitHub repository secrets [E].
- Approve the roughly 1.28 GB export template download before any CI run that downloads it.
- Trigger every manual workflow run (build-windows, build-ios). Push to the repo.
- Answer the age rating questionnaire, privacy labels and export compliance in App Store Connect [S][E].
- Publish the privacy policy at a public URL (hosting choice is owner's).
- Run the real iPhone tests and the 20+ minute thermal sessions. Decide on any IAP products.
- Invite TestFlight testers, approve each build for external testing, submit for review, press publish [E].

## Still owner-only and open (2026-12-08, lane F)

Agents prepare these and never do them. Release needs an independent score of at least 90 first (67 on 2026-12-08; on 2026-12-14 66.7 and 64.2 for 5be37f7d8).

1. **Yes to tag `ios-perf-1`** on the green CI head of `day/premium-push` (first commit with c5041e6b). It builds AND
   uploads a device-test build to TestFlight: perf card switch on, every free-race track open (`perf_build`).
   It is never the App Store build. Only an `ios-release-N` build may be submitted.
2. **iPhone session** from that build, as in docs/release/IPHONE_TEST_SHEET.md: Low, Bogaz, Taksim and Nisantasi
   night, 10 min each. Send 6 card photos plus heat, stutter and crash notes. This is the only source of iPhone numbers
   (BLOCKERS B2, scorecard gap 1).
3. **Store name and trademark check** of the app name and the car names (step 3, B18).
4. **App Store Connect forms** (Apple account): app record (step 6), age rating (29), privacy labels (31), export
   compliance (32). Since 2026-12-15 the owner wants 1.0 to earn money: five one-time packs (steps 33 to 35,
   `docs/store/IN_APP_PURCHASES.md`). The drafts exist in App Store Connect; the prices need his yes.
5. **Publish the privacy policy** at a public URL (step 30).
6. **Approve the store text and screenshots** (steps 25 and 26). Decide on iPad (step 27); the preset is iPhone only.
7. **Re-download** `super-saloon.glb` and `super-suv.glb` (CC BY, owner downloads) for the Sovereign and Titan cars.
8. **Push every `ios-*` tag**, submit for review and press release (steps 41 and 42).

Build notes for the owner's tags: the build number is the GitHub run number (it climbs by itself). The version is
1.0. Since 2026-12-15 every tag build contains the StoreKit plugin.

## Ordered steps (each step blocks the ones below it)

| # | step | owner | needs macOS | cost | status | evidence required to tick |
|---|---|---|---|---|---|---|
| 1 | Decide repo visibility (public or private) | owner | no | free | done | owner made the repo public 2026-11-24 (BLOCKERS B8) |
| 2 | Bundle identifier: com.berkdemirok.midnightsyndicate (fixed, do not change) | owner | no | free | done | com.berkdemirok.midnightsyndicate in the iOS preset (game/export_presets.cfg:75); register the same id in App Store Connect |
| 3 | Choose app name; trademark and name check | owner | no | free | not started | search record (unverified check) |
| 4 | Decide Mac path: GitHub macOS (private: about 10x minutes [E]), Codemagic 500 min/mo [S], or borrowed Mac | owner | yes | uses free quota or free | not started | written decision |
| 5 | Enroll in Apple Developer Program and accept agreement | owner | no | paid | done | implied by the signed ios-release-1 run (run 45963571142); owner confirms the membership |
| 6 | Create App Store Connect app record for the bundle ID | owner | no | free | done | app "Street Empire Racing", version 1.0 in App Store Connect |
| 7 | ci.yml logic-tests job (Godot 4.7.2 Linux, SHA512 check, headless tests) | agent | no | uses free quota | done | green Actions run 46244241473 (pull_request, c09587f1) |
| 8 | Owner pushes branch so ci.yml runs; fix first-run failures | owner (push) | no | uses free quota | done | green push run 46244230158 (c09587f1) |
| 9 | ci.yml asset-validation job: tools/asset_factory.py is missing | agent | no | free | done | tools/asset_factory.py exists; validate passes (310 records, 0 failing, 2026-11-26) |
| 10 | Owner approves about 1.28 GB export template download | owner | no | free (download bandwidth unverified) | done | owner approved 2026-11-25; templates SHA512 verified |
| 11 | Create game/export_presets.cfg with "Windows Desktop" preset in the Godot editor | owner or lead | no | free | done | game/export_presets.cfg "Windows Desktop" (embedded pck, tests excluded); local export exit 0, 243 MB exe + 134 MB pck; exe blocked by Smart App Control on the dev PC (BLOCKERS B9), pck runs |
| 12 | build-windows.yml manual run (exits 0 with a notice if no preset) | owner (trigger) | no | uses free quota | drafted | windows-build artifact, or the notice log while preset is absent |
| 13 | iOS preset (name "iOS") | lead or owner | no (dry export runs on Windows, see IOS_EXPORT_NOTES.md section 7) | free | drafted | game/export_presets.cfg has name="iOS"; dry export on Windows exit 0 with a temporary Team ID (2026-11-28). Owner still sets Team ID and bundle ID |
| 14 | Icon set: 1024x1024 master, square, no transparency | agent drafts art, owner approves | no | free | done | game/assets/branding/icon_1024.png is RGB, no alpha. Godot generates all AppIcon sizes from it (checked in the dry export, 16 files). No hand-sized icons |
| 15 | Launch screen: custom background colour and @2x/@3x image | agent drafts, owner approves | no | free | drafted | storyboard bg 0.012/0.016/0.035 and SplashImage generated by the dry export. Real-device look still needed (step 22-23) |
| 16 | Confirm privacy manifest: Godot writes PrivacyInfo.xcprivacy from preset (verified on Windows dry export). Check NSPrivacyTrackingDomains and NSPrivacyCollectedDataTypes exist on a Mac (covered by build-ios.yml: plutil adds both keys and lints the file; check its log) | agent | yes | uses free quota | drafted | exported project file list and contents (IOS_EXPORT_NOTES.md section 7) |
| 17 | ITSAppUsesNonExemptEncryption = false: written once by the Godot template (duplicate removed from preset 2026-11-28); owner confirms | owner confirms | yes (verify in exported plist) | free | drafted | Info.plist key appears once in exported project |
| 18 | build-ios.yml unsigned archive (manual, owner confirms each run) | owner (trigger) | yes | uses free quota (macOS about 10x [E]) | done | ios-check-7 and ios-check-8 green (tag runs); ios-release-1 green |
| 19 | Confirm runner Xcode version meets the upload rule (Xcode 26 / iOS 26 SDK [E]). **Deadline: from April 2027 App Store Connect accepts only builds made with the iOS 27 SDK / Xcode 27** (App Store Connect warning in run 48020603654, 2026-12-08; that build used Xcode 26.6, iOS 26.5 SDK). Before then, check that macos-latest ships Xcode 27, or pin it in build-ios.yml | owner | yes | free | drafted | Xcode/SDK line of build-ios run 48020603654 (iOS 26.5 SDK, upload accepted); an iOS 27 SDK build before April 2027 |
| 20 | Create signing secrets (APPLE_TEAM_ID, ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_P8: App Store Connect API key, names as in the header of .github/workflows/build-ios.yml; no .p12 or provisioning profile secrets are used) | owner | no | paid | done | secret names visible in repo settings, values never committed; signing worked in ios-release-1 (run 45963571142, success) |
| 21 | Signed archive from build-ios.yml (signing enabled) | owner (trigger) | yes | uses free quota | done | signed archive from ios-release-1 (run 45963571142, success, commit 0428c35) |
| 22 | Real-device test plan: list of iPhones with model and iOS version | owner | no | free | not started | device list in owner notes |
| 23 | 20+ minute thermal sessions on each device, Low and Medium presets first | owner runs, agent reads capture | no | free | not started | frame-time capture from devtools/perf_probe.gd plus device name |
| 24 | Record results in GRAPHICS_BENCHMARK.md with the device name; desktop numbers never reported as iPhone | agent | no | free | not started | GRAPHICS_BENCHMARK.md entry with device |
| 25 | Store text TR and EN (docs/store/APP_STORE_METADATA.md; docs/release/STORE_LISTING_DRAFT.md is superseded) | agent drafted, owner approves | no | free | done | English and Turkish texts entered and saved 2026-12-14 on the owner's order; Spanish and Catalan are drafts only |
| 26 | iPhone screenshots, landscape: 2868x1320 (6.9-inch) or 2556x1179 (no alpha, 1 to 10) [S] | agent captures via harness, owner approves | no | free | done | seven English and seven Turkish frames at 2556x1179 with the final camera are on the page since 2026-12-14 (sheet: docs/art/review/final_production/final_frames/store_page_2026-12-14.jpg). The 36 files in docs/release/screenshots are OUTDATED and off the page |
| 27 | iPad 13-inch screenshots 2064x2752 or 2048x2732, only if iPad is supported [S] | agent captures, owner approves | no | free | not started | PNG files; or a recorded decision not to support iPad |
| 28 | App icon in App Store Connect (1024x1024) | owner uploads | no | free | done | comes with the build (icon_1024.png is in the archive) |
| 29 | Age rating questionnaire (police chases ARE in 1.0; see docs/release/APP_STORE_METADATA.md section 3) | owner only | no | free | done | answered 2026-12-14: 13+ (docs/store/AGE_RATING.md) |
| 30 | Privacy policy at a public URL (offline, no data collected) | agent drafts, owner publishes | no | free (hosting unverified) | done | https://berkdemirokk.github.io/midnight-syndicate/privacy.html answers with 200 |
| 31 | App privacy labels: data not collected (to confirm) | owner only | no | free | done | published 2026-12-14: data not collected |
| 32 | Export compliance answers in App Store Connect | owner only | no | free | done | ITSAppUsesNonExemptEncryption = false is in the app, App Store Connect asks nothing |
| 33 | IAP decision: none for v1, or cosmetic and car packs only | owner | no | free | reopened | owner 2026-12-15: 1.0 earns money with five one-time packs (cars, paints, VIP), nothing random, no currency, no ads; replaces "no purchases" of 2026-12-07 |
| 34 | IAP build: InAppStore verified on 4.7, restore button, odds disclosure for any paid random item [S partial] | agent | yes (StoreKit test) | free | built, NOT RUN | plugin built in run 62 (ios-release-3); sandbox purchase log and restore log still missing |
| 35 | Test purchase: a TestFlight tester buys without paying, no sandbox account needed | owner only | no | free | not started | prices set in App Store Connect, then one purchase and one restore on the iPhone |
| 36 | Upload signed build to TestFlight | owner (or macOS job with ASC key) | yes or cloud | paid (program) | done | build 54 on 2026-12-14 (docs/art/review/final_production/BUILD_EVIDENCE.md); older builds in TestFlight are not release candidates |
| 37 | Internal TestFlight: up to 100 internal users [E] | owner | no | free | in progress | internal group exists, the owner is its tester; feedback on build 54 is open |
| 38 | External TestFlight: up to 10,000 testers [E]; first build goes through Beta App Review [E] | owner | no | free | not started | Beta review passed |
| 39 | Watch builds: TestFlight builds expire after 90 days [E] | owner | no | free | not started | build list dates |
| 40 | Final evidence review against this checklist; go or no-go | owner | no | free | not started | signed checklist copy |
| 41 | Submit for App Review | owner only | no | free | in progress | build 54 rejected 2026-12-15, 10:14 TRT: Guideline 2.1, information needed (docs/store/APP_REVIEW_REPLY_2026-12-15.md); next try with build 63 and the five packs after the owner records the video |
| 42 | Release to the store | owner only | no | free | not started | live store page URL |
| 43 | App preview video (15-30 s, real harness capture or cut from evidence/screens/gameplay_reel; no UI mockups; size as Apple lists it, unverified). Not required for 1.0 submission | agent captures, owner approves | no | free | not started | MP4 at the listed size plus harness log; see docs/store/SCREENSHOT_PLAN.md |

## Claims we may NOT make yet

- "App Store ready" or "ready to submit": needs step 18 or 21 (successful archive) and step 23 (real iPhone test).
- "Builds on iOS" or "runs on iPhone": needs a real device run (step 22-23). Simulator is not supported [S].
- Any iPhone fps, frame time or battery number: needs device captures (step 23). Desktop numbers are not iPhone numbers.
- "CI passes" or "tests run on every push": needs a green run (step 8). Until then: drafted only.
- "Windows build works": needs step 12 with a real artifact.
- "Privacy: no data collected" for the store: needs step 16 confirmed and step 31 answered by the owner.
- Any age rating (13+, 16+, 18+): owner answers the questionnaire (step 29). The draft is not an answer.
- "Works offline" on iPhone: design rule only until a device test (step 23).
- "Trademark cleared" or "name available": step 3 not done.
- Any store feature claim whose feature is not in the shipped build (check docs/store/APP_STORE_METADATA.md against game/race/events.gd and game/vehicles/car_catalog.gd).
- "Free forever" or "no cost": Apple program is paid [S]; quotas can be exceeded [S].
- "Export works from Windows": export needs macOS [S].
- "iPad supported": only after an iPad test or a recorded decision (step 27).
- "Signed" or "on TestFlight": only after steps 20, 21 and 36.

## Owner steps added 2026-11-28 (iOS package)

- Set `application/app_store_team_id` in game/export_presets.cfg. Export is refused while it is empty.
- Register the bundle ID com.berkdemirok.midnightsyndicate (already in the preset, do not change) in App Store Connect.
- Confirm the minimum device class. game/export_presets.cfg has `capabilities/performance_a12=false` and `application/min_ios_version="16.0"`, so the generated Info.plist should not require the A12 capability; check the exported Info.plist on the Mac.
- Decide on iPad (step 27). The preset is iPhone only (`targeted_device_family=0`).
- Enter the App Store Connect fields in docs/release/APP_STORE_METADATA.md; add the police-chase line to the store copy.

## Tag and TestFlight procedure (owner, not run by an agent)

- Tag format: `ios-release-N`, N increasing from 1. Push the tag only after the signing secrets exist (step 20) and
  the owner has approved a build (step 18 green). Agents never push tags.
- Build on a Mac (GitHub macOS runner, Codemagic, or a borrowed Mac). Export the Xcode project with the same preset,
  then archive and upload with the owner's App Store Connect API key.
- Check after the upload: NSPrivacyTrackingDomains and NSPrivacyCollectedDataTypes present, encryption key once,
  icon set has no alpha, no empty permission strings that App Store validation rejects.

## Real-device test procedure (record these numbers, never desktop numbers)

Desktop results are never iPhone results. Current path (2026-12-08): the `ios-perf-N` build and its in-game perf card,
steps in docs/release/IPHONE_TEST_SHEET.md. The older soak procedure below still applies when a Mac is at hand.
The store build has no devtools (export_filter excludes devtools/*), so use a separate TEST build for this:
- Same preset, `exclude_filter` = `tests/*` only, `user_data/accessible_from_files_app` = true, and a run scene that
  starts res://devtools/soak_boot.tscn (needs a lead-approved project.godot override). Never submit the test build.
- Devices: list the model, iOS version, free storage and battery level at start (step 22).
- Run per preset: Low, then Medium, each 20 minutes continuous, unplugged, screen on, same route. Use
  `soak_boot.tscn --mode=render --minutes=20` (devtools/soak.gd) or the PerfProbe output (devtools/perf_probe.gd).
- Record from the JSON: `fps`, `frame_ms_avg`, `frame_ms_p95`, `frame_ms_p99`, `video_mem_mb`, `renderer`, `adapter`,
  `viewport_size`, `scaling_3d_scale`.
- Temperature: apps cannot read skin temperature. Record `ProcessInfo.thermalState` changes (nominal, fair, serious,
  critical) with their minute, from Xcode's Instruments or the debugger. Optionally add an external thermometer reading
  on the case at minutes 0, 10 and 20, and say it is external.
- Memory: peak resident memory and any growth per minute from Xcode's memory gauge or Instruments (Allocations).
  Keep the soak JSON's `static_mb` (MEMORY_STATIC) values too.
- Write the results into GRAPHICS_BENCHMARK.md with the device name, iOS version and build number. Report p95 frame
  time as the headline figure.

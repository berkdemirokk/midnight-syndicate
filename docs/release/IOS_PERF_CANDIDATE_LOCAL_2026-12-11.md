# iOS perf candidate: local export check, 2026-12-11

| Item | Result |
|---|---|
| Commit | 13946827 (`1394682737bba986c60efbe541baed1f1b37d0d4`), production/visual-reconstruction |
| Machine | Owner's Windows 11 PC, Godot 4.7.2 stable console, headless, under the shared cpu.lock |
| Export | `--export-release "iOS"`, preset `iOS` from `game/export_presets.cfg`, export templates `4.7.2.stable/ios.zip` (installed) |
| Export rc | 0 |
| Export log | no `ERROR` and no `SCRIPT ERROR` lines; 3 warnings (below) |
| Output | Xcode project: `StreetEmpire.xcodeproj`, `StreetEmpire.pck`, `StreetEmpire.xcframework`, `MoltenVK.xcframework`, `PrivacyInfo.xcprivacy` |
| pck size | 1,056,692,464 bytes (1.06 GB); whole project folder 1.4 GB |
| BuildInfo | `res://build_info.txt` is in the pck and reads `13946827 ios-perf-local run 0` (the CI format is `<sha8> <ref> run <n>`) |
| Device-test features | `testflight,perf_build` are in the pck: the perf card is allowed and every free-race track is open, as for an `ios-perf-N` tag |
| Bundle ID | `PRODUCT_BUNDLE_IDENTIFIER = com.berkdemirok.midnightsyndicate`: unchanged |
| Version | `MARKETING_VERSION = 1.0`, `CURRENT_PROJECT_VERSION = 1`, iOS 16.0 minimum |
| Save format | not touched (no game code changed for this export) |
| **Device test** | **NOT RUN**: no iPhone has run this build |
| **Upload / TestFlight** | **NOT DONE**: it needs the owner's approval and the CI signing secrets |

## How it was made

The two preset edits that `.github/workflows/build-ios.yml` makes for an `ios-perf-N` tag were made locally and left uncommitted:

- `game/build_info.txt` was written with `<sha8> ios-perf-local run 0`.
- `custom_features="testflight,perf_build"` was set on the iOS preset.

There is one local difference. `application/app_store_team_id` was set to the placeholder `0000000000`. Godot refuses the iOS export with an empty Team ID ("App Store Team ID not specified"). The real ID is the `APPLE_TEAM_ID` CI secret and never enters the repository.

As a result, this Xcode project carries `DEVELOPMENT_TEAM = 0000000000`. It is for checks only, not for signing. The signed build comes from the CI workflow with the real secret, on the owner's go.

After the export, `game/export_presets.cfg` was restored and `game/build_info.txt` was removed. The worktree was left clean.

## Warnings in the export log

1. The Xcode build stage notes that an `.ipa` can only be built on macOS, so the export stops at the Xcode project. This is expected on Windows: CI archives on `macos-latest`.
2. `Property not found: application/boot_splash/fullsize`: a stale preset or project key that Godot 4.7.2 no longer reads. Not an error.
3. `Project export for preset "iOS" completed with warnings`: the summary of 1 and 2.

## Open before any upload

- The size: the pck is 1.06 GB. That is under the App Store's 4 GB app limit, but it is a large download. It may be the main lever for the "long load time" item.
- The owner runs the CI workflow with an `ios-perf-N` tag. That pushes a tag, so it needs the owner's approval. CI then signs with the secrets, archives on macOS and uploads a device-test build.
- Then the owner's 20-minute thermal and perf run on a real iPhone, per `IPHONE_TEST_SHEET.md`. Until then, every iPhone number is NOT RUN, and no desktop number stands in for it.

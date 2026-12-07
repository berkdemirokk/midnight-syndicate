# Street Empire: TestFlight candidate checklist (build 2, owner)

Written 2026-12-03 by the mobile-readiness lane (cloud, no Mac, no Xcode, no iPhone). Nothing here was run on a device.
Every number below is a desktop-side estimate from shipped files; none is an iPhone measurement. Companion documents:
`docs/release/TESTFLIGHT_TEST.md` (the one-page device procedure), `docs/release/GPU_VALIDATION_PACKAGE_2026-12-02.md`
(render checks on the owner's PC), `docs/release/IOS_READINESS_2026-12-02.md`, `RELEASE_CHECKLIST.md`, `BLOCKERS.md` (B1, B2, B22, B24, B26, B27).

## A. Produce the build (owner only)

The cloud session cannot push tags, hold signing keys or run Xcode. Build 1 (`ios-release-1`, 0428c35, 2026-11-27) predates the
rename, the city packs, the garage and the AO work.

1. Run the GPU validation package on the PC first (`GPU_VALIDATION_PACKAGE_2026-12-02.md`). Do not tag a head that has not passed it.
2. Let PR #14 (`claude/street-empire-cloud-sprint-sqk47w`) go green on `.github/workflows/ci.yml` (logic tests, asset validation, city matrix).
   Merge or choose the exact commit that becomes the candidate; note its SHA.
3. Check the four repository secrets still exist (names only: `APPLE_TEAM_ID`, `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8`).
   The workflow stops with "Missing repository secrets" if one is gone.
4. Optional dry run: push `ios-check-N` on that commit. It builds and archives without uploading and keeps the IPA 7 days.
5. Push the tag on the final PR head: `git tag ios-release-2 <sha>` then `git push origin ios-release-2`.
   `build-ios.yml` (macOS runner, 30 to 40 minutes) exports from Godot 4.7.2, archives, signs through the API key and uploads to
   App Store Connect. The workflow writes the run number into the build number, so a re-tag needs a new tag name.
6. In the run log confirm: the exported project contains the StoreKit plugin (the step fails otherwise), `plutil -lint` passed on
   `PrivacyInfo.xcprivacy`, and `xcodebuild -version` is a version App Store Connect accepts for uploads (Xcode 26 / iOS 26 SDK is
   the expected rule, unverified, RELEASE_CHECKLIST step 19).
7. Wait for Apple's processing mail, then add the build to an internal TestFlight group. External testing needs Beta App Review.
8. Keep Barcelona closed. `CityCatalog` lists the Barcelona pack as `in_development`, not purchasable (B27). `test_city_registry`
   (5 tests, green on 2026-12-03) covers it. Do not create the `city_barcelona` product in App Store Connect for this build. If the
   product already exists there, leave it "not cleared for sale".

## B. Device checks (owner, on the installed TestFlight build)

Use `TESTFLIGHT_TEST.md` for the step-by-step. Write results with device model, iOS version and build number into
`GRAPHICS_BENCHMARK.md`. A device-test build can show the in-game performance card (plan Track F1, top centre; off by default, turn on
Settings > show performance): preset and scale, device model and iOS version, mean/p95/p99 frame time, share of frames over
20 ms, the longest frame after GO, the average fps of the last, first and 20th full minute, app and video memory with peaks,
iOS memory warnings and the pass-line verdict (PASS, MISS with the rule, or "wait" before minute 20). After the race the
final card stays on screen as "LAST RACE" until the next race: photograph it there. The card cannot read the thermal state
(Godot 4.7.2 has no API): it shows "thermal n/a" and the fps drift between the first and the last full minute. The memory
line is Godot's own count (static memory and video memory), not the Xcode gauge; Xcode stays the reference when a Mac is at hand.
The switch exists only in device-test builds: push an `ios-perf-N` tag, or run build-ios.yml by hand with `perf_card`
ticked. Those builds get the "testflight" feature. An `ios-release-N` build never gets it, has no switch and never
shows the card, so only an `ios-release-N` build may be promoted to the App Store.

| check | how | pass |
|---|---|---|
| Memory, 6 GB phone | Xcode gauge at menu, garage, race start (Dolapdere, Taksim, Bogaz, Galata), after 5 races | no steady growth; record the peak in MB |
| Memory, 4 GB phone (B2: iPhone 11, 12, 13 or SE 3) | same, Dolapdere and Taksim first (heaviest, see section D) | no memory-warning kill; record the peak |
| Thermal | 20 minutes back to back on the default preset, then Low | thermal state below serious before minute 20; frame time not climbing |
| Touch | steer right plus nitro plus brake with three fingers; each steering mode; pause button; camera button | no dropped finger; every control comfortable for thumbs |
| Safe area | iPhone with Dynamic Island, landscape both ways | HUD, minimap, tachometer, pause, garage, menus, results all clear of the island, rounded corners and home indicator |
| Home indicator | swipe up from the bottom while racing | the pads do not fight the system swipe; the first swipe only shows the bar |
| Lifecycle | during a race: lock the phone, home swipe, notification shade, incoming call, app switcher | race is paused on return, RESUME needed, music silent while backgrounded, no stuck steering |
| Kill mid-race | force-quit during a race and during a results screen with cash won | relaunch keeps the last saved cash and cars; no reset to a fresh profile |
| IAP | sandbox purchase and restore of one product (`STOREKIT_SANDBOX_TEST.md`) | purchase and restore both work; Barcelona is not offered |
| First launch | fresh install, Airplane Mode on | onboarding, language, one full race, no network need |

## C. What the code already does (verified headless, new test `game/tests/test_mobile_readiness.gd`)

- Race auto-pause: `RaceScene._notification` pauses on `NOTIFICATION_APPLICATION_PAUSED`, `APPLICATION_FOCUS_OUT` and
  `WM_WINDOW_FOCUS_OUT`; not after the finish, not in a busted pursuit, not twice. Only RESUME resumes. The capture harness is exempt.
  Held touches are dropped on pause (`TouchControls`). Tested for all three signals.
- Save: `GameState` writes after every change (`_commit`), temp file, read-back check, `.bak` copy, rename. There is nothing to
  flush when the app goes to the background. A half-written `.tmp` from a kill is ignored on load and replaced by the next save
  (new test). Main file unreadable falls back to `.bak` (`test_game_state`).
- Touch: every zone, the pause button and the camera button are at least 124 px (44 pt) on 2532x1170, 2556x1179 and 2622x1206;
  pads sit inside the safe area and at least a margin above its bottom edge; steer, nitro, brake and drift register together
  and release independently. A phone has no throttle zone: throttle is automatic and the settings row that turns it off is hidden
  on mobile (both tested).
- Export preset (non-signing): bundle id `com.berkdemirok.midnightsyndicate`, arm64, minimum iOS 16.0, iPhone only, landscape sensor
  orientation, Mobile renderer with ETC2/ASTC import on, `tests/*` and `devtools/*` excluded, icon present, no camera, microphone
  or photo strings set, save folder not exposed to Files or iTunes sharing.

## D. Known risks (exact, with numbers)

1. **Texture memory, unmeasured on device.** Estimates from the shipped import settings, resident per race (iOS: ASTC for
   compressed textures, RGBA8 for lossless RGB because Metal has no 3-byte format; mipmaps counted; meshes, render targets, shadow
   maps, audio and the reflection pass are not included):

   | scene | track textures | + car (shared) | of which lossless |
   |---|---|---|---|
   | Dolapdere | 163 MB | 201 MB | 136 MB (13 building impostor pairs 115 MB, road AO 21 MB) |
   | Yildirim | 152 MB | 189 MB | 128 MB |
   | Taksim | 130 MB | 168 MB | 102 MB (impostors 80 MB, road AO 21 MB) |
   | Nisantasi | 125 MB | 162 MB | 97 MB |
   | Maslak | 75 MB | 113 MB | 56 MB |
   | Bogaz | 62 MB | 99 MB | 36 MB |
   | Galata | 55 MB | 93 MB | 32 MB |
   | Garage | 43 MB (car, tail light atlases, tyre) | | 37.5 MB |

   If every lossless texture were ASTC 8x8 the same scenes would be 25 to 38 MB (4x4: 41 to 70 MB). The unverified part is the real
   per-app memory limit of a 4 GB iPhone: the device check above exists to find it.
2. **The twelve `*_road_ao_world.png` maps are 8-bit RGB, not L8.** `file` and the engine both report RGB8. Each 2048x2048 map is
   16.8 MB as loaded and about 21 MB on the GPU (RGBA8 plus mips), 10.7 MB for Nisantasi (1024x2048), not the 5.6 MB the readiness note
   assumed. One map is resident per race. Re-baking them as single-channel PNG (L8) would cut each to about 5.6 MB with no quality
   change if the shader reads one channel. That is a bake-script change, not an import change.
3. **Largest lossless items, ordered by gain:** building impostor atlases `world/kits/buildings/textures/impostor_*_basecolor` and
   `_emissive` (1024x1024 RGB, 5.3 MB each, 26 files on Dolapdere to 12 on Bogaz); the six 2048x2048 road AO maps (21 MB each);
   shared car textures `vehicles/shared/tail_atlas_day.jpg` and `tail_atlas_lit.jpg` (2048x1024, 10.7 MB each) and
   `car_tyre_face.jpg` plus `car_tyre_face_normal.png` (5.3 MB each), resident in every race and in the garage. Changing their
   import settings needs the lead; nothing was changed.
4. **Safe-area units.** `MSTheme.safe_insets()` returns physical pixels and the HUD and menus apply them to a viewport that
   canvas_items stretching scales (1080 px base height). On an iPhone 15 class screen (1179 px tall) the insets are about 9 percent
   larger than needed: safe but slightly wasteful. `TouchControls` converts correctly and ignores `MSTheme.safe_override`, so a
   capture with the override shows HUD insets but not touch-pad insets. No screen was found that ignores the insets; the
   pause menu, lobby card and pursuit HUD are centre-anchored. This needs the on-device safe-area check above.
5. **Audio on background.** `MusicPlayer` and `UiSounds` run in `PROCESS_MODE_ALWAYS` and only duck on pause. On iOS the engine stops
   its audio driver when the app resigns active, which is expected to silence it, but that was not confirmed; check it.
6. **Settings file** (`user://settings.cfg`) is written with `ConfigFile.save` directly, not through a temp file. A kill mid-write
   could lose settings (defaults return); it cannot touch the profile save. Low impact; not changed (`core/settings.gd` is not in this lane).
7. **Export config gaps, report only:**
   - `capabilities/performance_a12=false`, but the template still writes `UIRequiredDeviceCapabilities` with the A12 class
     (`IOS_EXPORT_NOTES.md` section 7): iPhone X, 8 and older cannot install although the preset says minimum iOS 16. Confirm that is intended (iPhone XS and later).
   - `NSCameraUsageDescription`, `NSMicrophoneUsageDescription` and `NSPhotoLibraryUsageDescription` are exported empty. Apple may
     reject empty strings for APIs the app does not use; remove the keys if validation complains. Do not invent text.
   - `privacy/*` access-reason keys are absent from the preset, so engine defaults apply (verified in a 2026-11-28 dry export). The
     workflow adds the two empty arrays Godot omits. Re-check the exported manifest in the run log.
   - `project.godot` has `boot_splash/fullsize` which 4.7 reports as an unknown property (harmless).
   - `ai/diag_solo_track.gd`, `ai/diag_track_profile.gd` and `net/net_lan_smoke.gd` preload files under the excluded `tests/` and
     `devtools/` folders. Nothing references them, so the export is not affected; they are dead weight in the package.
   - `game/ios/plugins` (StoreKit) is built in CI only and never committed; the export step fails loudly if it is missing.
8. **Not testable here at all:** frame rate, heat, load time, shader-compile hitches after RETRY on device, touch latency, Dynamic
   Island clearance, the real memory ceiling, StoreKit sandbox, App Review. "App Store ready" stays unsaid until a signed build
   has passed section B on a real iPhone.

## E. Owner decisions that remain open (not for this build to settle)

B24 and B26 (IAP forms, receipts not server-validated), B18 (trademark check), B34 and B32 (balance), B20 and B33 (boss and event
difficulty by human play), App Privacy and age-rating answers.

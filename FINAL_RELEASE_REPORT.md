# STREET EMPIRE: final release report

**Date:** 2026-12-01. **Branch:** `claude/street-empire-final-completion-2cf624` (PR #11). **Source commit of the builds:** `d4020e71`.
**Machine for every number:** Windows 11, NVIDIA RTX 5060 Ti 8 GB. **No number here is an iPhone number.** No iPhone test has been run (B2).

## Verdict

**Not App Store ready, and not at the 90/100 quality target.** Independent score: **55/100** on `3dfbed50`, before the Ortakoy hillside fix (not re-scored after it) (three reviewers, then one skeptic per area who tried to refute each point; `QUALITY_GATE_REPORT.md`). The game builds, runs, finishes its whole career on a fresh profile with a bot, and passes 828 automated tests. What keeps it from shipping: the city does not look photoreal, there is no device evidence, and the owner-only release steps (signing, Team ID, trademark search, App Store Connect) are not done.

## Deliverables

| Item | Where | Size | SHA256 |
|---|---|---|---|
| Windows build (zip, exe with embedded pack, README_FIRST) | `C:\Users\berk\car race\.claude\worktrees\final_build\STREET_EMPIRE_FINAL_WIN64.zip` (not in git) | 438 650 761 bytes | `f35e92f43e03f7e647e369039a213a4a77055aec0d031b54320f7941427ec3c0` |
| `StreetEmpire.exe` inside the zip | `final_build\win64\StreetEmpire.exe` | 604 677 320 bytes | `413c56685c00e4187172ee061d6d47da3da01196f66d44e517a017fb1932b58f` |
| iOS export (dry, Xcode project, unsigned) | `final_build\ios\StreetEmpire.xcodeproj` + pack, 47 files, about 840 MB (not in git) | | made with a temporary Team ID, preset restored; nothing signed or uploaded |
| 60 s gameplay video, 1080p30 | `docs/release/STREET_EMPIRE_gameplay_60s.mp4` (not in git) | 74 514 676 bytes | `d05b34a2de4c5e6623dd94d46499e5765e10b3a5b9589536fc25fb622fddd41b` |
| 60 s gameplay video, 720p | `docs/release/STREET_EMPIRE_gameplay_60s_720p.mp4` (not in git) | 29 867 105 bytes | `a5d86f5140ac71c664fece8d0941e7a40135e2e9ea8b71aba0c84c9aa7497723` |
| 3-track tour video (older, player mid-pack) | `docs/release/STREET_EMPIRE_gameplay_60s_tour.mp4` (not in git) | 61 449 470 bytes | `4f01724d6ecef16110220b846d17b6bbc6c44b7602d105759389175cc258c957` |
| Video frame sheet | `docs/release/STREET_EMPIRE_gameplay_60s_bogaz_sheet.jpg` | | |
| Store screenshots, 4 sets x 9 (6.9 and 6.1 inch, TR and EN) | `docs/release/screenshots/` | | README in `iphone_6_9/` |
| 30-car catalog | `docs/release/car_catalog_30.jpg` | | |
| City before/after | `docs/release/city_comparison/*.jpg` | | |
| Track sheets, head build, High and Low | `evidence/screens/final_r3/tod_high_sheet.jpg`, `tod_low_sheet.jpg`, `COUNTS.md` | | |

Video: Bogaz night, autopilot at skill 1.0 in `kestrel_vanta`, traffic off, rival mix, 1920x1080 native, taken from 39 s to 99 s of a real race; the player is 2nd, passes the leader at about 49 s and leads to the finish. These are not typical player conditions; the README and this report say so.

Windows smoke test: the exported pack ran 900 frames with the allowed Godot binary, with `APPDATA` set: no script error, no shader-cache error (the earlier `user://` message only appears when `APPDATA` is unset). The exe itself was not launched: Windows Smart App Control blocks unsigned executables on the dev PC (B9), and it was not bypassed.

## What changed tonight (measured, desktop)

| Area | Result | Evidence |
|---|---|---|
| Career | Fresh profile on the head build: 65 races, all 4 districts, 0 blocked events, 2 stuck resets (one `drift_bogaz` run), 0 teleports, 0 script errors. Earlier build: 52 races, 0/0/0. Session 19 had `drift_bogaz` and `maslak_elite` blocked and 0.56 stuck, 0.131 teleports per race | `evidence/playthrough/career_bot_head.json`, `career_bot_final.json` |
| Owner-reported "kırık" (kerbs bending) | Cause: the rain-on-lens drop effect, not geometry. Removed from races. A geometry sweep of all 4 tracks (about 130k triangles) finds no fold, crossing or UV stretch | `evidence/screens/r4_nolens/kerb_kink_before_after.jpg`, `test_kerb_geometry` |
| Hitches | Post-GO shader compiles, Bogaz night, cold cache, same commit: 225 without warm-up, 100 with it (−56 %). Target −95 % not met | `docs/design/HITCHES.md` (round 3) |
| Landmarks | Galata tower and tram visible from the race camera, Bogaz bridge with lights, mosque presence; tram poles moved outside the road edge | round 3 lane `landmarks` |
| Lighting | Day contrast without clipped walls, softer night mirror, sunset reads as golden hour on Maslak and City, City night Low patch and wedge gone, night sky less violet | `docs/design/CITY_TOD_AUDIT.md` Rev 8-9, `evidence/screens/r4_sunset_low/` |
| Garage | Sill sawtooth removed (reflection probe box projection off), 132 px camera tabs on phone, whole collection cards, matching thumbnail | `evidence/r4_garage_store/sill_before_after.jpg` |
| Store frames | 36 of 36 from the final builds; EN percent format `51%`; B21 closed | `docs/release/screenshots/` |
| Galata start | Traced second by second: no crash; the player brakes in first gear for a bend, the red rival drives the inside line | `game/tests/test_galata_start.gd`, `tod_tracks --trace` |
| Ortakoy hillside (store frame 01) | Houses grounded on a visible hill with roofs on bodies (flat normals, shore haze at sunset); magenta streak from edge-on tree cards removed; frame 01 re-shot TR/EN | `evidence/screens/r5_hillside/` |
| Tests | 828 tests, 0 failed; asset manifest 942 records, 0 failing | `evidence/test_results.json` |

## Known defects (not fixed)

- Ortakoy upper hill at sunset: a flat brown slope with dark tree crowns and thin cypress spikes (houses no longer float).
- Not photoreal: flat landmark and side-wall materials, Neon Wharf has no port read, Maslak reads as a generic downtown, sunset is a strong colour wash.
- Garage hero car: soft dark reflection patches and faint old livery on a repainted door.
- 4 Gallatin cars share one body; 6 Lodos cars are vintage and less detailed.
- City map screen is schematic.
- Finish lines on City 01, Maslak and Bogaz sit 144-258 m behind the painted line (timing only, not visual).
- `neon_strip_circuit` is an early grind (the bot finished 4th five times before passing).
- Primitive budget passes on the per-frame counter, fails on the TOTAL peak on High Bogaz and Galata (B23, lead decision open).

## Owner steps before any release

1. Install a TestFlight build on an iPhone and run `docs/release/TESTFLIGHT_TEST.md` (B2). Until then no performance or "App Store ready" claim.
2. Set the Team ID and push the next `ios-release-N` tag yourself (B7, B1).
3. Trademark search for the game name and the 7 maker and 30 model names (B18).
4. App Store Connect: privacy and support URLs (published), App Privacy "Data Not Collected", age rating, export compliance (`docs/release/APP_STORE_READINESS.md`).
5. Approve the store screenshots (RELEASE_CHECKLIST step 26).
6. Decide boss balance (B20) and the budget counter (B23).
7. Add the garage reference images (B19) and do a listening test.
8. A code-signing certificate or store distribution for Windows if a Windows release is wanted (B9).

## Source

Every change is on PR #11, branch `claude/street-empire-final-completion-2cf624`; nothing was pushed to `main`, no tag was pushed. Large binaries (zip, mp4, Xcode export) are outside git.

# STREET EMPIRE: handover to the cloud team

**Date:** 2026-12-01, 20:00 local. **Stopped by:** the owner, who asked for a safe stop and a move to Claude Cloud.
**From:** the local Windows session (Opus 5.5 lead, RTX 5060 Ti dev PC).
**Read first:** CLAUDE.md, PROGRESS.md (Session 20 and the lane sections), BLOCKERS.md, FINAL_RELEASE_REPORT.md, QUALITY_GATE_REPORT.md.

Nothing was deleted and nothing was force-pushed. Every local-only branch is on origin under `archive/local/*`.

## 1. Where the code is

**Baseline: `main`.** PR #11 was merged into `main` on 2026-12-01 at the owner's request (merge commit `4688a977`, merge commit only, no squash, nothing deleted). `main` and the RC branch `claude/street-empire-final-completion-2cf624` point to the same commit. Start new work from `main`. The RC content commit `c0d12247` added this file. Its parent `631bc124` passed CI (push and pull_request, full suite on ubuntu, 835+ tests, 0 failed). `c0d12247` changes only docs and evidence; its CI was still queued at merge time.

What the RC contains on top of the previous build `fff61e69` / `d4020e71`:

| Commit | What | Lane branch (head) |
|---|---|---|
| `4e1013e9` | Merge lane A, cars and garage: Gallatin bodies, Lodos car detail, garage paint normals, district map, 30-car catalog | `agent/ship-cars-garage` (`2fb5e3d8`) |
| `3af84ad7` | Merge lane B, city architecture: Neon Wharf port (textured, lit at night), tram rails, Maslak towers and signs, mosque LOD1, bridge truss, Galata cumba bays | `agent/ship-city-architecture` (`61508d58`) |
| `79819fd8` | Merge lane D, finish/perf: finish line on the painted line (was 144-258 m off), time-trial retune, Low night road tint on Bogaz, career bot fixes | `agent/ship-finish-perf` (`792c693e`) |
| `424442c9` | Manifest: 19 port-kit records validated | |
| `bf6708d7`, `b1d13301` | RC evidence on the merged head: COUNTS (High/Low), store frames 01-06 (4 sets), Neon Wharf night hitch check, career bot 51 races 0 blocked/stuck/teleports/errors, PROGRESS lane A/B sections | |
| `c80f4566` | Merge lane E, StoreKit: 5 products, prices from StoreKit only, restore/pending/cancel/duplicate handling, persistent entitlements, pack cars reserved until their normal rep gate (no pay-to-win), mock only in debug builds, plugin build workflow | `agent/monetization` (`5b704add`) |
| `5af57c8a` | Garage: door reflection patch fixed at the cause (studio panorama yaw, garage only), Tenko R bonnet stripes back on every paint (M_Paint vertex shade); store frames 05, 07, 09 re-shot | |
| `631bc124` | StoreKit MIT notice restored in THIRD_PARTY_LICENSES.md; `tools/asset_factory.py licenses` now always writes it | |
| handover commit | StoreKit UI evidence (`evidence/screens/ui_store/*.jpg`, reserved-car states TR/EN, phone and desktop) copied from the lane E worktree, this file, PROGRESS note | |

## 2. Branches that are not in the RC

| Branch (head) | State | What is left |
|---|---|---|
| `wip/low-car-lod` (`941daf2d`, on top of `631bc124`) | **Stopped mid-work, not measured, not reviewed.** Changes `car_lod.gd`, `car_draw_merge.gd`, `car_wheel_batch.gd`, `race_scene.gd`, `race_config.gd`; adds `devtools/scenarios/car_launch.gd`. Goal: on Low, draw one LOD per car (no cross-fade double draw), switch rivals to LOD1 earlier, lighter player mesh. Its `evidence/screens/tod_tracks/*_low.*` files are mid-run captures, not final numbers | Finish, then measure launch and side-by-side on city_01/maslak/bogaz/galata, High and Low, 3 runs, 5 rivals (targets: Low under 230k with margin, High under 450k). Check chase-camera frames for popping. Add a test that Low never draws two LODs of one car. Independent review, then merge. Optional: restore Voile R stripes (`paint_shade` in its config, like `5af57c8a`) |
| `agent/expansion-yildirim` (`75adbf0a`) | Yildirim district built. CI green. Signs fixed (not struck through, readable from behind), painted impostor facades. **SHATO STEAK HOUSE sign on Sehit Kamil Balkan Caddesi**, 392 m after the start, visible from the race camera. **Gate fails on Low only:** the street frame is 229-238k prims, chase play 260-283k for about 5 s after GO. Attribution (`devtools/scenarios/yildirim_attr.gd`, `evidence/screens/ship_yildirim/perf_summary.json`, key `night_spike_investigation_2026_12_01`): about 185k of 233k is cars (player 88k at 1-2 m, a rival in LOD cross-fade 97k), and the district is only 23-35k. Maslak shows the same spike (255k), so this is game-wide | Wait for `wip/low-car-lod`, merge it, re-measure Yildirim (3 runs per gate frame, plus the 5-rival night street shot), then merge into the RC. Owner note: "the start straight stays where it is". The lane removed the start-straight sign block but kept the straight; confirm with the owner |
| `agent/expansion-design` (`4c5ba2c4`) | **Design only, nothing built** for Dolapdere, Taksim and Nisantasi: `docs/design/expansion/{README,dolapdere,taksim,nisantasi,yildirim,BRANDS,ENGINE_ELEVATION}.md`, centrelines `docs/design/expansion/tracks/*_centerline.json`, `docs/design/CAREER_EXPANSION.md` | Build in the order Dolapdere, Taksim, Nisantasi, each on its own `agent/expansion-<district>` branch, same gates as Yildirim (budget, traffic, signs, no box buildings, CI, captures) |
| `claude/barcelona-cloud-expansion-xg5bi3` (PR #12, `0df27b83`) | Cloud session's work: city contract (`game/cities/`), Barcelona `in_development`, other cities `coming_soon`, cloud workflows (career-bot, blender-assets, build-windows runs seen). Based on `631bc124`. **Not reviewed here** | Review before any merge into the RC |
| `wip/probe-tests-ef1` (`a2b8776b`), `wip/probe-layout-ef1` (`73deabcc`) | Throwaway handling probe tests and a probe scenario from an earlier physics round, kept so nothing is lost. Not for merge | None |
| `archive/local/*` (63 branches) | Every local branch that was not on origin (old workflow worktrees, `fixwork`, `licensed-cars`, `mosque-detail`, ...). 457 MB of new objects, no file over 20 MB, scanned for secrets and personal data: none found | Reference only. Most of the work was merged under other names |
| PRs #1-#9 | Old 2026-11-27/28 candidates | Not merged on purpose. Do not merge without a review |

## 3. Open defects and owner decisions (RC)

- **Not at the 90/100 target.** The last independent score is 55/100 on `3dfbed50`. It has not been re-scored since lanes A, B, D and E merged.
- **Release builds are stale.** The Windows ZIP, iOS dry export and 60 s video were made from `d4020e71` (hashes in FINAL_RELEASE_REPORT.md). Rebuild from the final RC.
- **Budgets.** `evidence/screens/final_r3/COUNTS.md` (re-measured on `424442c9`) has small over-reference cells (up to +0.7 % prims, city/sunset High 247 draws against 241). B23, the per-frame vs TOTAL counter, is still open.
- **Car launch spike** on all tracks: see `wip/low-car-lod`.
- **Hitches.** Post-GO compiles fell 56 %, short of the 95 % target. Neon Wharf adds 2-4 (`docs/design/HITCHES.md`).
- **Cars.** Voile R stripes were lost in `9b089b9c`. Tenko R LOD2/LOD3 have no stripe shade. The main-menu showroom and thumbnails still use panorama yaw 0 (unchecked). Stripes are faint on white and invisible on near-black. Maker stripes as a livery layer were not restored (draw budget). The other 24 cars were not rebuilt with welded paint normals.
- **City.** The port is hidden beyond 430 m from the race camera (by design). Sunset container faces are near black. There is a low-detail back building on Bogaz night, Galata tram rails are flat dark blue, and the Ortakoy upper hill is plain. The city does not look photoreal.
- **Gameplay.** One unexplained TR results capture finished in 01:00.29 with rivals 15 s behind (possible autopilot shortcut or recovery jump). The Neon Strip early grind rests on 11 replays.
- **StoreKit.** No StoreKit call or sandbox purchase has run on a device. The owner must create the 5 products in App Store Connect and re-answer App Privacy and the age rating (B24). The plugin export job takes about 30 minutes on macOS.
- **Owner-only steps** (FINAL_RELEASE_REPORT.md): TestFlight on an iPhone (B2), Team ID and the `ios-release-N` tag (B7, B1), trademark search (B18), App Store Connect, store screenshot approval, boss balance (B20), the budget counter decision (B23), garage references (B19), Windows signing (B9).

## 4. Local-only files (not pushed on purpose)

Large, reproducible from the harness, or already outside git by policy:

| File | Size | SHA256 / note |
|---|---|---|
| `docs/release/STREET_EMPIRE_gameplay_60s.mp4` | 74,514,676 | `d05b34a2de4c5e66...` (build `d4020e71`) |
| `docs/release/STREET_EMPIRE_gameplay_60s_720p.mp4` | 29,867,105 | `a5d86f5140ac71c6...` |
| `docs/release/STREET_EMPIRE_gameplay_60s_tour.mp4` | 61,449,470 | `4f01724d6ecef161...` |
| `docs/release/STREET_EMPIRE_gameplay_60s_tour_720p.mp4` | 20,929,380 | `10432c3c443a29aa...` |
| `docs/release/gameplay_60s_city_night.mp4` / `_720p` | 40,381,029 / 21,218,916 | `e4ed4c9e87680bce...` / `182761a3007ef658...` |
| `final_build/STREET_EMPIRE_FINAL_WIN64.zip`, `win64/`, `ios/` (outside the repo, `.claude/worktrees/final_build`) | 438,650,761 (zip) | `f35e92f43e03f7e6...`, build `d4020e71` |
| Reel frames `evidence/screens/gameplay_reel/*_chase_*/`, raw captures `evidence/screens/final_r3/raw*/`, `evidence/screens/rc_424442c9/store_raw/*.png` | several GB | Capture intermediates. JSON and sheets are committed |

A copy of the `d4020e71` build and videos is on the owner's OneDrive. Ask the owner for it; the path is not in this file.

Source assets needed to rebuild are all in git. The vinish.dev source GLBs are committed. The Gallatin and Lodos derived sources (`assets_src/third_party/vinish_cars/{gallatin,lodos}/`, git-ignored) are regenerated by `assets_src/pipeline/rebuild_vehicles.py` (deform + `detail_vehicle.py`). `*-normalised.glb` files are derived too. `assets_src/third_party/polyhaven_models/` and `asset_inbox/` are ignored by policy; the shipped results are in `game/assets/`.

## 5. Continue: commands

```
# tests (headless, CPU) - what CI runs
godot --headless --path game --import
godot --headless --audio-driver Dummy --fixed-fps 60 --path game -s res://tests/run_tests.gd [-- --only=test_x]
py -3.10 tools/asset_factory.py validate        # manifest, expect 0 failing
py -3.10 tools/asset_factory.py licenses        # regenerate THIRD_PARTY_LICENSES.md (keeps the StoreKit MIT block)

# career bot (headless, fresh APPDATA / HOME)
godot --headless --audio-driver Dummy --fixed-fps 60 --path game -s res://devtools/career_bot_boot.gd -- --skill=0.97 --max-races=80 --out=<abs path>.json

# captures (need a real GPU; GitHub-hosted runners have none; the owner's PC runs one capture at a time)
godot --path game --audio-driver Dummy --resolution 1920x1080 --position 20000,0 res://devtools/capture_boot.tscn -- --capture=<tod_tracks|garage|car_audit|ui_store|gameplay_reel|ship_city> [--timeout=420]
# car launch / Yildirim attribution
... capture_boot.tscn -- --capture=car_launch      (wip/low-car-lod)
... capture_boot.tscn -- --capture=yildirim_attr --hold --launch --track=<id>   (agent/expansion-yildirim)

# CI
gh run list --branch claude/street-empire-final-completion-2cf624
gh run view <id> --log-failed
```

CI workflows: `ci.yml` (full suite plus asset validation on every push and PR, all branches), `build-windows.yml`, `build-ios.yml` (needs the owner's secrets, run by tag), `build-iap-plugin.yml` (macOS, StoreKit plugin compile and export check, no signing).

iOS dry export, local: put a temporary Team ID in `game/export_presets.cfg`, export, then `git checkout -- game/export_presets.cfg`. Never commit a Team ID.

## 6. Suggested order for the cloud team

1. Finish `wip/low-car-lod`, review, merge into the RC.
2. Re-measure and merge `agent/expansion-yildirim` (SHATO sign included).
3. Review PR #12 (city platform, Barcelona, cloud CI) against the RC.
4. Rebuild the release: Windows ZIP, iOS dry export, 60 s video, city images, and store frames if visuals changed. Captures need a GPU machine.
5. Run one independent score with the same method as 55/100 (three reviewers plus one skeptic per area, `QUALITY_GATE_REPORT.md`).
6. Build Dolapdere, Taksim and Nisantasi from `agent/expansion-design`.
7. Update FINAL_RELEASE_REPORT, QUALITY_GATE_REPORT, MASTER_CHECKLIST, BLOCKERS and PROGRESS with SHAs and hashes.

## 7. Rules carried over

These rules do not change:
- Never change car ids, saves, the bundle id `com.berkdemirok.midnightsyndicate` or the save-dir pin.
- No real brands. Zero cost: no paid assets, APIs or services.
- Only CC0 or CC BY assets, each recorded in ASSET_MANIFEST.json and THIRD_PARTY_LICENSES.md.
- No fake screenshots. Desktop numbers are never iPhone numbers. Without an iPhone test, write NOT RUN.
- Do not lower thresholds, slow rivals or hide recovery events.
- No force push, no push to `main`. Agents never push tags.
- Secrets and signing files never enter the repo.
- Ask the owner before spending, publishing, deleting or large downloads.
- Shared-worktree workers never run checkout, reset or stash.

# STREET EMPIRE: handover

**Updated:** 2026-12-14 (section 1; the rest is from 2026-12-07, the first version from 2026-12-01).
**Read first:** CLAUDE.md, PROGRESS.md (top sections), BLOCKERS.md, GAME.md (behaviour spec with the test behind each rule).

Nothing was deleted and nothing was force-pushed. Every old local-only branch is on origin under `archive/local/*`.

## 1. Where the code is

**Since 2026-12-14 the working head is `production/final-2026-12-14`**, candidate code b7ab853bc, release branch `rc/v1.0-final-production`.
Everything about it (gates, scores, faults, builds) starts at `docs/art/review/final_production/INDEX.md`. `main` (2aaee500) was not
touched; nothing of this branch is merged there. The paragraphs below describe the state of 2026-12-07.

**Working head: `subq/premium-final-production`, open as PR #16 against `main`.** `main` is still the 2026-12-01
baseline (`ae5319fd`, PR #11 merge `4688a977`). PR #16 carries everything since then: 1,224 commits, about
15,500 files. It contains every commit of PRs #12 (Barcelona, city platform, cloud CI), #13 (Istanbul: Yildirim,
Dolapdere, Taksim, Nisantasi, car LOD on Low), #14 (cloud sprint, road AO fix, balance proposals) and #15
(ChatGPT premium-production slice), plus `wip/low-car-lod`, `agent/expansion-yildirim` and waves 3-12. Those PRs
can be closed as superseded once #16 is merged; do not merge them on their own.

| Wave | What (head commit) |
|---|---|
| 3-6 | Phone garage/UI fit, Bogaz facades, physics lane change, audio v3, race start, premium showroom, night shopfronts, compact phone HUD |
| 7 | Asset hashes, guard-rail scrub, Bogaz storefront LOD, LOD0 normal-seam repair, V8 loops from a real CC0 recording |
| 8-9 | Facade depth (Galata, Maslak, city_01 districts), Bosfor exhaust normal seams, Low parked cars on LOD2, real I4 loops |
| 10 | Seven makers renamed (Vexron, Blackridge, Aerovane, Kairova, Ravenholt, Voltrone, Nightforge), 30 model names, 14 emblems; car ids unchanged (`8f5a3abb`) |
| 11 | 30/30 distinct handling identities (`dca73bd9`), per-district identity for 7 Istanbul districts (`df9be610`), V8/I4 loops rebuilt (`b00f4803`), AI personalities and real overtaking (`6970d5ce`) |
| 12 | Speed-surge lens and look-ahead, nitro FOV punch, impact shake, G-force lean (`d193eb98`); roofscape kit, 12 pieces (`79c6f18e`); V6 loops (`849c4c6d`); six hero cars with real brake discs (`3d8a89de`); start gantry, HUD at speed, results (`e6e12146`); GAME.md (`94482bcf`) |

Last recorded numbers (PR #16, head `d193eb98`): full suite 1,148 tests, 0 failed on CI run 47698139076; asset
manifest 1,526 records, 0 failing; Bogaz Low launch 227,108 tris / 191 draws (budget 230k / 230), desktop GPU, not
an iPhone number; iOS candidate run 47684745695 (no upload, no signing).

## 2. Branches that are not in PR #16

| Branch | State |
|---|---|
| `agent/expansion-design` | One design-doc commit not merged; the districts it describes are built. Reference only |
| `wip/probe-tests-ef1`, `wip/probe-layout-ef1` | Throwaway probes. Not for merge |
| `archive/local/*` | Reference only |
| PRs #1-#9 | Old candidates. Not merged on purpose |

## 3. Open problems

- **Evidence frames are release assets now** (owner decision 2026-12-07): the 3,821 PNG/JPG capture frames
  (3.2 GB) under `evidence/screens/` moved to release `evidence-frames-2026-12-07`; `evidence/screens/FRAMES_INDEX.json`
  maps each path to its zip, JSON/MD reports stay in git, and `.gitignore` keeps new frames out. Git history still
  holds the old frames, so the repository size on GitHub (about 11 GB) only shrinks with a history rewrite, which
  needs a force push and the owner's go-ahead.
- **No iPhone number exists** (B2). The two missing parity items are both on-device: 60 fps on iPhone 13+ and the
  High budget re-check. "App Store ready" cannot be said.
- **Budget counter** (B23) still undecided; the wave 12 roofscape added High-only geometry.
- **Owner decisions:** economy and defences (B13, B20, B28, B32, B34, `docs/design/BALANCE_PROPOSAL_2026-12-02.md`),
  trademark search for the new maker names (B18), App Store Connect products (B24), store name.
- **Not judged by a person:** driving feel, engine sound, whether a human can win the field (B33).
- The independent quality score was last taken on q85 (52/100, 2026-12-02); the "parity 90.2" in PR #16 is the
  `replica/features.csv` must-have checklist measured against our own spec (GAME.md), not a quality score.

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
gh run list --branch subq/premium-final-production
gh run view <id> --log-failed
```

CI workflows: `ci.yml` (full suite plus asset validation on every push and PR, all branches), `build-windows.yml`, `build-ios.yml` (needs the owner's secrets, run by tag), `build-iap-plugin.yml` (macOS, StoreKit plugin compile and export check, no signing).

iOS dry export, local: put a temporary Team ID in `game/export_presets.cfg`, export, then `git checkout -- game/export_presets.cfg`. Never commit a Team ID.

## 6. Suggested order

1. Owner: merge PR #16 into `main`.
2. Close PRs #12-#15 as superseded by #16.
3. Owner: one TestFlight build on a real iPhone with the in-game performance card (ROADMAP steps 1 and 4).
4. Decide B23 from the phone numbers; cut High geometry if TOTAL is the counter.
5. Owner decisions listed in section 3, then a human play test.
6. Re-run the independent score with the `QUALITY_GATE_REPORT.md` method.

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

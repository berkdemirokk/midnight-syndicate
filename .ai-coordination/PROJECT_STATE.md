## 14 December 2026 · Final production candidate (supersedes everything below)

Branch `production/final-2026-12-14`, candidate code **b7ab853bc**, release branch `rc/v1.0-final-production`. `main` (2aaee500), `rc/v1.0` (89d60096) and
`rc/v1.0-final` (b0a3134a) are untouched. TestFlight build **54** (b7ab853bc) is the version 1.0 in App Review: submitted 15 December 2026, 00:26 TRT, on the owner's order of 23:45, state "Waiting for Review" at 00:27.

Content: 73 events in seven Istanbul districts by day, at sunset and at night, 30 cars, upgrades, paint, rims, a basic police chase,
traffic, replay, four languages, offline, free, no purchases.

- Workflows on this commit: ci passed, career-bot in progress, Windows in progress, iOS passed. Blender check passed on 13e106e76, no model changed since.
- Measured on 5be37f7d8 (old camera), not repeated: eight races in a row at 60 fps, worst p99 17.51 ms, peak 3776 MiB.
- Independent score 66.7 / 64.2 of 100 for pictures of 5be37f7d8; about 48 for the whole game on 88bafc9a8. Target 90: not met.
- Physical iPhone: NOT RUN by the team.

All documents: `docs/art/review/final_production/INDEX.md`.

---

## 13 December 2026 · Production update through 8aa02f5d

Branch production/asta3-2026-12-13 from 96e98e38. This entry supersedes earlier status below. No main or RC changes. No TestFlight upload.

Runtime 8aa02f5d includes garage framing, vehicle and shore rendering, traffic warm-up and static skyline fixes. Local targeted tests passed. Check Actions on the production branch for build and career results. Device qualification is open.

---

## 13 December 2026 · ASTA 3 follow-up

Base 96e98e38. Runtime changes through 85442ec7 passed CI, Blender, Career Bot and both builds. GitHub branch production/asta3-2026-12-13 now points to 23f206e5 with the warm-up capture fix. Ten day/night views verified in docs/art/review/asta3/Ortakoy.jpg. Local 500c1415 drains audio before the test and capture runners quit. Three 46-test runs passed without audio leak diagnostics. No changes to player driving or audio mixing. TestFlight disabled. The original Chrome coordination tab was unavailable at follow-up.

<!-- prior checkpoint -->
## ASTA 3 · 2026-12-13 · production/asta3-2026-12-13

Base 96e98e38 (game matches b0a3134a). Integration 85442ec75772d0cbb75a7a62ad19d4f05ad083d2.

4ba17a7d releases wheel mesh pins, samples frame times and applies the selected finish in races. ff2248c8 adds 24 triangles per Aurelion LOD 0–2 for splitter supports. 85442ec7 adjusts the garage camera and lens, Bosphorus wet asphalt and daylight nitro. Blocked free poses 37 → 0. Local tests 37 product, 18 gap, 25 FX passed. Asset validation 1779/0.

<!-- earlier -->
# Project state — 2026-12-12 18:10

**Game:** STREET EMPIRE, an original arcade street racer. Engine Godot 4.7.2, Mobile renderer, landscape, iOS-first, offline.
**Scope:** 7 Istanbul districts (Ortaköy/Boğaz, Galata, Taksim, Nişantaşı, Dolapdere, Maslak, Yıldırım) and a 30-car catalogue.

## Branches
| Branch | SHA | State |
|---|---|---|
| main | 2aaee500 | untouched |
| rc/v1.0 | 89d60096 | frozen v1.0 RC. CI ✅ 48980037122, build-windows ✅ 48980048802, build-ios (compile only, no upload) ✅ 48980051714, career-bot ✅ 48976798792 (on 09973bb8) |
| visual/aaa-overhaul | see `git log` | AAA visual rebuild (gates 1-5). Includes rc/v1.0 |
| aaa/garage, aaa/ui, aaa/camera, aaa/cars | — | per-team branches, merged into visual/aaa-overhaul after review |

Open PRs: #28, #29, #31, #32. These are older lines whose content is already in rc/v1.0. None targets visual/aaa-overhaul yet.

## Quality status, honest
- The owner rejects the current visual quality. No release decision until an independent score of at least 90.
- **Gate 1** (garage + Aurelion + new UI), independent red team:
  - R1: 57/100, REJECT.
  - R2: 66/100, REJECT. Details in QUALITY_AUDIT.md.
  - Round 3 is in progress.
- Gates 2-5 not started: Ortaköy race, HUD and camera; results and reward; rollout to all cars and districts; regression, perf and builds.

## What exists and works (tests, not visual proof)
- Career loop end-to-end: the career-bot workflow is green on 09973bb8.
- Traffic: the head-on deadlock respawn and crawl fix landed in rc/v1.0 (4b9009be).
- Garage framing solver plus regression test: 30 cars × 7 screens × 4 sizes, all inside the free rect.

## Known not done
- No real iPhone test: **NOT RUN**.
- Race-side gates not started: chase camera evidence, HUD, speed feel, audio, Bogaz/Taksim Low prim budget (~235k vs 230k).
- Only Aurelion has had the automotive pass. Lumessa, Kagero and the other 27 cars still need it.

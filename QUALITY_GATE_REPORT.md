# Quality gate report

## Latest: fx/pr14-gpu 7879e90e (code 27441073, round 3), 2026-12-04 04:10

**Result: 52.5/100 after the skeptic (reviewers 55.5). The earlier score was 51.5. Target not met.** Workflow `wf_69ea669c-84f`.

| Area | Max | Reviewer | After skeptic |
|---|---|---|---|
| City and lighting | 25 | 13 | **12** |
| Vehicles, garage, UI | 40 | 23.5 | **22** |
| Physics/AI, performance | 35 | 19 | **18.5** |

**Round 3 brought:**
- the Tenko R gearbox fix (the gear readout was right, the ratios were wrong);
- Low night with baked wet reflections and road AO;
- a wider and lower chase camera at speed, plus a rival nitro glow;
- the garage wallet plate and clearer HUD labels;
- more roster variety and a showroom menu;
- railings and CC0 walls on the side-district facades.

GPU verify `20261204_032442` has 0 cells over budget. These are desktop numbers, not iPhone numbers.

**Skeptic's key point:** the iPhone build starts on the Low preset. On Low:
- the side-district facades are flat or pixelated;
- the default Vampa paint shows white blotches;
- road blobs remain.

Round 4 works on Low and the phone profile first.

**Builds:**
- TestFlight 1.0 (12) from 9d2040c7.
- TestFlight 1.0 (13) from 7879e90e is in progress.

**Biggest single gain left (+4):** a real iPhone measurement. It needs the owner's device.

## Latest: fx/pr14-gpu 9d2040c7 (code 7fe6ef0c), 2026-12-04 01:40

**Result: 51.5/100 after the skeptic (reviewers 56). Target not met.** Independent workflow `wf_71f73778-a11`, rubric unchanged.

| Area | Max | Reviewer | After skeptic |
|---|---|---|---|
| City and lighting | 25 | 13 | **12** |
| Vehicles, garage, UI | 40 | 24 | **22** |
| Physics/AI, performance | 35 | 19 | **17.5** |

The score is flat against 52 (2026-12-02, an older build). This round fixed the cloud-sprint regressions and brought back the looks the 2026-11-29 golden build (5beffe7b) had:
- night underglow and wet mirror;
- dark day asphalt;
- the Maslak tower canyon;
- the Tenko R stripes.

**Strengths:**
- GPU verify `evidence/gpu_verify/20261204_010608` has 0 cells over budget, the first time in this project. These are RTX 5060 Ti desktop numbers, not iPhone numbers.
- Career bot covers 85/85 events.
- The bot drift controller is robust (B36).

**What still costs the most points:**
- The race start leaves the player 5th-6th, and the HUD shows gear 1 at speed.
- There is little sense of speed. The radial blur and the always-on speed lines stay off by the owner's decision of 2026-11-30.
- The side districts are box canyons.
- The roster has duplicate hulls and vintage cars in the street line-up.
- The main menu shows a grey void.
- The garage and HUD layout have small clips.
- The Low night road is not wet. Road AO is off on 6 tracks (B35).
- Nothing has been measured on a real iPhone.

Round 3 works on these.

**Builds:**
- TestFlight 1.0 (11) was uploaded on 2026-12-03 from e6594d0c.
- A build from 9d2040c7 is in progress.

## Latest: q85 local GPU sprint, branch `q85/integration`, 2026-12-02 morning

**Result: 52/100 after the skeptic (reviewers 57). Target 85: NOT MET.** Scored on `87549b92` (all six lanes merged; code frozen at `9bf7657e`). Independent workflow `wf_996e5a58-787`: one reviewer per area, then a skeptic who opened the images.

| Area | Max | Reviewer | After skeptic | Main reasons |
|---|---|---|---|---|
| City and lighting | 25 | 13 | **12** | Galata, Bogaz and the City/Maslak nights read as real places. Taksim and Nisantasi still read as the same sandstone slab corridor. Road checkerboard tiling. Montjuic edge is empty after the wall removal. Unlit white quads in Bogaz and Dolapdere at night. |
| Vehicles, garage, UI | 40 | 23 | **21** | Neon is gone and the HUD clipping is fixed. The car is still under 55 % of the width, and the UI covers the car at 19.5:9. Paint still looks blotchy on the Tenko R and the Voile R. No softbox highlights. |
| Physics/AI, performance | 35 | 21 | **19** | Over-budget cells 22 to 8 (2 of the 22 were measurement errors). Dolapdere and Montjuic hitches gone. The career bot cannot finish 6 events, nisantasi_reverse among them, so the career-bot workflow is red (B33). No iPhone data. |

**What changed since the baseline `f2bfbd97`:**
- Garage: no neon, satin red metal, softer floor, graphite wall band, HUD clipping fixed.
- Tenko R: retopologised, so the zebra is continuous. LOD0 is 93.8k triangles and draw calls are unchanged.
- Istanbul: Taksim, Nisantasi and Dolapdere use their own buildings. Galata rails read as steel. After the score, Taksim and Nisantasi also got 24 original shop signs.
- Barcelona: dressing added (signs, xamfra corners, sea railings). The Montjuic walls were removed after the review.
- Career bot: covers all 85 events. drift_harbour recovery fixed, finish lines added, save v9 with migration.
- Performance (from the GPU runs below):
  - All High chase cells pass.
  - Dolapdere High night p99 192.6 ms to 4.8 ms; Montjuic line50 p99 283.8 ms to 1.6 ms.
  - Still over budget: Bogaz Low chase (243k / 246) and race-start peaks on Bogaz, Galata, Yildirim, Taksim and Dolapdere.

**Evidence** (all numbers from the RTX 5060 Ti desktop, never iPhone numbers):
- GPU runs, each with `GPU_VERIFY.md`, contact sheets and before/after pairs:
  - `evidence/gpu_verify/20261202_001304`: baseline.
  - `evidence/gpu_verify/20261202_043737`: integrated build.
  - `evidence/gpu_verify/20261202_051201`: fix check after the score.
- Lane evidence: `evidence/screens/garage_q85/`, `evidence/screens/tenko_retopo_q85/`, `evidence/playthrough/career_bot_q85.json`, `GRAPHICS_BENCHMARK.md` (q85/perf section).
- CI: 937 tests, 0 failed, on `87549b92` (run 46791277376). Windows build succeeded on `87549b92` (run 46791284929).

**Final build:** CI on `8aad2006` (code = `e467d438`): 937 tests, 0 failed (run 46794036414). Windows build run 46793243222 on `e467d438`: `StreetEmpire-windows-x64.zip` SHA256 `484e97bd83349155b7bc7675c940a69830d21e0407d10de0d730668d4647faf4` (artifact zip digest `a7007b6f414c7df28da8f78c8992b64029ba042764effc9e3348b95d42e67fbb`, 512 MB, GitHub Actions artifact, not downloaded).

**Not re-scored:** the fixes after the score (`00618dfa` garage FinGlow strip, `5212e979` district signs) were checked in `20261202_051201` but not scored.

**Still NOT RUN:**
- Real iPhone performance, thermals and memory.
- StoreKit purchases.
- Xcode build.
- App Store submission (needs the owner's approval).

**What blocks a higher score:**
1. District geometry for Taksim and Nisantasi needs a landmark and real relief: a square, a tram, deeper reveals, a different limestone.
2. Garage framing: the car needs about 55-60 % of the width, and the UI must stop covering it at 19.5:9.
3. Paint surfaces on the licensed cars other than the Tenko R.
4. The career balance decisions in B31-B33 (nisantasi_reverse, defence grind, Barcelona economy), which are the owner's call.
5. Bogaz Low budget.
6. Measured iPhone data.

## Latest: Istanbul cloud head (PR #13, b5313eb5 / CI-green 569964e0), 2026-12-01 evening

**Result: 55/100 (one independent reviewer, same rubric). Target 85: NOT MET.** City 13/25 carried over (not re-scored), vehicles/garage/UI 22/40 (partly re-scored, no change), physics/AI/performance 20/35 (partly re-scored, no change).

| Area | Max | Score | Fresh evidence | NOT RUN |
|---|---|---|---|---|
| City and lighting | 25 | 13 (carried from 3dfbed50) | none: software Vulkan in the cloud ran out of memory on every race scene | every track frame of this build, including Dolapdere, Taksim, Nisantasi and the Yildirim details |
| Vehicles, garage, UI | 40 | 22 | garage overview before/after (graphite turntable), career screen before/after (Neighbourhoods tab), cloud lavapipe captures in `evidence/screens/garage_cloud_s21/` | the 30-car catalog, store frames, phone aspect captures, GPU LOD transitions |
| Physics/AI, performance | 35 | 20 | CI 898 tests green on 569964e0; career bot `evidence/playthrough/career_bot_cloud_s21.json` (51 races, 0 blocked, 0 errors; drift_harbour 2 stuck, 1 reset) | GPU primitives/draws/frame time/hitches (B29), iPhone (B2) |

Reviewer's blocking list: (1) no city render of this build; (2) no GPU or iPhone performance data, old High over-budget numbers (Bogaz 619k, Galata 549k) still the latest; (3) the garage hero car body reads low-fidelity (smeared reflections on the Tenko R hood and flank); (4) garage/UI shown on one screen and one car only, older skeptic findings unrefuted; (5) drift_harbour stuck/reset, the new districts are not in the bot's 51-event list; (6) hitches unmeasured. Correction pass: the new district test metrics were missing from `evidence/test_results.json` and are now recorded.
Next step that can move the score: the owner's `py -3.10 tools/gpu_verify.py` run on the RTX 5060 Ti (city frames, budgets, frame times, contact sheets), then a re-score.

## Latest: build `3dfbed50` (round 4 merged), 2026-12-01 09:30

**Result: 55/100 (independent, after the skeptic pass). Target 90: NOT MET.** Reviewers gave 13 + 23 + 18 = 54. Skeptics: city stays 13 (two half points off, two half points back); vehicles/UI 23 to 22 (vehicles 13 to 11, UI 10 after one point off and one back); physics/AI/perf 18 to 20 (two points restored with file evidence, none removed).

| Area | Max | Reviewer | After skeptic | Change since 3230e15e |
|---|---|---|---|---|
| City and lighting | 25 | 13 | **13** | Sunset now golden hour, City night Low patch gone, lens drops removed; but store frame 01 shows floating hillside houses and a magenta tree streak, Bogaz side walls flat, sunset is a colour wash |
| Vehicles, garage, UI | 40 | 23 | **22** | Garage sill fixed, tabs 132 px; skeptic found old livery showing through a repaint, a bumper corner sticking out on `arden_bruiser`, a schematic city map and mixed profiles across store frames |
| Physics/AI, performance | 35 | 18 | **20** | Career on the head build: 65 races, 0 blocked, 2 stuck, 0 teleports; traffic contacts are measured (skeptic corrected the reviewer); finale loss was under-levelled, not broken. Still no iPhone data, hitches −56 %, TOTAL budget over on High Bogaz and Galata |

Workflow journal: `wf_5e376167-09c`. (An earlier pass on this build, `wf_39608b95-955`, was discarded: its capture agent quit before its runs finished and the reviewers scored stale frames.)

## Previous: build `3230e15e` (round 3 merged)

**Date:** 2026-12-01 (overnight final sprint). **Build scored:** `3230e15e` (round 3 merged), evidence commit `a9efe9ee`.
**Machine:** Windows 11, RTX 5060 Ti 8 GB (desktop). No iPhone numbers exist (B2).

The scale is the owner's 100-point gate. The internal target is 90/100.

**Result: 53/100 (independent, after an adversarial pass). Target 90: NOT MET.**

How the score was made: three independent reviewers each scored one area from the real images and logs (read-only, told to default low when evidence is missing). They gave 14 + 25 + 20 = 59. One skeptic per area then tried to refute each awarded point against the files; the skeptics removed 6 points and restored none. The lead does not raise any score. The session 19 lead self-score of 83/100 is withdrawn: it was not independent.

| Area | Max | Reviewer | After skeptic | Main reasons |
|---|---|---|---|---|
| City and lighting | 25 | 14 | **13** | Istanbul reads at a glance (Bogaz bridge and mosque, Galata tower, cobbles, tram rails) and the day grade and High night wet roads improved. Not photoreal: flat landmark materials (mosque, yali, hillside houses), untextured side walls, Neon Wharf has no port read, Maslak reads as a generic downtown. Low night FAILs still visible: City grey patch and black wedge, Bogaz orange road. City and Maslak sunset look like night. |
| Vehicles, garage, UI | 40 | 25 | **23** (14 + 9) | 30 licensed or own cars, 19-20 draws each, LOD0-3. 4 Gallatin cars share one body; 6 Lodos vintage cars are less detailed; materials are mobile grade. Store frame 05 garage: sawtooth band on the sill, smeared paint, clipped 4th card, thumbnail colour mismatch, logo shown twice, small camera tabs. EN percent format fixed (`51%`). |
| Physics/AI, performance | 35 | 20 | **17** (12 + 5) | Career bot on a fresh profile: 52 races, all 4 districts, 0 blocked, 0 stuck, 0 teleports, 0 script errors (`evidence/playthrough/career_bot_final.json`, built at `a7076e96`, not re-run on `3230e15e`). Bot only, no human playtest. Galata start: a rival stops across the kerb and the player is in gear 1 at 10 s in every capture. Hitches: warm-up cuts post-GO compiles 225 to 100 (-56 %, same commit, cold cache), target -95 % not met. Budgets pass on the per-frame counter, fail on the TOTAL peak (High Bogaz 619k, Galata 549k primitives against 450k); which counter rules is an open lead decision. No iPhone data. |

Evidence: `evidence/screens/final_r3/tod_high_sheet.jpg`, `tod_low_sheet.jpg`, `COUNTS.md`; `docs/release/screenshots/`; `docs/release/car_catalog_30.jpg`; `docs/design/HITCHES.md` (round 3); `GRAPHICS_BENCHMARK.md`; reviewer transcripts in the session workflow journal `wf_0ef848cd-ee5`.

## Measured changes this night (desktop)

| Item | Before | Now |
|---|---|---|
| Career completion (fresh profile, bot skill 0.97) | `drift_bogaz`, `maslak_elite` blocked; stuck 0.56, teleports 0.131 per race (S19, 84 races) | 0 blocked; 0 stuck and 0 teleports in 52 races |
| Post-GO shader compiles, Bogaz night, cold cache, same commit | 225 without warm-up | 100 with warm-up (-56 %) |
| EN store frames from the final build | 28 of 32 | 36 of 36 (B21 closed) |
| 60 s video | 960x540 upscaled, player last | native 1080p30, player 2nd then 1st from 49 s (no traffic, fast car, autopilot skill 1.0) |
| Exported build `user://` shader-cache error | seen in smoke log | not a code bug: only when `APPDATA` is unset; clean with `APPDATA` set |

## What blocks 90

1. Photoreal city: landmark and facade materials, Neon Wharf port identity, Maslak tower variety, Low night roads, sunset grade (round 4 lane `sunset-low` covers the grade and Low roads only).
2. Galata start incident (round 4 lane `galata-start`).
3. Garage hero frame (round 4 lane `garage-store`).
4. Hitches -95 %: residual compiles follow rival LOD changes meeting light classes; next lead is LOD2/LOD3 and mirror copies in the warm-up rig.
5. iPhone device session (owner): no performance claim is possible without it.

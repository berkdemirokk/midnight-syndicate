# Quality gate report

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

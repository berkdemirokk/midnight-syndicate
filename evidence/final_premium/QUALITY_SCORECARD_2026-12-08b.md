# Quality scorecard, 2026-12-08b (branch integration/merge-all-2026-12-08, head c0a7dc38)

Same rubric and weights as `QUALITY_SCORECARD_2026-12-08.md` (City and lighting /25, Vehicles garage UI /40, Physics/AI
performance /35). Independent reviewer, did not build the work. No Godot run, no commit, no file edited except this one.
Judged: the 16 track frames and 3 garage/menu frames in `evidence/screens/baseline_1208/` (all 19 PNGs viewed), their
sidecar JSONs, `docs/release/IPHONE_BAD_DIAGNOSIS_2026-12-08.md`, and CI status. Commit messages were not evidence.
Every perf number is the RTX 5060 Ti desktop, never an iPhone.

## Result: 65/100. Target 90: NOT MET. Release bar (90): NOT MET. Down 2 from 67 on this read.

| Area | Max | Old (67) | New | One-line evidence |
|---|---|---|---|---|
| City and lighting | 25 | 19 | **18** | Night frames carry it (`galata_night`, `nisantasi_night`, `taksim_night`: warm light, wet cobble). `city_day` and `maslak_day` show flat blank concrete planes and empty streets; `dolapdere_day` and `yildirim_day` walls are stair-stepped; no tram in any frame; sidewalk crowds in `taksim_day` are flat dark silhouettes. |
| Vehicles, garage, UI | 40 | 27.5 | **27** | `garage_kestrel_apex` and `garage_rear_kestrel_apex` (kestrel_apex = Cassira, green in `car_brands.gd`): glossy paint, carbon, clean wheels. The red car raced in all 16 frames is not in the garage set. One car shown of 30; collection names clipped ("Tidewater M"); upgrade panel dense. No sidecar JSON for the 3 garage/menu frames, so no preset or MSAA record. |
| Physics/AI, performance | 35 | 20.5 | **20** | Desktop sidecars only: frame avg 3.8-4.0 ms, p99 5.0-5.1 ms, 60 frames, uncapped (250-262 fps). No iPhone frame time (diagnosis doc: code reading only). Race position at 10 s is 1st in 4 of 16 frames. No speed-feel pair, no motion blur in any race frame. CI not credited (see below). |
| **Total** | 100 | **67** | **65** | |

## 10 s race position and speed, from each frame HUD (desktop, phone profile flag true, preset medium, msaa 2x, screen-space AA off)

| Track | Day: position, km/h | Night: position, km/h | HUD clock |
|---|---|---|---|
| bogaz | 3/6, 174 | 3/6, 173 | 00:10.03 |
| city | 1/6, 106 | 1/6, 106 | 00:10.03 |
| dolapdere | 3/6, 82 | 3/6, 87 | 00:10.01 / 00:10.03 |
| galata | 2/6, 113 | 2/6, 114 | 00:10.03 |
| maslak | 1/6, 125 | 1/6, 126 | 00:10.03 |
| nisantasi | 3/6, 94 | 3/6, 95 | 00:10.03 |
| taksim | 3/6, 137 | 3/6, 136 | 00:10.03 |
| yildirim | 2/6, 117 | 2/6, 117 | 00:10.05 / 00:10.03 |

Garage and menu frames: `garage_kestrel_apex.png`, `garage_rear_kestrel_apex.png`, `menu_kestrel_apex.png` (Cassira, Wharf Dash, Play).

## CI

`gh run list --branch integration/merge-all-2026-12-08 --workflow ci --limit 1`: run 48133188487, **in_progress**
(started 2026-12-08T18:41:18Z, commit c0a7dc38). Still running, so not credited. The old scorecard recorded 5 failing tests
on 4d817198 (run 47938715181).

## Inputs missing

- `docs/art/refs_local/districts/` does not exist. Concept images could not be compared side by side; judged against the
  text briefs in `docs/art/DISTRICT_TARGETS_2026-12-07.md`, `docs/art/CONCEPT_PARITY_PLAN_2026-12-07.md` and the old scorecard.
- No iPhone frame time, memory, heat or load number exists. Counted as missing, not as a pass.

## Gaps to 90 (35 points missing), ordered by points

| # | Pts | What is missing | Frame that shows it | Fix and done criterion |
|---|---|---|---|---|
| 1 | 7 | City: blank concrete planes, empty streets, no tram, stair-stepped Dolapdere and Yildirim walls, silhouette crowds | `city_day_medium.png`, `maslak_day_medium.png`, `dolapdere_day_medium.png`, `yildirim_day_medium.png` | Add traffic and facade detail to City and Maslak, de-stair the walls, add the hero tram. Done: Low and Medium 10 s frames with sidecars, no blank wall plane in the chase view, budget held. |
| 2 | 6 | No iPhone frame time (p50/p95/p99, GPU ms, thermal) | BLOCKERS B2; diagnosis doc | Owner runs the perf card after one race on a 15/16 Pro. Done: device model, iOS version and p99 on Medium recorded in `GRAPHICS_BENCHMARK.md`. |
| 3 | 6 | Hero car: raced red car not in the garage set, one car shown, paint not shown at phone profile | `garage_kestrel_apex.png`, any race frame | Capture the raced car in the garage at phone profile; 30 of 30 with sidecars. Done: raced car in garage shots, sidecar per car. |
| 4 | 4 | Garage UI: clipped names, dense upgrade panel, no 30-car set | `garage_kestrel_apex.png` (bottom row, right panel) | Fix label truncation, lower panel density. Done: no clipped name across the 30 cards at phone profile. |
| 5 | 4 | Speed feel and human play: no motion blur, no speed FOV pair, no play test | all 16 race frames | Speed FOV pair at 200+ km/h; owner plays one career chapter. Done: pair in evidence, notes in BLOCKERS. |
| 6 | 3 | Race pace: player 1st in only 4 of 16 frames at 10 s; AI spacing not evidenced | 10 s HUD, table above | AI pacing pass. Done: `race_start` tests green and 10 s positions recorded for all 16 frames. |
| 7 | 3 | Garage evidence: no sidecars for the 3 garage/menu frames, no preset or MSAA record | `garage_*`, `menu_kestrel_apex.png` | Re-capture with the harness and sidecar. Done: sidecars with preset, msaa and showroom flags. |
| 8 | 2 | CI not green on this head (still running) | run 48133188487 | Done: green conclusion on integration/merge-all-2026-12-08. |

Points sum to 35: City 7; Vehicles 6+4+3 = 13; Physics/AI 6+4+3+2 = 15.

## vs best-in-class (Asphalt-class mobile racer)

- Dense lit city: `city_day` and `maslak_day` have long blank walls and no traffic; top racers show layered, busy streets at this speed.
- Motion: no blur or speed streaks in any frame at 106-137 km/h. Galata and Taksim show only confetti.
- Crowds: Taksim crowd is flat silhouettes; top racers animate crowds.
- Car gloss: close to reference in the garage and night reflections (strongest area).
- Facade detail: Dolapdere and Yildirim walls are blocky at 10 s.
- HUD: top-left position board, top-right timer, minimap and speedo. Readable on desktop; phone sizing not checked on a device.

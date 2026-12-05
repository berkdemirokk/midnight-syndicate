# Wave 7 gameplay: recovered checkpoint `acdd634a`

Branch `wave7/gameplay` (from `333ed491`), worktree `w7-gameplay`.
Machine: Windows 11, RTX 5060 Ti 8 GB, Godot 4.7.2 stable, Jolt Physics, headless 60 Hz (no GPU render used).
Evidence logs for every number below are in this folder.

## What `acdd634a` is

`acdd634a` (`checkpoint/premium-rail-and-bogaz-20261205`, "Checkpoint pending rail and Bosphorus Low candidates")
is a merge commit with parents `333ed491` and `4a45f5cf`. `4a45f5cf` is a stash index commit
("index on chatgpt/premium-production: 333ed491 ...") whose tree is identical to `333ed491`: it carries no
content of its own. The checkpoint's whole diff versus the base is therefore in the merge tree itself
(an evil-merge / stash-apply tree):

- `game/vehicles/arcade_car.gd`, `game/vehicles/car_spec.gd`, `game/vehicles/specs/noctra_sable.tres` (guard-rail scrub)
- `game/world/istanbul_bogaz/bogaz_shore.gd` (far-shore tree crown mesh)
- `evidence/test_results.json` (generated test output: 175 test files, 0 failures at checkpoint time)

The older commits in the checkpoint's history (`67dc1f36` post-race wait, `a0d0bafa` low-friction wall contacts,
`b7b40fbf` chase camera, `333ed491` audio blend) are already ancestors of `wave7/gameplay`. Nothing of them was
re-applied, so PR #15 camera/audio/race-flow behaviour is untouched.

## Recovered and validated

1. **Guard-rail scrub** (`arcade_car.gd`, `car_spec.gd`, `noctra_sable.tres`).
   TrackGuard is deliberately frictionless so a scrape never loses everything to seams. After
   `GUARD_SCRUB_DELAY_S` (0.25 s) of continuous contact with it, the tangential speed is bled by
   `spec.guard_scrub_coefficient` (0.2 on the Sable) times the normal impulse the wall carries, divided by mass.
   A clean glance keeps its original collision response; only a sustained rub loses speed. I removed the
   checkpoint's node-name check (`name == "GuardRails"`) and detect the wall by its guard layer (32) plus its
   frictionless, non-rough material and near-horizontal contact normal: same measured behaviour, no dependency on
   a node name, and the existing guard-material test in `test_handling_feel` now exercises the path.
2. **Bogaz far-shore crown mesh** (`bogaz_shore.gd`). One 5-sided dome for every preset instead of 7 sides on Low.
   Measured with `preset_override`: Low crown triangles 3976 -> 2840 (-1136, 568 crowns), High unchanged
   (1249 crowns, 18 735 triangles). 650 m+ from the road, so the silhouette does not change.

## Rejected

- `evidence/test_results.json` churn: generated output, not source (the task says to ignore evidence churn).
- The checkpoint's rewritten comment in `bogaz_shore.gd` (it dropped the High/Medium history); replaced by a
  comment that keeps the old information and explains the Low change.

## Measured before/after

Wall contacts, `test_wall_glance_tracks` (real tracks, Sable, throttle held, 15 deg into the kerb, 8 spots x 2 sides
x 120/200 km/h, 160 runs):

| track | slow runs (<40 km/h) base -> cand | pinned runs base -> cand | worst yaw rad/s base -> cand | mean end speed base -> cand |
|---|---|---|---|---|
| bogaz | 0 -> 0 | 0 -> 0 | 3.6 -> 3.6 | 225.1 -> 208.8 km/h |
| galata | 0 -> 0 | 0 -> 0 | 3.5 -> 3.5 | 218.8 -> 201.1 km/h |
| yildirim | 0 -> 0 | 0 -> 0 | 3.9 -> 3.9 | 187.4 -> 183.3 km/h |
| city_01 | 0 -> 0 | 0 -> 0 | 3.6 -> 3.6 | 203.9 -> 193.7 km/h |
| maslak | 0 -> 0 | 0 -> 0 | 3.6 -> 3.6 | 217.6 -> 203.6 km/h |

Paired per run (same spot/side/speed): end speed mean -12.5 km/h over 5 s of sustained scrape (120 km/h runs
-11.6, 200 km/h runs -13.4), minimum speed mean -0.6 km/h (worst single run -25 km/h, yildirim s=502 side=1
200 km/h: min 149 -> 124 km/h, still no pinning). Head-on and guard-in-front suites unchanged (0 failures,
`bogaz_headon_through` etc. all 0).

Guard glancing retention (`test_handling_feel::test_guard_glancing_speed_retention`, box wall on guard layer,
frictionless) unchanged: 120/15 deg 0.885, 120/30 deg 0.788, 200/15 deg 0.906, 200/30 deg 0.801 (minimums 0.84 / 0.74).

High-speed stability: `test_vehicle::test_top_speed` lateral wander 0.00001 m; the 200 km/h wall runs keep the same
impact yaw clamp behaviour (worst 3.9 rad/s on yildirim, same as base) and no pinned run. The scrub acts on
tangential velocity only, never on yaw.

## Tests

- Final relevant set (32 test files: handling, vehicle, physics/wall, race_scene, ai, Bogaz shore, mobile readiness,
  perf modes/presets): **175 tests, 0 failed** (`gameplay_wave7_final_relevant.txt`).
- Re-run on the exact committed files after the last edits: **33 tests, 0 failed**
  (`gameplay_wave7_final_verify.txt`, handling feel + vehicle + wall friction rule + Bogaz shore).
- The checkpoint itself recorded 175 test files with 0 failures in its `evidence/test_results.json`.

## Commits

- `wave7/gameplay`: guard-rail scrub recovery, Bogaz Low crown mesh, this evidence folder.

# Engine study: tracks, elevation, new-district path, mobile budget (base `f4ca1a6d`)

Read-only study, no Godot run. Slopes come from centreline JSON, not a physics test.

## 1. Does the pipeline support elevation? Partly: baked road yes, runtime logic flat-only

Supports height:
- `assets_src/world/tracks/build_road.py` takes control points (`CP`, line 31; z = height in Blender) through a centripetal Catmull-Rom (`cr_closed`, about line 190). Z is Gaussian-smoothed with sigma 6 m (`SZ = gsmooth`, about line 245); slope, banking (`BANK`), elevated deck (`ELEV`), trench (`CUT`) and tunnel (`TUBE`) derive from it. `road_pt()` adds crown and bank; kerbs and structures extrude relative to local height; edge barriers `build_edge_barriers` line 566.
- Centreline JSON stores per-sample `pos[1]`, `tangent`, `right`, `bank_deg`, `width`, `edges`. Measured max slope: City 01 2.7 %, Maslak 3.4 % (z -4.2 .. +4.8 m), Bogaz 1.9 %; Galata is dead flat.
- `city_builder.gd:236-249` keeps y in the `RacingLine` Curve3D; `Track._build_line` (`track.gd:62`) keeps y in `_pos`, so `get_point_at()` returns real heights; props, parked cars and sidewalks sit at `_c_y + SIDEWALK_LIFT_M`; grid slots keep height (`track.gd:304`).

Flat-only:
- `track.gd:63` builds `_xz`; `get_progress` (148-167) and `_nearest_sample` (248-269) search XZ only. A hill that overlaps itself in plan (switchback) is ambiguous; today only the hint window (`search_window` 120 m, `track.gd:23`) resolves the City 01 overpass.
- Tangent, curvature and speed profile are flat: `track.gd:64-67` zeroes `d.y`; `_profile` (81-96) has no slope term (11 m/s2 braking, 9 m/s2 accel ignore grade). `ai_driver.gd:360` flattens the pursuit vector. `get_lateral_offset` (209-215) ignores y.
- `RaceManager` gates are virtual quarters by progress (`GATE_COUNT = 4`, `race_manager.gd:18, 477-478`); the `CP*` Area3Ds from `_build_checkpoints` have no consumer. No checkpoint height problem, but no real checkpoint either.

Conclusion: grades up to 3.4 % are shipped and proven. Istanbul hills (Dolapdere climb 8-12 %) are not; road bake and runtime both need work.

## 2. Minimal spline-height design

Data: keep `cp`; add `config.road.grade_max`; replace the global sigma-6 smoothing with per-config `z_sigma`; optional `z_profile` pins; centreline JSON gains `slope` (dy/ds) and `vert_curv` per sample.
Mesh: no new mesh code for gentle grades; assert max |slope| below config and log it in `report.json`. Keep vertical curvature within suspension travel (raycast suspension `arcade_car.gd:181-195` loses ground on a sharp convex crest). Hillside streets need per-side ground height instead of the global `GZ = -0.3` plane (retaining walls via `absz(GZ)` already handle `ELEV`/`CUT`).
Collision: road and wall GLB `-col`/`-colonly` import as trimesh; check seams at 2 m spacing for lips with ray probes (`ai/diag_probe_walls.gd`).
Runtime (small):
1. `Track`: add `_y`, `_slope`; `get_progress` optional `y`, reject candidates with |dy| > 3 m when no hint or the hint fails.
2. `_profile`: add `+ g * slope` to accel and brake limits.
3. AI: keep the flat right vector; read y from the line; slope-aligned reset basis so a reset does not land nose-first.
4. Camera: `chase_camera.gd` raycasts are world-space; check the crest only.
5. Checkpoints: drop dead `CP*` areas or rotate the box to the slope.

Test zone FIRST: a 300 m hill strip on `dev_track` (+8 % for 80 m, crest, -10 %). Tests: ray grid vs mesh y with gap < 2 cm; AI 5 cars x 3 laps via `diag_ai_stuck.gd` and `diag_solo_track.gd`; `report.json` slope and curvature caps; progress monotonic with no gate skipped; frame cost via `perf_probe.gd`.
Acceptance: zero new `stuck_count`/`reset_count` versus the flat baseline (`test_city_race` limits `MAX_STUCK_TOTAL` 8, 3 per car), `reset_count` 0 on a clean solo lap, 0 script errors, median frame within +3 %, draws within the preset budget, all tests green.

Expansion consequence: Dolapdere vertical profile is adapted by 0.7 (steepest 8.3 %) so phase 1 only has to prove about 8 %.

## 3. Adding a district end to end (Galata is the template; commits 437b8ce6, cb7d7969)

Content: `assets_src/world/tracks/configs/<id>.json` (via `make_config.py`); `build_layout.py` then `build_road.py` (road GLB, AO PNG, centreline JSON, `materials.json`, `report.json`); `tools/ship_world.py` to `game/assets/world/<id>/`; `game/world/<id>/<id>.tscn` (Node3D with `city_builder.gd`, exports `track_name`, `layout_path`, `road_glb`, `catalog_path`, `centre_path`, lighting; children `Geometry`, `RacingLine`, `StartGrid`, `Checkpoints`, `Lighting`); optional district script hooked in `race_scene.gd:381`; per-track tables in `photo_fronts.gd`, `street_props.gd:24`, `greenery.gd:57,231`, `time_of_day/track_grade.gd:14`.
Career and save: `race/events.gd` `TRACK_*` plus rows appended at the end; `race/districts.gd` row (`id`, `rep`, `boss`, `leader_car`, `tune`, `cash`, `from`, `qualifiers`); side districts are not chapters, keep `MAIN_DISTRICTS = 4`; `_migrate` ladder in `core/game_state.gd` (729-808) bump `CURRENT_VERSION`; `_sanitize` (661-685) tolerates unknown ids. Never reorder events.
UI: `district_map.gd` `NODE_AT` (line 30), `event_select.gd:316`, `core/free_race.gd:16-26`, `ui/i18n.gd` keys (TR and EN), thumbnails.
Tests: copy `test_istanbul_galata.gd` and `test_district_galata.gd`; update counts in `test_events.gd:39` (49), `test_modes.gd`, `test_domination.gd`, `test_goals.gd`, `test_career2.gd`, `test_career_bot.gd`.
Docs and evidence: `docs/design/ISTANBUL_<X>.md`, `ASSET_MANIFEST.json`, `THIRD_PARTY_LICENSES.md`, gate captures under `evidence/screens/<x>_gate`.
Minimum seven files per district. A truly connected multi-route network does not fit the one closed `RacingLine` per Track scene; cheapest route is one closed loop per scene with shared hub kit and matching heights. Do not plan a multi-route network in this pass.

## 4. Mobile budget for a dense street

Source `GRAPHICS_BENCHMARK.md` (desktop only, no phone measured). Draw calls worst frame: Low 250, Medium 350, High 500; primitives 450 000. Measured: Maslak day 227 / 313k (High, Medium), 201 / 241k Low; Bogaz sunset Low 263 / 239k (over the Low budget); Bogaz night High 390 / 328k; City 01 night Low 245 / 233k. Cars: LOD0 about 17 draws and 93k prims, LOD1 44k, LOD2 9.6k; a 6-car pack adds about 100 draws.
`city_builder.gd` rules: building LOD0 to `lod0_end_m` (45; Galata 50), LOD1 to `lod1_end_m` (180; Galata 150), far LOD2 as MultiMesh per (asset, chunk) with per-building subset selection; props MultiMesh per (file, chunk, category, mesh child), `prop_far_end_m` 200-250, `chunk_m` 240; merged chunk prop colliders; light budget per 240 m chunk; parked cars per-cell MultiMesh (a city-wide one cost 1.44M prims); occluders per first-row building.
Implication: Low is the binding preset. Dense storefronts must come from a small kit with heavy reuse, LOD0 under about 50 m, capped lit-shop emission. Target at most 230 draws and 230k prims on Low for the worst view. Bogaz already misses Low at sunset, so an optimisation pass precedes any new district.

Not done: no Godot run; `build_layout.py` (1 341 lines), HUD and minimap (`get_minimap_points`, XZ only, `track.gd:240`) not read in detail; the 8-15 % Istanbul grade is an estimate, not repo data.

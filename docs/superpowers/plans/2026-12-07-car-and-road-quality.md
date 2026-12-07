# Car surface and wet road quality round: Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Bring car paint reflections and the wet road up to the market leaders' per-frame bar, proven on six hero cars and two tracks, then rolled out to all 30 cars and every wet track.

**Architecture:** A measurable gate first (paint-normal disagreement read from the shipped GLBs, a Godot test; Cycles zebra renders for the eye), then fixes at the source in the Blender vehicle pipeline (`prepare_vehicle.py` paint normals, optional fairing, `retopo_body.py`), then shader work (`car_paint.gdshader`, `wet_asphalt.gdshader`, `underglow.gd`), then harness captures and an independent score.

**Tech Stack:** Godot 4.7.2 GDScript (Mobile renderer), Blender 5.3 headless Python, Python 3.10, capture harness `res://devtools/capture_boot.tscn`.

**Spec:** `docs/superpowers/specs/2026-12-07-car-and-road-quality-design.md`

## Global Constraints

- Budgets: Bogaz launch Low <= 230,000 triangles and <= 230 draws; High <= 450,000 triangles.
- Car ids, handling, collision (`col_body`), bounding boxes (within 0.5 mm), material names, save data and licences unchanged.
- Paint gate on M_Paint surfaces of LOD0: disagreement p99 <= 12 degrees and noise p99 <= 9 degrees (`CarPaintMetrics`).
- No reference image from another game committed or traced. Captures only from the harness. Silent runs (`--audio-driver Dummy`).
- One capture at a time; at most three heavy agents; shared-worktree workers run no git writes.
- Every changed asset gets its manifest sha256 refreshed; `py -3.10 tools/asset_factory.py validate` stays at 0 failing.
- Phone cost of every shader change is written as NOT MEASURED.

## Review Focus

1. Stripe and two-tone cars (noctra_sable orange stripes, M_Paint vertex shade): fixed normals must not smear the stripe edge. Test: Task 3 gate also runs on noctra_sable and its zebra front view is checked at the stripe.
2. Panel gaps and creases (door seams, hood brow): smoothing across a gap rounds it off. Test: Task 2 asserts crease edges above 30 degrees keep split normals.
3. Low preset: the road change must not add a mirror pass or taps on Low. Test: Task 6 asserts Low keeps `planar_enabled` as before.
4. Day and sunset tracks: the road blur and the underglow limits must not change the dry day road. Test: Task 6/7 checks in `test_road_look.gd` and `test_fx.gd` for the day preset.
5. LOD switch: LOD1-3 rebuilt from the fixed body must not pop in colour or shape at the switch distance. Test: Task 4 checks LOD bbox and material list per level.

---

### Task 1: Paint surface gate (measurement)

**Files:**
- Create: `game/tests/test_car_paint_surface.gd`
- Create: `game/tests/car_paint_metrics.gd` (helper, `class_name CarPaintMetrics`)

**Interfaces:**
- Produces: `CarPaintMetrics.normal_deviation_p99(mesh: ArrayMesh, material_name: String) -> float` (degrees; per corner, angle between the corner normal and the area-weighted mean of the corner normals at the same welded position within the same smooth panel); `CarPaintMetrics.CARS_FIXED: PackedStringArray` (cars that must pass; starts with the six heroes).

- [ ] **Step 1: Write the failing test**

```gdscript
func test_hero_paint_normals_agree() -> void:
	for id: String in CarPaintMetrics.CARS_FIXED:  # kestrel_revenant, bosfor_yildirim, kestrel_apex, arden_bruiser, noctra_meridian, noctra_sable
		var p99: float = CarPaintMetrics.lod0_paint_p99(id)
		metric("paint_p99_deg_" + id, snappedf(p99, 0.1))
		check(p99 <= 12.0, "%s paint normals disagree p99 %.1f deg (gate 12)" % [id, p99])

func test_all_cars_reported() -> void:  # measurement only for the 24 not yet fixed
	for id: String in CarCatalog.all_ids():
		metric("paint_p99_deg_" + id, snappedf(CarPaintMetrics.lod0_paint_p99(id), 0.1))
```

- [ ] **Step 2: Run, expect FAIL for the heroes**: `godot --headless --audio-driver Dummy --fixed-fps 60 --path game -s res://tests/run_tests.gd -- --only=test_car_paint_surface`. Record every car's p99 in `evidence/car_surface/baseline.json`.
- [ ] **Step 3: Zebra baseline**: run `tools/zebra_check.py` keep/front and keep/side for all 30 LOD0 GLBs into `evidence/car_surface/zebra_before/<id>_{front,side}.png`; one contact sheet per 6 cars. Classify each car in `evidence/car_surface/diagnosis.md`: normals, topology (slivers), or real undulation.
- [ ] **Step 4: Commit** (the test stays failing for heroes; mark it in PROGRESS as the open gate).

### Task 2: Paint normals from a smoothed body (pipeline)

Diagnosis (`evidence/car_surface/diagnosis.md`): the bodies are faceted (face dihedral p99 17-26 deg); neither the
shipped `smooth_paint()` nor plain smoothing reaches the 9 deg gate, and LOD0 triangles cannot grow (cap 90,000).

**Files:**
- Create: `assets_src/pipeline/paint_normals.py` (`transfer_smooth_normals(obj, levels: int = 2, crease_deg: float = 30.0) -> dict` returns `{"corners": int, "noise_p99_before": float, "noise_p99_after": float}`)
- Modify: `assets_src/pipeline/prepare_vehicle.py` (call it on the LOD0 body when the car config has `paint_normals: "smoothed"`; other cars unchanged)
- Test: `assets_src/pipeline/test_paint_normals.py` (runs under `blender -b --python`)

- [ ] **Step 1: Failing test**: a coarse 8-segment cylinder panel (faceted, dihedral 45 deg) with one 90 deg crease and a material border: after `transfer_smooth_normals` the noise p99 (same formula as `tools/car_paint_noise.py`) on the curved faces falls below 3 deg, corners on the two sides of the crease differ by more than 60 deg, and normals at the material border are not blended across it.
- [ ] **Step 2: Run, expect FAIL** (module missing).
- [ ] **Step 3: Implement**: copy the M_Paint faces, weld (0.1 mm), mark creases > 30 deg and material/stripe borders sharp, Catmull-Clark `levels`, then a Data Transfer of custom normals (nearest face, interpolated) onto the original corners.
- [ ] **Step 4: Run, expect PASS.** **Step 5: Commit.**

### Task 3: Fairing for real undulation

**Files:**
- Create: `assets_src/pipeline/fair_paint.py` (`fair_paint(obj, max_mm: float) -> dict` returns `{"moved": int, "max_mm": float, "p99_mm": float}`)
- Modify: `assets_src/pipeline/rebuild_vehicles.py` (call it when the car config has `fair_paint_mm`)
- Test: `assets_src/pipeline/test_fair_paint.py`

- [ ] **Step 1: Failing test**: a 1 m plane with a 1 mm sine ripple; after `fair_paint(obj, 1.5)` the ripple amplitude is below 0.2 mm, border vertices did not move, no vertex moved more than 1.5 mm.
- [ ] **Step 2: Run, expect FAIL** (module missing).
- [ ] **Step 3: Implement**: Laplacian smoothing of M_Paint vertices on a copy, locked at material borders and creases > 30 deg, each move clamped to `max_mm`.
- [ ] **Step 4: Run, expect PASS.** **Step 5: Commit.**

### Task 4: Rebuild the six hero cars

**Files:**
- Modify: the six car configs used by `rebuild_vehicles.py` (`paint_normals`, and `fair_paint_mm` or retopology where `diagnosis.md` says so)
- Modify: `game/assets/vehicles/<id>/*_lod{0,1,2,3}.glb`, `ASSET_MANIFEST.json`
- Modify: `game/tests/car_paint_metrics.gd` (no change to `CARS_FIXED`; the heroes are already in it)

- [ ] **Step 1**: `py -3.10 assets_src/pipeline/rebuild_vehicles.py <id>` then `make_lod3_all.py <id>` for each hero.
- [ ] **Step 2**: Run `test_car_paint_surface` (heroes PASS), plus `test_car_assets`, `test_car_lod`, `test_wave12_heroes`, car suites: 0 failed. LOD bbox and material list per level unchanged.
- [ ] **Step 3**: Zebra after (`evidence/car_surface/zebra_after/`), before/after sheets; a reviewer who did not do the work checks every panel.
- [ ] **Step 4**: Garage capture of each hero (`--capture=garage`), white, red and near-black paint; look at every frame.
- [ ] **Step 5**: Refresh manifest hashes, `validate` 0 failing. **Commit.**

### Task 5: Clear-coat paint shader

**Files:**
- Modify: `game/shaders/car_paint.gdshader`, `game/vehicles/car_materials.gd` (if a new uniform needs a default)
- Test: `game/tests/test_car_materials.gd`

- [ ] **Step 1: Failing test**: the paint material exposes `clearcoat_sharpness` (default 0.9) and `base_roughness` (default 0.35) and the race and garage set the same values.
- [ ] **Step 2**: Implement a sharp clear-coat reflection over a softer base lobe; the reflection pass blur (`car_reflection.gdshader` `blur`) comes down only where the zebra shows the body is clean (heroes first).
- [ ] **Step 3**: Tests pass; garage and chase captures looked at; no draw added. **Commit.**

### Task 6: Wet road reflection

**Files:**
- Modify: `game/shaders/wet_asphalt.gdshader` (planar block, lines 211-245), `game/fx/planar_reflection.gd` (mipmaps on the mirror texture if used)
- Test: `game/tests/test_road_look.gd`

- [ ] **Step 1: Failing tests**: `reflection_streak_threshold` uniform exists (default 0.8 luminance); the planar block samples by roughness level, not the fixed 7+4 taps; Low preset `planar_enabled` and mirror count unchanged; day preset road uniforms unchanged.
- [ ] **Step 2**: Implement: roughness-driven blur of the mirror (mip level or a world-anchored rotated-disk kernel, builder's choice from captures), vertical stretch only where reflected luminance exceeds the threshold, puddle masks from world-space noise with soft edges.
- [ ] **Step 3**: Tests pass; Bogaz and Taksim night captures, High and Low; no stair-step or comb visible; Bogaz Low launch still <= 230,000 / 230. **Commit.**

### Task 7: Underglow footprint

**Files:**
- Modify: `game/fx/underglow.gd`
- Test: `game/tests/test_fx.gd`

- [ ] **Step 1: Failing test**: at night the light range is at most 3.0 m and the pool radius at most 2.4 m; day preset hidden as before.
- [ ] **Step 2**: Implement; compare against the 5beffe7b golden night frame (owner's reference) so the car identity colour stays visible on the sills.
- [ ] **Step 3**: Tests pass; night captures looked at. **Commit.**

### Task 8: Vitrine gate (independent score)

- [ ] **Step 1**: Captures: garage (six heroes), race chase Bogaz and Taksim night, High and Low, from the final head.
- [ ] **Step 2**: Three reviewers and one skeptic score car paint and wet road 0-10 against public screenshots of the two leaders viewed in the browser (not saved). Pass: both >= 8, skeptic agreeing. Record in `QUALITY_GATE_REPORT.md`.
- [ ] **Step 3**: If it fails, the reasons become the next fix tasks before the roll-out.

### Task 9: Roll-out to all cars and tracks

- [ ] **Step 1**: Repeat Task 4 for the remaining 24 cars in batches of six; add each batch to `CarPaintMetrics.CARS_FIXED`.
- [ ] **Step 2**: Apply Task 6 road settings to every wet track (Galata, Maslak, city_01 districts, Barcelona); captures per track.
- [ ] **Step 3**: Full suite 0 failed on CI; validate 0 failing; budgets re-measured.

### Task 10: Records

- [ ] Update PROGRESS.md (what changed, test evidence, SHAs), GRAPHICS_BENCHMARK.md (budgets), BLOCKERS.md (anything stuck), `docs/design/TENKO_R_REFLECTIONS.md` (outcome). Commit.

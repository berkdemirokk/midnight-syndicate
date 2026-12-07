# Catalog car audit (2026-11-30)

Scope: the 30 cars in `game/vehicles/car_catalog.gd` `DEFAULT_CARS`. Scenario: `game/devtools/scenarios/car_audit.gd`.
Shots: `evidence/screens/car_audit/<id>_{front34,side,rear34,top}.jpg` (plus `<id>_empty` as the stage baseline). Contact sheet: `evidence/screens/car_audit/contact_sheet.png`.

## Method

- Real renders from the capture harness on the Vanta studio stage (ShowroomSet). One paint for every car (candy red, the Vanta scenario's `PAINTS[0]`), so maker paint is not judged here.
- LOD forced to 0 (`set_forced(0)`). Camera distance and height scale with each car's own LOD0 bounds.
- Draws and primitives: `RenderingServer` counters via the harness `PerfProbe` (peak over 60 frames). The car's own cost is the car shot minus the `<id>_empty` shot. The frame delta includes the car's shadow-pass draws, so it is an upper bound for the car's main-pass draws.
- LOD triangle counts: `game/assets/vehicles/*/<id>_prepare_stats.json` (`lod0`, `lod1`, `lod2`).
- Visual verdict: each car's four PNGs read by eye. Interior visibility is judged from the same four angles.
- Machine: Windows 11, RTX 5060 Ti 8 GB, Godot 4.7.2 (desktop renderer). Draw counts do not depend on GPU, primitives are engine counts.

## Results

Draw target: at most 20 draws for the car alone at LOD0. Visual verdict: PASS or FAIL on geometry, paint, glass, lights, wheels and artefacts.

| id | Car | Draws (car) | Draws <= 20 | Primitives | LOD0 tris | LOD1 tris | LOD2 tris | Visual | Reason |
|---|---|---|---|---|---|---|---|---|---|
| noctra_sable | Shinryu Tenko R | 34 | FAIL | 165,840 | 89,185 | 23,479 | 6,627 | PASS | Proportions, wing, plate and paint read right; no artefacts. |
| atmaca_modified | Shinryu Kumo D | 34 | FAIL | 159,238 | 86,997 | 26,952 | 6,585 | PASS | Sedan proportions right; lights, wheels and plate in place. |
| noctra_vela | Marigny Voile R | 34 | FAIL | 161,198 | 87,685 | 27,092 | 6,504 | PASS | Hatch with stripes and twin exhaust; interior visible. |
| bosfor_kivilcim | Marigny Lucette e | 34 | FAIL | 151,748 | 83,186 | 27,458 | 6,951 | PASS | Clean; interior visible through glass. |
| bosfor_serce | Marigny Moineau S | 34 | FAIL | 156,094 | 78,137 | 21,782 | 6,177 | PASS | Clean; dark roof reads as a painted roof. |
| bosfor_kartal | Lodos Rüzgar | 34 | FAIL | 62,252 | 47,861 | 10,845 | 2,958 | PASS | Roadster; side-view wheel arches look thin, no holes. |
| bosfor_lale | Lodos Sümbül | 34 | FAIL | 73,016 | 45,858 | 10,157 | 2,548 | PASS | Open car, interior visible; spoked wheels dark but intact. |
| bosfor_galata | Lodos Galata | 34 | FAIL | 65,652 | 49,273 | 11,513 | 3,005 | PASS | Black roof reads as a deliberate two-tone; no artefacts. |
| bosfor_moda | Lodos Liman | 34 | FAIL | 63,988 | 47,045 | 10,830 | 3,158 | PASS | Open car, clean from all four angles. |
| bosfor_pera | Lodos Ufuk | 34 | FAIL | 62,118 | 47,282 | 9,881 | 2,903 | PASS | Open car, dark seats; plain but intact. |
| bosfor_sahil | Lodos Kumsal | 34 | FAIL | 64,932 | 45,957 | 12,318 | 3,781 | PASS | Cream body with orange rear door reads as a split livery; a judgement call, not a hole or floating part. |
| arden_bruiser | Gallatin Sledge | 34 | FAIL | 145,572 | 88,630 | 24,193 | 5,271 | PASS | Coupe proportions right; lights, wheels, plate in place. |
| kestrel_gtr | Vossberg Funkel GT | 34 | FAIL | 157,948 | 85,455 | 24,454 | 6,716 | PASS | Clean; canopy and wing right. |
| kestrel_vanta | Ardore Rombo | 34 | FAIL | 162,658 | 87,595 | 23,132 | 6,453 | PASS | Reference car; clean. |
| arden_havoc | Gallatin Anvil | 34 | FAIL | 175,284 | 88,132 | 27,200 | 6,679 | PASS | Clean; stripes and vents right. |
| kestrel_marten | Vossberg Elster | 34 | FAIL | 172,080 | 89,515 | 24,647 | 5,689 | PASS | Clean; interior visible. |
| arden_ramjet | Gallatin Ironclad | 34 | FAIL | 137,856 | 85,056 | 25,292 | 6,515 | PASS | Clean; wing and vents right. |
| arden_shaker | Gallatin Mallet | 34 | FAIL | 137,992 | 85,126 | 25,540 | 6,605 | PASS | Clean. |
| noctra_meridian | Ashcombe Calder | 34 | FAIL | 166,454 | 89,532 | 23,943 | 6,696 | PASS | Clean; interior visible. |
| noctra_sovereign | Ashcombe Ravenscar | 34 | FAIL | 152,976 | 77,827 | 25,179 | 6,510 | PASS | Clean; wing and plate right. |
| noctra_volta | Vossberg Donner | 34 | FAIL | 163,538 | 88,184 | 25,286 | 6,945 | PASS | Clean; interior visible. |
| noctra_titan | Vossberg Gipfel | 35 | FAIL | 133,622 | 67,087 | 19,231 | 6,887 | PASS | Estate; interior and roof rack right. |
| bosfor_vali | Shinryu Kaede | 34 | FAIL | 136,902 | 70,059 | 21,178 | 6,261 | PASS | Clean saloon. |
| noctra_regent | Ashcombe Ellerby | 35 | FAIL | 81,754 | 58,415 | 19,242 | 4,718 | PASS | Clean saloon; sits right of centre in frame. |
| kestrel_lynx | Shinryu Tsuki | 34 | FAIL | 133,780 | 68,465 | 22,603 | 6,529 | PASS | Clean; shading a little flat. |
| noctra_azure | Ashcombe Kelham | 34 | FAIL | 124,402 | 75,068 | 20,374 | 6,062 | PASS | Concept body clean; underside of rear bumper dark. |
| kestrel_strike | Ardore Favilla | 34 | FAIL | 139,490 | 78,714 | 20,459 | 6,001 | PASS | Clean; dark canopy glass, no artefacts. |
| kestrel_apex | Ardore Tromba | 34 | FAIL | 110,072 | 86,436 | 27,320 | 6,684 | PASS | Clean; carbon panels read. |
| bosfor_yildirim | Ardore Vampa | 34 | FAIL | 165,714 | 89,123 | 23,436 | 6,614 | PASS | Clean. |
| kestrel_revenant | Ardore Vortice | 34 | FAIL | 145,970 | 80,608 | 20,663 | 6,886 | PASS | Re-audited 2026-11-30 after the fix: roof glass closed and smooth in the top view, quarters intact in all four angles. Small facets at the right front bonnet corner remain. |

Summary: visual PASS 30, FAIL 0. Draw target (<= 20): 0 of 30 pass, every car measures 34 to 35 draws.

## Worst five

1. `kestrel_revenant` (fixed, was FAIL): the glass roof (26k triangles) was collapsed to 4k at LOD0 and broke into slivers. Fixed with a per-car LOD0 glass budget of 12000 and the LOD2 node drops the committed config already had, which keeps LOD2 under 7000. Now PASS.
2. `bosfor_sahil` (judgement): cream body with an orange rear door reads as a split livery, not a defect.
3. `bosfor_kartal` (judgement): roadster silhouette is thin in side view; wheel arches read light. No holes.
4. `kestrel_strike` (judgement): dark canopy glass reads almost black from the top; no artefacts.
5. `noctra_azure` (judgement): dark underside at the rear bumper in the rear view.

Items 2 to 5 are judgement calls on a clean render, not failures.

## Draw calls over 20

All 30 cars are over 20 draws (34 to 35 each). Cause: LOD0 is split into separate meshes per node (body, trim, glass, interior, wheels, brakes, lights, exhaust, underbody) and each carries its own material surfaces. Reaching 20 needs a merge of material surfaces per car (for example one body mesh with shared material, wheels and brakes merged), which is a modelling/import task, not a scenario change.

## Not covered

- Maker paint and brand decals were not rendered (candy red for all); see the brand UI evidence for those.
- Interior detail was judged only from the four angles; no close-up interior shots.
- Performance numbers are draw and primitive counts only, not frame time. No iPhone numbers.

## Draw-call batching of wheels, brakes and underbody (2026-11-30)

Goal: bring the 34 to 35 draws per car (frame delta incl. the studio's mirror pass) down toward 20 without changing how a car looks or drives.

### What changed (LOD0 and LOD1 of every CarLod car)

- `game/vehicles/noctra_sable/car_wheel_batch.gd` (`CarWheelBatch`): the eight `wheel_*` and `brake_*` MeshInstance3Ds stay in the scene and keep spinning and steering exactly as before (CarVisual, `get_wheel_nodes()`, `get_brake_nodes()`, suspension and tests are untouched). Only their own drawing is switched off (`visible = false`). Their pose is copied every frame (a late `process_priority`, and only when a pose changed) into:
  - rims, brake discs and calipers of all eight parts: ONE skinned mesh (`wheel_rig`, one bone per part, one surface per material, 2 draws on most cars). Skinning keeps every part's own geometry, so mirrored left/right parts and front/rear differences need no assumption.
  - tyres: one MultiMesh per group of equal tyres (same material, same size within 3 %). An opposite-side tyre uses the group leader turned 180 degrees about Y, so no negative determinant and no flipped winding. Tyres stay out of the skinned mesh because their material projects the tyre picture triplanar in the mesh's own space, which skinning would move into car space.
- `game/vehicles/noctra_sable/car_draw_merge.gd` (`CarDrawMerge`): `underbody` is merged into `trim` (same M_Trim material object), cached per source meshes. M_Paint never merges, so paint isolation is unchanged.
- `car_lod.gd`: runs both at the end of `_ready` (after `CarMaterials.apply`, before the visibility ranges and the brand paint), extends the ranges, the detail/mirror layer switch and the shadow-proxy cast-off to MultiMeshInstance3D, and strips the batch from the mirror copy and the shadow proxy (`CarWheelBatch.unbatch`), which stay plain scenes. `CarLod.batch_draws = false` turns the whole thing off (measurement).
- `car_materials.gd`: `wheel_rig` is a shadow caster; `set_caliper` makes one colour copy per shared material (so the four calipers still merge into one surface and `BrandPaint.apply_caliper` still colours them).
- Shadows: the wheel batch and the trim cast like the parts they replace. `add_shadow_proxy` switches every geometry node of the car off (now including the MultiMeshInstance3Ds) and casts from the LOD2 or LOD1 copy as before, so nothing casts twice.
- Tests adjusted for the new node layout (6 files): the LOD0 bounding-box tests also merge the tyre MultiMesh boxes, the atmaca triangle count skips hidden parts, the mirror-LOD mesh count ignores `wheel_rig`.

Gotchas found on the way: a code-built MeshInstance3D has an empty `skeleton` path, so the skin is silently not applied until `rig.skeleton = NodePath("..")` is set; writing an unchanged transform every frame redraws the light's cached shadow map even for a parked car, hence the "only write changes" rule.

### Numbers (Windows 11, RTX 5060 Ti, Godot 4.7.2 desktop renderer, Vanta studio stage, LOD forced to 0)

Audit metric = worst of the four angles minus the empty-stage frame, as in the table above. Main pass only = the same frame with the car off the mirror layer and shadows off (the cost of the car's own draws in the main view).

| Car | Audit draws before | Audit draws after | Main pass before | Main pass after |
|---|---|---|---|---|
| noctra_sable | 34 | 22 | 17 | 11 |
| kestrel_apex | 34 | 20 | 17 | 10 |
| arden_bruiser | 34 | 22 | 17 | 11 |
| bosfor_kartal | 34 | 20 | 17 | 10 |
| noctra_titan | 35 | 21 | 17 | 10 |

Reading: the audit metric counts the car twice (the studio's planar mirror draws LOD0 again, `build_mirror_lod` is not called there), so main pass x 2 is about the audit number. The 20-draw target is met by apex and kartal, missed by one draw on titan (21) and by two on sable and bruiser (22): those two have different front and rear tyre sizes (two tyre groups) and sable also carries a lens surface. Going lower needs fewer distinct materials per car (a modelling task), not more batching. Primitives are unchanged (kartal +1.4 %, not investigated).

### Visual check

- Static audit renders at LOD0 for the five cars, four angles each, before and after: the front34 of sable and bruiser, rear34 of apex, side of kartal and top of titan are byte-identical JPGs (`evidence/screens/car_draws/before_*` against `after_*`); the other angles were read by eye and match.
- Spin and steer: a scenario that spins and steers all four wheels by hand and lifts them 0 to 9 cm, with and without batching, gives the same picture (`pose_batch_*` against `pose_nobatch_*`, a few bytes apart). A 0.9 m lift of each wheel showed rim, brake and tyre leaving the arch together.
- Real race (City 01, autopilot, 3 rivals, player at 25 to 45 m/s): wheel node angles change every sample, the skinned bone poses match the wheel nodes to 6e-8 and the tyre instances to 4 mm at worst, no script errors. The chase camera barely shows the wheels, so this part is numeric, not visual.

### Not covered

- LOD2 is not batched (4 wheel meshes, no brakes). Rivals at LOD1 are batched like LOD0 but were only exercised in the race run above, not measured.
- No iPhone numbers, no frame times; draw counts only. Skinning cost on a phone GPU is not measured.
- The mirror copy of LOD1 (garage floor, race road reflection) is deliberately left unbatched.

## Draw audit of all 30 catalog cars, batching on (2026-11-30)

Run: `car_audit` per car with the batching on (`CarLod.batch_draws = true`, the default), LOD0 forced, Vanta stage, the same method as the Results table above (audit metric = worst of four angles minus `<id>_empty`). Desktop numbers (Windows 11, RTX 5060 Ti, Godot 4.7.2), draw counts only, no frame times, no iPhone numbers. Raw perf per shot: `evidence/screens/car_audit/<id>_<angle>.json`. Contact sheets of the front34 and top shots: `evidence/screens/car_draws/contact_front34.jpg` and `contact_top.jpg`; 1280 px JPGs per car in `evidence/screens/car_draws/`.

Main-pass only (car off the mirror layer, shadows off) was NOT measured for all 30 cars in this run. The numbers below are the audit metric, which includes the studio's planar mirror pass.

Target: at most 20 draws per car. Result: 19 PASS, 11 FAIL (21 or 22 draws). Empty stage = 25 draws for every car.

| id | Draws (car) | <= 20 | Primitives (car, max angle) |
|---|---|---|---|
| noctra_sable | 22 | FAIL | 165838 |
| atmaca_modified | 20 | PASS | 159238 |
| noctra_vela | 20 | PASS | 161174 |
| bosfor_kivilcim | 20 | PASS | 151724 |
| bosfor_serce | 20 | PASS | 156102 |
| bosfor_kartal | 20 | PASS | 63164 |
| bosfor_lale | 20 | PASS | 82684 |
| bosfor_galata | 20 | PASS | 66508 |
| bosfor_moda | 20 | PASS | 67826 |
| bosfor_pera | 20 | PASS | 84948 |
| bosfor_sahil | 20 | PASS | 70800 |
| arden_bruiser | 22 | FAIL | 145546 |
| kestrel_gtr | 20 | PASS | 157948 |
| kestrel_vanta | 22 | FAIL | 162666 |
| arden_havoc | 22 | FAIL | 175294 |
| kestrel_marten | 22 | FAIL | 172074 |
| arden_ramjet | 20 | PASS | 137890 |
| arden_shaker | 20 | PASS | 138026 |
| noctra_meridian | 22 | FAIL | 166404 |
| noctra_sovereign | 20 | PASS | 152976 |
| noctra_volta | 20 | PASS | 163538 |
| noctra_titan | 21 | FAIL | 133622 |
| bosfor_vali | 20 | PASS | 136902 |
| noctra_regent | 21 | FAIL | 88238 |
| kestrel_lynx | 22 | FAIL | 133808 |
| noctra_azure | 20 | PASS | 124388 |
| kestrel_strike | 20 | PASS | 150414 |
| kestrel_apex | 20 | PASS | 110088 |
| bosfor_yildirim | 22 | FAIL | 165714 |
| kestrel_revenant | 22 | FAIL | 146370 |

Before batching these cars measured 34 to 35 draws (table above). The 22-draw cars have two tyre sizes (front and rear groups) and a lens or extra surface; going lower needs fewer distinct materials per car (a modelling task).

Visual check: the contact sheets show all 30 cars with wheels, glass and lights present at thumbnail size, read by eye. The per-car visual verdicts in the Results table predate the batching; the byte-identity check covers only the five cars listed in the batching section. Kestrel Revenant's top shot shows a grey panel on the roof area that was not checked at full size in this pass.

LOD3 (very far, 1.5 to 3k tris): NOT DONE. It needs a new LOD3 budget and decimation run in `assets_src/pipeline/autoconfig_vehicle.py` and `prepare_vehicle.py` for all 30 cars (Blender 5.3), new GLB files and manifest entries, an extra LOD slot in `car_lod.gd` (LOD0 to LOD2 arrays, mirror copies, shadow proxy and draw batching are keyed to three LODs), tests, and a distance capture. None of that was done, so no LOD3 files, no `car_lod.gd` change and no manifest entries were added. Shipped size change: 0 MB.

## Draw merge round 2 and LOD3 (2026-11-30)

Same audit metric as above (worst of four angles minus the empty stage, LOD0 forced, Vanta stage, RTX 5060 Ti desktop, draw counts only). All 30 cars re-run with `sh assets_src/pipeline/run_car_audits.sh <ids>`. Result: 28 of 30 at 20 draws, 2 at 21.

Change (`car_wheel_batch.gd`): front and rear tyres of different size now share one MultiMesh. The 11 failing cars had two tyre groups, and each extra group costs 2 draws (main pass plus the studio mirror pass). The follower tyre is the group leader scaled per axis (up to 60 % per axis). The tyre materials may differ only by picture scale, which CarMaterials ties to the tyre diameter, so the scaled leader draws the same picture. Equal tyres still use identity or a half turn. M_Paint is untouched.

| Car | Before | After |
|---|---|---|
| noctra_sable, arden_bruiser, kestrel_vanta, arden_havoc, kestrel_marten, noctra_meridian, kestrel_lynx, bosfor_yildirim, kestrel_revenant | 22 | 20 |
| noctra_titan, noctra_regent | 21 | 21 |
| the other 19 cars | 20 | 20 |

Not reached: titan and regent. They have one tyre group and 12 surfaces like the Vela (20); the extra draw shows only in the side, rear and top angles (mirror-pass culling). Cutting it needs a surface to go (plate, lens, interior or chrome into another material) and every candidate changes the look, so none was done. Visual check by eye: Bruiser side (rear tyre 56 % wider than the front) and Sable rear34, before and after, show the same tyres; the other cars were not compared one by one. Renders: `evidence/screens/car_audit/`, `evidence/screens/car_draws/`.

LOD3, done for all 30: `assets_src/pipeline/make_lod3.py` builds `<car>_lod3.glb` from the shipped LOD2 file (about 2.3k triangles including the 90-triangle col_body, 3 materials: M_Paint, M_Glass, M_Trim; lamps fold into M_Glass, wheels into dark M_Trim). `make_lod3_all.py` runs it for the catalog, adds the LOD3 node to each car scene and registers the files. LOD0 to LOD2 files were not touched. `car_lod.gd`: `lod3_start_m` = 140 m, LOD2 ends there with a dither fade, a car without a LOD3 node ends at LOD2. Added 4.30 MB (30 files, 4 505 756 bytes). Distance check, 30 cars in three rows, LOD2 and LOD3 forced and automatic at 130 m and 150 m: `evidence/screens/car_lod3/`; every car shows in all shots, active LOD 2 at 130 m and 3 at 150 m. Head lamp glints are gone at LOD3. Test: `game/tests/test_car_lod3.gd`. Manifest: 30 new `*_lod3` records, validate 0 failing. Full suite: 756 tests, 0 failed.


## Lane A: Gallatin silhouettes, livery, garage, city map (2026-12-01)

Worst 8 by eye from the car_audit renders (worst first): Lodos Ufuk (bosfor_pera), Lodos Sümbül (bosfor_lale), Lodos Liman
(bosfor_moda), Lodos Rüzgar (bosfor_kartal), Lodos Galata (bosfor_galata), Lodos Kumsal (bosfor_sahil), Gallatin Mallet
and Gallatin Ironclad (before this change: the same coupe as Sledge and Anvil). Reasons: the six Lodos cars are vintage
sources with thin fenders, flat seats and few parts; the Gallatins were one body with small hood changes.

- Gallatin: `assets_src/pipeline/deform_vehicle.py` reshapes the shared vinish.dev body (smooth vertex warps, wheels and
  brakes untouched, nose and tail within a few cm) and writes `assets_src/third_party/vinish_cars/gallatin/<id>.glb`
  (derived, git-ignored; `rebuild_vehicles.py` makes it from the config's `deform` block). Sledge = fastback coupe,
  Anvil = widebody with flares, skirts and a GT wing, Ironclad = tall-greenhouse notchback, Mallet = pickup with a bed.
  Ids, wheel positions and colliders are unchanged; LOD0 to LOD3 rebuilt (`tools/car_cycle.sh <id>`).
- Bruiser bonnet corner: the flap was the panel-gap trim torn by the 0.6 LOD0 decimation; trim is now 1.0 (config).
- Livery: Tenko R and Voile R stripes were a separate M_Trim shell lying on the paint, so a repaint left them (gold
  ghost stripes through blue). They are M_Paint now and follow the repaint. The maker's stripes are gone by design.
- Garage: the dark patches on doors and fenders come from the reflection probe read through the body's normals; a softer
  clear coat and base roughness in the garage only (`GARAGE_*_ROUGHNESS`) lessens them but does not remove them.
- City map: `game/ui/menus/city_backdrop.gd`, own vector art (no map data, so no OSM attribution is needed).
- Catalog sheet: `py -3.10 tools/car_catalog.py` (each car in its own paint, `--paint=<hex>` on car_audit): 30 of 30 cars
  at 20 draws or fewer (two at 19).
- Not done: mesh detail for the Lodos cars and the other weak cars (needs modelling, not config), brake discs and tyre
  sidewall geometry, a real PBR pass beyond the flake/clear coat/glass/rubber/chrome/carbon that already existed.

## Lane A fix stage (2026-12-01)

- Garage dark patches: cause was the LOD0 paint normals (smooth_paint in prepare_vehicle.py smoothed by vertex index, so vertices split at seams kept their own normals and the clearcoat mirrored that jitter). Now welded by position plus 3 relaxation passes; Tenko R rebuilt, garage clearcoat back to the race values. Evidence: evidence/screens/garage_normals/. Only noctra_sable and the cars below were rebuilt with the new normals; the other cars keep their committed LOD0 files until their next rebuild.
- Lodos cars (kartal, lale, galata, moda, pera, sahil): detail_vehicle.py adds lamp and tail bezels, radiator frame and slats, hub caps, rim bead, lug nuts and a windscreen frame, all in the existing Chrome material (no new surface). Audit: 20 draws each.
- Gallatin: Ironclad is a notchback (long greenhouse, upright rear window, flat boot, rear door lines); Mallet bed has raised rails, inner walls, ribbed liner, tailgate seams and latch; Anvil flare falloff is smooth. 20 draws each.
- Not done: maker stripes as a livery layer (a separate paint-following material is one more surface and one more draw, so Tenko R and Voile R would leave the 20-draw budget).

## Garage store frame fix (2026-12-01, after c80f4566)

- Tenko R door patch (front door just behind the front arch): not the mesh normals. Toggle captures in the store framing (evidence/screens/garage_normals/garage_normals_p_*.jpg) kept the patch with the probe, key shadow, key, fill, flake normal map, clearcoat, metallic and roughness map each off; only the studio panorama pass off removed it. It was the dark back wall and doorway of the studio photo mirrored on the door. The garage now turns that panorama by 0.75 (`garage.gd` PANO_TURN, `turn` uniform in car_reflection.gdshader, default 0 so race and menu showroom are unchanged); yaw sweep over overview, front and rear 3/4: garage_normals_t*_*.jpg.
- Tenko R livery stripes are back on every paint without a new surface: the stripe faces stay M_Paint and carry a 0.3 vertex shade (`paint_shade` in the vehicle config, read by prepare_vehicle.py); M_Paint multiplies its albedo by the vertex colour (car_materials.gd, M_Paint in VERTEX_COLOURED). Every other car's M_Paint vertex colour is white (checked on all 144 LOD files), so they look the same. Eight paints: garage_normals_paint_*.jpg (clear on red, blue, grey, green, orange, yellow; faint on white; not visible on near-black). Voile R still has plain M_Paint stripes (not rebuilt).

## Livery stripes restored to the 2026-11-29 look (2026-12-03, fx/restore-cars)

- Golden pairs (evidence/golden on fx/golden, 5beffe7b against 815b4b2f, RTX 5060 Ti desktop) showed the Tenko R hood
  stripes as the strongest paint regression: at 5beffe7b they were the source's orange (cream-orange on candy red, orange
  on blue and grey, catching the studio and street light); since 9b089b9c and 5af57c8a they are a 0.3 shade of the body
  colour, a dark maroon band that barely reads on red and not at all on dark paints. Voile R lost its blue rally stripes
  completely in 9b089b9c (plain M_Paint, shade 1).
- Restored: `Paint_Track_Orange` (noctra_sable) and `Paint_Rally_Blue` (noctra_vela) map to M_Trim again, as at 5beffe7b:
  their faces carry the source colour as the vertex colour on the shared M_Trim surface, so no new surface and no new
  draw. `paint_shade` stays supported in prepare_vehicle.py; no config uses it now. The stripes keep their own colour on
  every paint again (the reason 9b089b9c changed them: orange over a blue repaint); on an orange paint they fade into
  the body, as at 5beffe7b.
- Rebuilt with rebuild_vehicles.py (Tenko R LOD0-2, Voile R LOD0-1; Voile R LOD2 drops the stripes as before) and
  make_lod3_all.py (Tenko R LOD3); manifest and licence sha refreshed. Triptychs (5beffe7b | 815b4b2f | this branch):
  evidence/golden/restore_cars/.
- Budget (RTX 5060 Ti desktop, same scenarios before = 815b4b2f golden runs, after = this branch): draw calls identical
  in every shot (car_studio 20-100, garage High 218-238 / Low 177-188, tod_tracks High 261-402 within one draw);
  primitives within 0.3 % (stripes moved between nodes, LOD0 93,846 -> 93,627 tris). Bogaz night High is 467k
  primitives before and after (over the 450k budget before this change; fx/perf lane).
- Kept as is after the comparison: the retopo body and garage light rig (the current flanks and doors are cleaner than
  5beffe7b, whose door showed zigzag reflection seams and grey probe patches), the silver default rim (86bc70e3).

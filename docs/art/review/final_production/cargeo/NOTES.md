# Car geometry lane (final/cargeo): Lumessa body revision, 2026-12-14

Car: `kestrel_vanta` (shown in the game as Aerovane Lumessa). Baseline: commit 5f1d071c9.
Machine for every render and number below: Windows 11, RTX 5060 Ti 8 GB, Godot 4.7.2, capture preset high / desktop.
All screenshots come from the capture harness (`car_studio_any --car=kestrel_vanta --factory-paint`, `garage_aaa --cars=kestrel_vanta`).
Left = baseline, right = final build, same camera and light.

| Sheet | Views |
|---|---|
| `lumessa_studio_before_after.jpg` | studio front 3/4, side, rear 3/4, nose close-up (front) |
| `lumessa_garage_before_after.jpg` | garage front, side, rear 3/4 |
| `lumessa_garage2_before_after.jpg` | garage overview, close-up |
| `lumessa_details_before_after.jpg` | tail, flank and wheel close-ups, hero 3/4 |
| `lumessa_lods_paint_before_after.jpg` | LOD2 forced and seen close (rear, front), paint variants |

## What changed in the shape

- Flank: the single convex bulge from sill to roof is gone. The section now has a shoulder line that is the widest line
  of the body, from the back of the front arch to the rear haunch, a tucked band 4 to 5 cm tall under it, a concave
  waist (up to 7 cm in at mid door) and a sill that comes back out. The line fades out over the wheels, the nose and
  the tail.
- Wheel arches: a flared lip (13 mm proud, flat face, crisp outer edge) instead of a plain rolled hole. Lip edge
  against the tyre face at the top of the arch: front 0.4 cm outside (baseline 0.2 cm inside), rear 0.7 cm outside
  (baseline 0.3 cm inside). The rear body half width went from 0.972 to 0.944 m, because the widest line now sits at
  arch height and the first try left the rear tyres 3.5 cm inside the lip.
- Bonnet: two fender ridges, a centre fall of 8.5 cm between them at the front axle, flatter in section.
- Nose: leading edge 8.5 cm lower (0.455 m) and crisp, corners cut back in plan, the face below the edge leans back
  3.5 cm. The oval mouth (1.00 x 0.26 m) is now a slim wide slot (1.12 x 0.13 m, four slats). The two vertical pill
  lamps are now slim slanted blade housings above the leading edge with a long running strip and a short main beam.
- Tail: a cut-off. Sharp ring crease at the last station, 2.5 cm corner radius instead of 5 cm, the panel leans
  forward 5 cm at the bottom, a small duck lip. The four round lamps stay (the car's identity, and two tests list it
  as a bulb/ring tail car).
- Glasshouse: roof 1.5 cm lower, the windscreen is a straight ruled surface from cowl to header (it was an S-curve),
  header 4 cm further back, flatter roof, roof rail and sill lines slightly creased.
- Shut lines: bonnet and boot lid lines added (they did not exist), door line moved a little (its rear edge now
  ends ahead of the scoop). All are 5 mm dark ribbons 2.5 mm off the paint, sampled every 12 mm so they follow the
  new crisp lines.
- Mirrors: unchanged shape, mounted 1 cm higher so the overall width stays inside the 2 cm limit.

## Route

Same pipeline, same parametric cage, no new pipeline script.

1. `assets_src/vehicles/hero_bodies/lumessa/platform_body.py`: when the parameters contain `z_shoulder` the half
   section has 15 points instead of 9 (sill blade, waist, shoulder with a holding loop on each side, deck edge with a
   holding loop on each side). A line is crisp because its holding loops are close, not because of a crease weight.
   New optional curves: `z_shoulder`, `shoulder_d`, `shoulder_drop`, `undercut`, `waist`, `z_waist`, `sill_h`,
   `deck_d`, `deck_rise`. New optional keys: `cabin_linear`, `creases` (by line name), `ring_creases`, warp `chin`
   and `tail_rake`, `arch.lip` (lip profile, set off along the surface normal). A signed-volume check flips the cage
   if `recalc_face_normals` picked the wrong side (it did once, with a tight nose ring). A parameter file without
   `z_shoulder` still builds the old 9-point body: the shipped baseline parameters give identical vertex positions
   in 26 of 27 nodes; the door ribbon loses 28 zero-length quads (121036 triangles instead of 121092).
2. `lumessa_parts.py`: `front.blade` (capsule opening and lit strips), `front.grille_power / slats / dividers /
   slat_h`, `lip_turn_n` (opening lip roll steps), `top_loops` and `gap_lift` (bonnet and boot ribbons, ray cast from
   above).
3. `lumessa.json`: the new values.
4. `assets_src/pipeline/vehicle_configs/kestrel_vanta.json`: LOD0 body decimation 0.9 -> 1.0 (the decimation was the
   main source of paint-normal noise, and the source body is now 39.5k triangles instead of 55k because the lip rolls
   went from 24 steps to 6 and 8), LOD1 body 0.25 -> 0.34, LOD2 body 0.07 -> 0.095 (same totals as before),
   `paint_passes` 10 -> 2 (ten smoothing passes washed the new lines out), the `shoulder.py` post step removed.
   `shoulder.py` is deleted: it pushed a band of the OLD body outward in the shipped files and would dent the new one.
5. Rebuild: `py -3.10 assets_src/pipeline/rebuild_vehicles.py kestrel_vanta`, LOD3 record through
   `tools/asset_factory.py register`, then `validate` (1779 records, 0 failing).

## Counts and bounds (shipped GLBs, collision hull node excluded)

| | Baseline | Final | Limit (+5 %) |
|---|---|---|---|
| LOD0 triangles / vertices | 90221 / 57510 | 81735 / 54692 | 94732 |
| LOD1 | 22645 / 17471 | 22916 / 18997 | 23777 |
| LOD2 | 6137 / 4368 | 6151 / 4368 | 6443 |
| LOD3 | 2194 / 1936 | 2197 / 1916 | 2303 |
| Surfaces LOD0 / 1 / 2 / 3 | 22 / 14 / 13 / 13 | 22 / 14 / 13 / 13 | unchanged |
| Materials LOD0 / 1 / 2 / 3 | 12 / 9 / 7 / 4 | 12 / 9 / 7 / 4 | unchanged |

Bounds of LOD0 in metres (x, up, forward):

| | Baseline | Final | Change |
|---|---|---|---|
| Half width | 1.0114 | 1.0090 | -0.2 cm |
| Height | 1.2267 | 1.2114 | -1.5 cm |
| Front | 2.2223 | 2.2332 | +1.1 cm |
| Rear | -2.0991 | -2.0942 | -0.5 cm |

LOD1, LOD2 and LOD3 stay inside the LOD0 box. The hidden `col_body` hull follows the body (largest change 1.7 cm).
Wheel positions, radii, arch radius (R + 3 cm), car id, name, spec, price and scene file are unchanged.

Paint normals (the test gate is noise p99 <= 9.0 degrees, disagreement p99 <= 12.0): noise 7.25 -> 4.8, disagreement
0.0 -> 0.0. The baseline value is from a numpy copy of the metric, the final one from `test_car_paint_surface`.

## Tests on the final build

Headless, `--only=` with test_car_asset, test_car_lod3, test_car_lod_single, test_car_materials, test_car_validation,
test_wave12_heroes, test_garage, test_garage_aaa, test_garage_boards, test_garage_camera_framing, test_garage_fit,
test_garage_framing, test_garage_look, test_garage_photo, test_garage_screens, test_garage_view_clear,
test_ui_garage_brand, test_ui_garage_preview, plus test_car_paint_surface, test_car_licensed and
test_car_living_parts: 121 tests, 0 failed. No test was edited. `py -3.10 tools/asset_factory.py validate`: 0 failing.

## What still looks wrong

- On white paint in the flat garage light the shoulder line is a soft shade, not a hard line. It reads much better
  on the dark paints (see the paint variants row). Paint and garage light are outside this lane.
- The mirrors are still small egg pods on short arms.
- The gloss-black roof still reads as a canopy. The glasshouse is only 1.5 cm lower (the bounds limit is 2 cm).
- Side view: the front overhang is long (0.9 m, fixed by the footprint) and the nose is a pointed wedge.
- Each blade lamp sits in a shallow dip of the surface (the opening lip), visible in the nose close-up.
- The top of the door line follows the window sill and wavers a little where it crosses the shoulder band.
- LOD2 forced and seen close shows facets and dark slivers at the scoop and the door top: the crisper body decimates
  less gracefully than the blob did. LOD2 starts at 70 m, where the far shots show no difference. The ragged plate
  frame and valance at LOD1 were there before.
- The rebuild is not byte-identical from run to run (a few triangles differ after decimation). The shipped files are
  those of the last run, which is the build that was tested and captured.

## Kagero (noctra_sable)

Not started: see the lane report.

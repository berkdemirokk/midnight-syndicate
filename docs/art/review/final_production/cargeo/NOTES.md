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

## Kagero (noctra_sable): revision built and tested, held out of the shipped files

State of the branch: the shipped Kagero is today's car, unchanged. The revised build is commit b563eded0 and is
reverted by 1d060d7f1. `git revert 1d060d7f1` brings back exactly the files that were tested and captured.

Sheets (left = today's car, right = held build, same camera and light):

| Sheet | Views |
|---|---|
| `kagero_held_garage_before_after.jpg` | garage side, rear 3/4, front |
| `kagero_held_garage2_before_after.jpg` | garage overview, close-up |
| `kagero_held_studio_before_after.jpg` | studio side, front 3/4, rear 3/4, cabin close-up |
| `kagero_held_details_before_after.jpg` | flank and tail close-ups, hero 3/4, LOD2 forced and seen close |

### What changed in the shape (held build)

- Glasshouse: roof peak 3.9 cm lower (body top 1.224 -> 1.185 m; the overall height stays 1.35 m, which is the wing).
  The notch behind the cabin is gone: the roof runs down to the tail lip as a fastback. The rear window moved from the
  flat deck onto that slope. The side glass is 8 cm longer.
- Sill: the body bottom between the wheels is 3.5 to 4 cm higher and straight (it was boat-shaped), the sill is 6 cm
  wider at the bottom so its face turns up and catches light, and the black insert under it is a 3.5 cm blade (it was
  a 6 cm slab whose ends rose to 15 cm).
- Belt line 1.5 to 2 cm lower through the door, kept over the rear wheel. The door shut line follows the new sill.
- Glass: the dark liner behind the side windows covers whole panes. Its front edge was stair-stepped (cabin close-up).
- Not touched: nose, bonnet, tail panel, lamps, wing, wheels, arches, track, wheelbase.

Route: new curve values in `kagero.json` (cabin, z_top, glazing, zb, w_low, z_belt), three new optional keys read by
`body_engine.py` and `kg2.py` (`sill_k`, `skirt`, `door`; the defaults are the old values) and the liner selection in
`kg2.build_dlo`. Pipeline config and pipeline scripts unchanged.

| | Today | Held build | Limit (+5 %) |
|---|---|---|---|
| LOD0 triangles / vertices | 122219 / 69277 | 122321 / 69295 | 128330 |
| LOD1 | 22306 / 17870 | 22334 / 17949 | 23421 |
| LOD2 | 7606 / 6551 | 7606 / 6533 | 7986 |
| LOD3 | 2195 / 2202 | 2196 / 2197 | 2305 |
| Surfaces LOD0 / 1 / 2 / 3 | 23 / 14 / 8 / 8 | 23 / 14 / 8 / 8 | unchanged |
| Materials LOD0 / 1 / 2 / 3 | 14 / 9 / 6 / 4 | 14 / 9 / 6 / 4 | unchanged |
| Bounds LOD0 (m) | x +-1.0036, up 1.35, -2.09 .. 2.2921 | the same | 2 cm |

Paint normals: noise p99 1.3 degrees on both (gate 9.0), disagreement 0.0.

### Tests on the held build, and why it is held

217 of 218 passed: the 17 car files (104 tests) and the garage, garage UI, race, traffic and effects files (113 of
114). The one failure:

`test_garage_view_clear::test_no_room_geometry_between_camera_and_car`: "noctra_sable upgrades rear34: 1 rays blocked
(TrolleyJack)".

Measured with a scratch script that repeats the test's ray cast for that pose:

| | Today's car | Held build |
|---|---|---|
| Camera (garage space, m) | (3.2326, 0.5703, 6.6921) | (3.2202, 0.5708, 6.6663) |
| Support points of the car | 95 | 90 |
| Blocked point (car space) | (-0.964, 0.0067, 1.3195), index 92 | the same point, index 87 |
| Hit on the TrolleyJack | (3.020, 0.5175, 5.942) | (3.015, 0.5195, 5.941) |

The TrolleyJack box is x 2.484 .. 3.224, height 0 .. 0.521, z 5.777 .. 6.908: this camera is 5 cm higher than the top of
the jack and stands at its edge, and the line of sight to the contact point of the near front tyre clips the top of
the jack (it enters 2 to 4 mm under the top edge and leaves about 1.3 cm under it). That is true for today's car as
well. The test casts every third support point: with 95 points index 92 is skipped, with 90
points index 87 is cast. So the new body does not create the problem, it makes the test see it.

The garage and its props are another lane's files, and changing the car until the sample misses that point would only
hide the defect. So the build is held. To release it: move the TrolleyJack clear of that camera, `git revert 1d060d7f1`,
run the import and `test_garage_view_clear`.

### What still looks wrong on the held build

- In the flat garage light the upper flank is still one evenly lit band and the scallop below it one dark band: the
  flank is better proportioned (3.5 cm less paint below, 2 cm less above), not re-surfaced.
- Side glass and liner are near black, so in pure side view the glasshouse is still a dark shape: longer, lower and
  tapered, but dark. Glass tint is a material, outside this lane.
- The seats and headrests are boxes; through the rear window they read as square teeth against the windscreen.
- LOD2: the pipeline moved 2 stray trim vertices on the held build (none on today's file). In the forced LOD2
  close-up the two builds look alike; LOD1 and LOD2 were not inspected part by part.
- No change to the long nose overhang or to the tail panel.

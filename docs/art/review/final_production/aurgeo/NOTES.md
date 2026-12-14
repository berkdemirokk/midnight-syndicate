# Aurelion (bosfor_yildirim): front end revision, 2026-12-14

Branch `final/aurgeo`. Limited revision of the front only: same car, same footprint, same nodes, slots and wheels.

## Route

One new post step, `assets_src/vehicles/hero_reshape/aurelion_front.py`, added as the last entry of `post` in
`assets_src/pipeline/vehicle_configs/bosfor_yildirim.json` (after `aurelion_aaa.py`). It edits the shipped GLBs in
place the way the other post steps do, marks the body node with the glTF extra `front: 1` and skips a file that
already has it. Checked: a second run prints "skip" for all four LODs and leaves the files byte-identical.

Two outlines are measured on LOD0 and kept as constants in the script (`SPLITTER_EDGE`, `LENS_OUTLINE`; the LOD0 run
prints them), so every LOD gets the same splitter plan and the same lamp outline.

Only existing material names and slots are used (M_Paint, M_Glass, M_Trim, M_Carbon, M_LightFront). The script
raises if a slot is missing instead of adding one. No shader, material script, garage or light file was touched.

## What changed

1. **Old front removed.** The earlier step cast its lit blade, lamp units and mouth grid with rays that went through
   the open fascia and landed on the tail: 164 lit faces and 972 gloss-black body faces at LOD0 were scattered along
   the car (they also pulled the night lamp-halo centres away from the lamps). They are gone, and so are the two tiny
   corner lamp clusters, the louvre slats on the fender patches, the splitter slab with its two struts, the loose
   carbon bits at the lower bumper corners and the black "chin shade" (the chin is body colour again at LOD0/LOD1).
2. **Headlamps.** The flat dark fender patches are now the lamp units. The patch's own cover faces became the lens
   (smoked glass, same outline and vertices, so it meets the paint without a gap). Under it: a matte housing 22 mm
   deep with walls, three projector elements (a disc under the glass and a small hot core on the glass) and a thin
   daytime blade along the inboard edge. Lit parts are in `lights_front` / M_LightFront (LOD2: the `trim` node's
   existing M_LightFront slot).
3. **Side intakes.** The two side holes were open through the car and showed inner panels as white and orange
   shards. Each has a matte black duct now (walls, back wall, ceiling, no floor that faces the camera) and two
   carbon vanes (one at LOD2).
4. **Centre intake.** A trapezoid slot cut into the keel face (LOD0/LOD1), a matte tunnel behind it, two carbon
   vanes. The paint normals around the cut are re-read from the uncut surface. The body-colour keel pillars frame
   the three openings.
5. **Splitter.** A 10 mm carbon plate with a chamfered leading edge whose plan follows the nose, end plates on the
   side edges that run along the bumper corner to 5 cm ahead of the front tyre (computed: clear of the tyre at any steering
   angle), and a carbon valance from the lower lip down to the plate. No struts. The front bound stays at 2.39 m.

LOD1 gets the same parts with fewer segments. LOD2 has a hole in the paint where the lamp is, so its lens is a fan
of the LOD0 outline; its keel stays closed and dark with one vane on it (the 2.9k-triangle shell is too coarse to
frame a slot). LOD3 (three materials, no lit slot) gets the new splitter, the lens and the housing only.

## Counts and bounds (measured on the GLB files)

| LOD | triangles before | after | change | primitives (draw calls) | materials | bounds |
|---|---|---|---|---|---|---|
| 0 | 101,959 | 102,137 | +178 (+0.17 %) | 24 -> 24 | 13 -> 13 | unchanged |
| 1 | 25,598 | 25,152 | -446 | 17 -> 17 | 10 -> 10 | unchanged |
| 2 | 8,688 | 8,268 | -420 | 11 -> 11 | 7 -> 7 | unchanged |
| 3 | 2,375 | 2,415 | +40 (+1.7 %) | 9 -> 9 | 3 -> 3 | front 2.3933 -> 2.3900 m (-3.3 mm), rest unchanged |

Bounds, GLB space (y up, nose +z), after: LOD0 [-1.075, 0.0, -2.2845] .. [1.075, 1.1569, 2.39];
LOD1 [-1.075, -0.0013, -2.2847] .. [1.075, 1.158, 2.39]; LOD2 [-1.075, -0.0027, -2.27] .. [1.075, 1.1358, 2.39];
LOD3 [-1.0705, -0.0027, -2.27] .. [1.0705, 1.1358, 2.39].

Node list, material slots per node, vertex attributes per primitive, node positions (wheels, collision mesh) and the
GLB copyright field are identical before and after at every LOD; the only metadata change is the `front` extra.

ASSET_MANIFEST.json: bytes, sha256 and triangle count of the four GLB records refreshed through the factory's
Manifest class. The triangle counts are now the measured counts of the shipped files (the old values were the
prepare-step counts plus one later delta and were about 1 % low at LOD0, 8 % at LOD1, 10 % at LOD2).

## Evidence

Capture harness, desktop RTX 5060 Ti, preset high, 1920x1080: `car_studio_any --car=bosfor_yildirim
--factory-paint` (16 shots) and `garage_aaa --mode=desktop --cars=bosfor_yildirim` (5 shots). One baseline pass,
three passes on the new front and one phone-profile garage pass of the final build; every run ended with errors=0.
The before/after sheets show the baseline on the left and the final in-place build on the right, same camera marks:

- `studio_before_after.jpg`: nose close-up (the scenario has no straight-on front mark), front 3/4, side, rear 3/4
- `garage_before_after.jpg`: garage front, overview, close-up
- `front_close_crop_before_after.jpg`: crops of the garage front and close-up at native resolution
- `lights_lods_before_after.jpg`: lights on (rear), hero 3/4, LOD2 forced close from the front and the rear
- `garage_phone_profile_after.jpg`: the final build in the garage with the phone layout and the phone detail profile
  (`garage_aaa --mode=phone --phone-profile`, 2796x1290, front and close-up). Rendered on the desktop GPU: it shows
  what the phone profile draws, it is not an iPhone result. No baseline was captured for this view.

LOD1 to LOD3 were also looked at up close in a Blender clay preview of the final files (the engine marks for LOD1
and LOD2 are at their switch distances, and only LOD2 has a forced close mark).

## What still looks wrong

- The projector elements are flat discs, not modelled reflector bowls. Under the smoked glass the ring reads grey by
  garage light; the core and the blade read white.
- Small dark wedges at the top of the two keel pillars, where they meet the nose. The base mesh has messy small
  faces there (corner normals 42-61 degrees off, one flipped sliver) that the black chin shade used to hide.
- LOD1 (clay preview): a wavy highlight on the coarse nose roll above the centre slot.
- LOD2 keeps a closed keel and its crumpled shell, and its single vane also crosses body-colour parts of the keel;
  LOD3 keeps the old fascia shape apart from splitter and lens.
- The collection thumbnail `game/assets/ui/car_thumbs/bosfor_yildirim.png` shows an older front. It was already out of
  date before this change (no splitter at all) and belongs to the UI thumbnails record, not to this lane.
- The two small three-slit hood vents and the light hood shut lines come from earlier steps and are unchanged.
- Under the car the splitter's rear 5 cm overlaps the under-tray's front edge (4 mm apart in height). No camera
  above the floor sees it.

## Not checked

- Daylight on a track: only the garage and the dark studio were captured. That the blade and the projectors read as
  lit by day is not proven by a render.
- A clean rebuild from the source model through prepare and all six post steps: the source GLB
  (`assets_src/third_party/vinish_cars/ardore/bosfor_yildirim.glb`) is not in this worktree. What was checked instead:
  the new step run alone with the pipeline's own command on the committed GLBs, a second run (skips all four), and a
  second build from the committed GLBs into a scratch folder (byte-identical to the shipped files).
- A real iPhone (the phone-profile render above comes from the desktop GPU).

## Tests

Headless, this worktree, after the import of the final GLBs. No test file was edited and no pin moved.

- The 18 test files whose name contains car_asset, car_lod, car_validation, wave12_heroes, car_material, garage or
  lod: 99 tests, 98 passed, 1 failed (below).
- Also run because they measure this car: test_car_paint_surface, test_car_licensed, test_car_living_parts,
  test_car_brands, test_car_shop, test_brand_ui: 41 tests, 0 failed. Paint noise p99 of the Aurelion: 8.2 degrees
  (gate 9.0).
- As a wider regression check: test_iphone_perf_pass, test_perf_lane_c, test_perf_modes, test_perf_presets,
  test_rival_spec, test_race_scene: 43 tests, 0 failed.
- `py -3.10 tools/asset_factory.py validate`: 1779 records, 0 failing.

### The one failure: test_garage_view_clear (a garage prop, not the car)

`test_no_room_geometry_between_camera_and_car` reports "bosfor_yildirim upgrades rear34: 1 rays blocked
(TrolleyJack)". The same test passes on the committed GLBs. What was measured:

- On the upgrades screen the fitted rear 3/4 camera for this car is at (3.223, 0.571, 6.673), 5 cm above the
  TrolleyJack prop (its box: x 2.484 .. 3.224, y 0 .. 0.521, z 5.777 .. 6.908). The ray from there to the contact
  patch of a front tyre (wheel_FR, car space -0.945, 0.005, 1.337) goes through the jack.
- A scratch probe (not committed) cast to all 149 hull points instead of the test's sample. Old GLBs and new GLBs
  give the same camera position, the same single blocked point and the same blocker.
- The test casts to every 6th hull point. With the old GLBs the blocked point was hull point 131, outside the
  sample. The new front changed one hull point earlier in the list, the blocked point is now number 132 and is in
  the sample.

So the jack was in that view before this change and the test now sees it. The wheel is untouched. The fix belongs
to the garage: move the TrolleyJack out from under that camera or keep the camera clear of it
(`game/world/garage_set/**` or `game/ui/garage/**`, outside this lane). Until then this test is red on this branch.

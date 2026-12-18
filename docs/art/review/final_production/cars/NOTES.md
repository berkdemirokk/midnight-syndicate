# Flagship car look pass (final/carlook), 2026-12-14

Machine: RTX 5060 Ti desktop, high preset, 1920x1080, real GPU captures via the serial runner.
Sheets: `<car>_garage_before_after.jpg` (overview, front, side, rear 3/4; baseline left, after right) and
`<car>_race_before_after.jpg` (Ortakoy day, car34) for bosfor_yildirim (Aurelion), noctra_sable (Kagero),
kestrel_vanta (Lumessa), kestrel_revenant (Vantaro) and the regression cars arden_bruiser, bosfor_serce.
Studio marks (car_studio_any) were captured before/after for all six too but are not committed (raw PNGs stay in scratchpad); not judged one by one.

## What changed
- game/vehicles/noctra_sable/car_materials.gd (all cars)
  - PAINT_METALLIC 0.55 -> 0.70, PAINT_ROUGHNESS 0.30 -> 0.26, PAINT_CLEAR 0.35 -> 0.50 (test cap 0.5): stronger probe/street reflection and a tighter clear-coat line.
  - pearl_white(): paint with saturation <= 0.12 and value > 0.74 is held at value 0.74 (set at build, set_paint, layer_paint), so white picks up reflections instead of clipping to chalk. Also darkens light silver above 0.74.
  - Rims: RIM_METALLIC 0.75 -> 0.95, RIM_ROUGHNESS 0.28 -> 0.24 (machined look, mirrors the dark room).
  - Tyres: albedo 0.55 -> 0.36 grey, specular 0.25 -> 0.30 (darker rubber, clearly apart from the rim).
  - Glass specular 0.30 -> 0.42. Aurelion satin splitter albedo 0.48 grey -> 0.06, roughness 0.62, specular 0.3.
- game/shaders/car_paint.gdshader (race): new `flop` uniform (0.22): albedo darkened at grazing angles scaled by metallic; no extra texture sample, no extra pass.
- game/world/garage_set/showroom_set.gd: two probe-only flank softboxes (layer PROBE_ONLY_BIT, camera never sees them; 9 x 1.1 m, y 3.5, x +-4.2, energy 2.2); garage contact shadow body strength 0.80 -> 0.95.
No geometry, no new textures, draw calls unchanged. Tests pinning nothing changed (no test_edits).

## Verified
Headless: test_car_materials, test_contact_shadow, test_garage_look, test_garage_aaa, test_garage_photo, test_garage, test_car_validation, test_car_lod3, test_car_lod_single, test_car_licensed, test_car_kestrel, test_gap_fixes: 88 tests, 0 failed.
Captures: garage_aaa 30 shots, 0 errors; ortakoy_benchmark day for 6 cars, 0 errors.

## Honest result: the gain is modest
- Race day: paint now has visible light-to-dark flop, the blown white bonnet patch is smaller and the flank reads deeper red. Regression cars (Bruiser, Serce) look the same or slightly deeper, no breakage seen.
- Garage: rims clearly read as metal now (Vantaro rims no longer flat white), tyres darker. Paint in the garage is still the StandardMaterial path (the garage never calls layer_paint, garage.gd is outside my files), so there is no flop there and the flank strips I added are NOT clearly visible in the side shots. The garage flanks are still mostly flat.
- Lumessa: white is slightly greyer, still a smooth balloon: shut lines, shadow gaps, pale grey/dark flat rims not fixed.
- Kagero: still one flat blue on the flank in the garage; wheel discs still dark and flat.
- Aurelion: splitter darker with the weave visible but still mid grey in the front garage shot; headlamp units, intake void, and pale intake fins unchanged.
- Not done: shut-line contrast, lamp lens depth (emissive core under cover), race contact shadow changes. Needs: garage.gd to call CarMaterials.layer_paint with a studio pano (or set the probe strips), outside this task's files.

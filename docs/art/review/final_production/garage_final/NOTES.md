# Garage: final fine tune (2026-12-14, lead)

Three changes after ChatGPT directive #035 ("Kagero C sütunu", "Jant materyalleri", "Garaj ışığı: Son ince ayar").
All frames are 1920x1080 garage captures from the harness (`garage_aaa --mode=desktop`), RTX 5060 Ti, desktop.

## 1. Kagero: the row of teeth on the C-pillar

Cause, found by reading the code after two wrong guesses: `ui/showroom/car_roof.gd` splits the Kagero's roof into a
carbon surface at run time, triangle by triangle, inside a zone. The zone ran back to z -1.35, down both C-pillars of the
body of 2026-12-14, and its edge crossed the pillars' long triangles as a row of teeth.

Ruled out by a capture each (`kagero_roof_before_after.jpg` shows the before state): the key light's shadow (off, normal
bias 4, distance 11 m: no change), the engine's automatic mesh LODs (`mesh_lod_bias` 64: no change), the GLB (flat raster
of LOD0 with the glass hidden and with the trim hidden: clean edges; normals smooth).

Fix: the zone ends at the rear header (z_min -0.85). The roof panel between the two screens stays carbon, the pillars
are paint. Roof triangles 1164 -> 1021, rearmost roof vertex z -1.356 -> -0.856. No geometry change.
`kagero_roof_zone_before.jpg` / `kagero_roof_zone_after.jpg` draw the zone on the LOD0 mesh (orange = roof surface).
Test: `test_garage_aaa.gd::test_kagero_roof_is_a_separate_dark_satin_surface` now also fails when the roof surface
reaches behind z -0.9.

## 2. Rims

Today's earlier values (metallic 0.95, roughness 0.24) made a silver rim a chrome mirror of black and white patches
(Vantaro) and a gunmetal rim a black disc (Kagero). `rim_variants_side.jpg` shows five variants in the garage side view.
Chosen: silver rims are satin alloy (metallic 0.88, roughness 0.36); a dark rim is paint over the alloy
(`CarMaterials.rim_metallic`: metallic 0.45 at gunmetal, rising to 0.88 at silver). `set_rim_color` sets both.
Test: `test_car_materials.gd::test_dark_rim_is_painted_and_silver_is_metal`.

## 3. Garage light

Sweep of five cars (Aurelion, Kagero, Lumessa, Vantaro, Ironclad), five views each. Chosen: FILL_ENERGY 0.22 -> 0.36,
RIM_ENERGY 0.3 -> 0.6, PROBE_LINE_ENERGY 1.3 -> 2.1. No pixel over 0.97 on the white Lumessa; the navy Aurelion's side
view median luma 0.227 -> 0.240 in the crop of `garage_light_choice.jpg`.
Tried and dropped: a brighter studio floor (PROBE_FLOOR_LEVEL 1.0, middle column). The flank gained in the side view,
and from a low front corner the same floor lay in the lower door as a white panel.

## Not fixed, not checked

- From a low front corner the lower door of a dark car still mirrors the studio floor as a pale grey panel (left and
  right columns of `garage_light_choice.jpg`, rows 1 and 3). It was there before this tune.
- The Ironclad's chrome bumper clips white in the front view and its lamps are flat white discs.
- The Lumessa's wheel reads as a flat disc with thin spokes (geometry).
- The rims were looked at in the garage only, not in a race frame. Phone layouts and an iPhone were not checked.

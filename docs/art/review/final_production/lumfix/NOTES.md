# Lumessa (kestrel_vanta): three short fixes on the approved body

Date 2026-12-14, branch `final/lumfix`, on top of `008a3249b` (the approved body revision
`f5d5093d4` and its independent review). No full rebuild of the shape: the cage, the section and
every curve behind the front axle are the approved ones. Machine for every capture below: desktop
PC, RTX 5060 Ti 8 GB, Godot 4.7.2 Mobile renderer, capture preset high. These are desktop
captures; nothing here was measured or looked at on an iPhone.

## Result

All three fixes are kept. Each one is its own commit, each commit holds the rebuilt source GLB,
the four LODs, the prepare stats and the manifest records.

| order | commit | fix | kept |
|---|---|---|---|
| 1 | `4f797d44f` | 3: dark lamp mark on the nose | yes |
| 2 | `e79b2fd99` | 1: nose too conical in side view | yes |
| 3 | `d2f37801f` | 2: glasshouse one black mass | yes |
| 4 | `6e22a7d49` | 3, second step: even lamp outline | yes |

Sheets (approved left, final right, same camera, engine captures only):

- `lumfix_studio.jpg`: studio front 3/4, side, rear 3/4, nose close.
- `lumfix_garage.jpg`: garage front, side, overview, front 3/4 close.
- `lumfix_details_studio.jpg`: nose in side view, glasshouse in side view, cabin close, lamps.
- `lumfix_details_garage.jpg`: lamps in overview / close / front, nose and glasshouse in side view.

## Fix 3: the small dark lamp mark on the front face

Cause. The slim lamp sat in a housing cut along the car's long axis into a bonnet that slopes
about 29 degrees to that axis. From the front the housing was a 44 mm blade. From above or from
the side it was a pocket about 8 cm deep with a raised lip below and an undercut wall above, and
the lit strip was sunk inside it. That pocket is the dark S-shaped mark in the garage overview.

Change. No opening is cut any more. The lamp is a flush insert laid on the unbroken nose surface:
a dark capsule 1.2 mm off the paint along the surface normal and two lit strips 0.8 mm above it.

| parameter (`lumessa.json`, `front`) | approved | now |
|---|---|---|
| `blade[4]` half height of the lamp | 0.022 | 0.0135 |
| `blade_flush` (new) | none | `[0.0012, 0.002, 0.0095, 0.005, 0.0]` = capsule lift, lit lift, lit half height, capsule end length, capsule skirt |
| `blade_lit` (new) | built-in `(0.02, 0.60), (0.69, 0.98)` | `[[0.0, 0.62], [0.67, 1.0]]` |

Code, `lumessa_parts.py`: `opening_specs` skips the housing cut when `blade_flush` is set; new
`flush_strip()` lays a grid on the surface by ray casts; `build_front` uses it for the capsule
(slot `M_Trim`) and the lit strips (slot `M_LightFront`). Configs without `blade_flush` build as
before. No material, slot or surface is added.

Second step (`6e22a7d49`). The first engine pass showed the capsule border as an uneven dark
line: heavy at both ends, thick below, nearly absent above. The border had been tilted under the
paint to seal it (a 0.8 mm skirt), so its upper and lower edges faced different ways, and the
round ends were 15 mm long against 3 mm above and below. Now the capsule is flat (skirt 0), 27 mm
tall instead of 31, with 5 mm ends: an outline of about 4 mm all round. Pass 4 shows it even.

What the captures show. Garage overview: the dark mark is gone, each lamp is a short light blade.
Garage front and close views: the nose is one surface, there is no dent or lip around the lamp.

Honest limit. The lamp has lost its depth. In the close views the approved lamp was a recessed
unit with a bright rim; the new one is a flat blade with a thin outline. That is the price of an
unbroken nose and it is what the note asked for, but on the pearl white paint the blade is low in
contrast (white on white, carried by the outline).

## Fix 1: nose too conical in side view

Cause. The bottom line of the body rose from 0.15 m at the front wheel to 0.215 m at the tip
while the bonnet fell to meet it, and the plan narrowed to a half width of 0.74 m. Top and bottom
met in a point: the bullet tip.

Only the two nose stations moved (s = 0 and s = 0.03 or 0.05 of the body length), nothing behind
the front axle:

| parameter (`lumessa.json`) | approved | now | effect |
|---|---|---|---|
| `curves.z_bottom` at s 0 / 0.05 | 0.215 / 0.18 | 0.172 / 0.158 | underside runs level to the bumper, the volume ahead of the wheel is filled |
| `curves.half_width` at s 0 / 0.03 | 0.74 / 0.835 | 0.79 / 0.862 | bumper 10 cm wider at the tip |
| `curves.z_belt` at s 0.05 | 0.57 | 0.585 | nose top a little fuller |
| `curves.z_shoulder` at s 0.05 | 0.44 | 0.45 | same |
| `warp.splitter` (new) | none | `{z 0.235, h 0.05, d 0.03, len 0.35}` | the band under the mouth comes 3 cm forward: a horizontal lip below the intake |

Code. `platform_body.py`: `warp_ends` reads the new `splitter` key (a smooth warp like `chin`,
inert without the key). `build_lumessa.py`: the underside faces are deleted only where the floor
plate is (the plate is 0.7 m shorter than the body and ends 0.45 m behind the nose tip). With the
old rule the lowered nose would have lost its bottom; the approved nose already showed an open
ragged edge there from low cameras. (The message of `e79b2fd99` says 0.14 m for the bottom line
and 0.35 m for the plate; the numbers in this file are the right ones.)

Variants looked at in CPU previews before the engine pass: bottom line and lip only (a); plus the
wider plan (b); lip 1 cm higher and deeper (c); plus the fuller top (d). Variant d is the one
built.

What the captures show. Side view (studio and garage): a blunt wedge with a level underside and a
lip under the mouth where the approved body had a tip. Front and nose close: the intake line is
wider and more horizontal. Front length is unchanged (2.2333 m against 2.2332 m).

## Fix 2: glasshouse too plain, one black mass

Cause. Windscreen, side glass, A-pillars and the gloss-black roof formed one connected dark area
from the cowl to the rear screen. The only body-colour break was the belt line.

Only zones moved, no curve, section or warp, so the body surface is the fix-1 surface point for
point (zones are `[s0, s1, v0, v1]`, s along the body, v around the ring):

| zone | approved | now |
|---|---|---|
| side glass, each side | one window `s 0.33-0.72` | door window `0.33-0.625` and quarter window `0.64-0.72`; the strip between them is a body-colour B-pillar |
| black A-pillar strips `s 0.29-0.46` | present | removed: the pillars are body colour |
| black roof panel | from `s 0.46`, full width between the rails | from `s 0.475`, one sub-strip (0.25/28 of the ring) narrower each side: a body-colour header above the windscreen and a body-colour rail between side glass and roof |
| dark rear screen `s 0.74-0.88` | full width between the rails | one sub-strip narrower each side, like the roof panel |
| windscreen | | unchanged |

Faces only move between the Roof, Glass and Body objects on existing cage cells. The glass still
meets the body edge to edge. The roof gloss is the paint material with a shade, so no material or
surface is added. No beltline accent was needed.

A second variant (body-colour roof, only the rear screen dark) was previewed and not built: it
changes the look of the approved car more than the note asks.

What the captures show. Side and cabin close views: a door window, a quarter window, a B-pillar,
an A-pillar and a roof rail where the approved body showed one dark shape.

## Counts and bounds

Triangles without the collision proxy `col_body` (90 triangles), measured from the shipped GLB
files. The budget was the approved count plus 5 %.

| | approved | fix 3 | + fix 1 | + fix 2 | final | limit |
|---|---|---|---|---|---|---|
| LOD0 | 81735 | 78383 | 78193 | 78163 | 78132 | 85821 |
| LOD1 | 22916 | 21900 | 21836 | 21831 | 21820 | 24061 |
| LOD2 | 6151 | 5771 | 5755 | 5752 | 5746 | 6458 |
| LOD3 | 2197 | 2194 | 2192 | 2194 | 2194 | 2306 |

The counts go down because the lamp housings, their walls and the cut edge loops are gone.

Surfaces (mesh object times used material) 22 / 14 / 13 / 9 and materials 11 / 8 / 6 / 3, the
same for the approved files and the final files with the same count.

| bound, metres | approved LOD0 | final LOD0 | final LOD1 | final LOD2 | approved LOD3 | final LOD3 |
|---|---|---|---|---|---|---|
| half width | 1.0090 | 1.0090 | 1.0090 | 1.0090 | 1.0084 | 1.0084 |
| height | 1.2114 | 1.2114 | 1.2112 | 1.2123 | 1.2121 | 1.2097 |
| front | 2.2332 | 2.2333 | 2.2333 | 2.2333 | 2.2309 | 2.2304 |
| rear | -2.0942 | -2.0942 | -2.0942 | -2.0942 | -2.0933 | -2.0942 |

Largest move 2.4 mm (LOD3 height). The limit was 2 cm.

Untouched: car id, name, spec, price, wheel positions, `kestrel_vanta.tscn`, the vehicle config
`assets_src/pipeline/vehicle_configs/kestrel_vanta.json`, materials and shaders, the garage. The
physics collider is the box from the car spec (`arcade_car.gd`), not a mesh, so it is unchanged.
The hidden `col_body` proxy inside the GLB is a convex hull the pipeline derives from the body on
every rebuild; its box moved by at most 9 mm.

Manifest. `rebuild_vehicles.py` writes the LOD0 to LOD2 records with the proxy included
(78222 / 21910 / 5836). The LOD3 record is written by hand and counts without it (2194), as the
approved record did (2197). Commit `4f797d44f` had written 2284 with the proxy; `e79b2fd99` put
the convention back.

## Checks

On each of the four builds, after `--import` (0 error lines each time):

- `asset_factory.py validate`: 1779 records, 0 failing.
- Headless tests, 21 files: test_car_asset, test_car_lod3, test_car_lod_single,
  test_car_materials, test_car_validation, test_garage, test_garage_aaa, test_garage_boards,
  test_garage_camera_framing, test_garage_fit, test_garage_framing, test_garage_look,
  test_garage_photo, test_garage_screens, test_garage_view_clear, test_ui_garage_brand,
  test_ui_garage_preview, test_wave12_heroes, test_car_paint_surface, test_car_licensed,
  test_car_living_parts: 121 tests, 0 failed, four times.
- On the final build also test_car_kestrel (the kestrel_gtr car) and test_rival_spec: 6 tests, 0
  failed.
- The four shipped LOD files were rasterized on the CPU after fix 1, after fix 2 and on the final
  build (there with inverted paint faces painted red): same shape in all four, no holes at LOD0
  and LOD1. LOD0 shows 3 red pixels of 1280 x 720 in the nose view, LOD1 one sliver at an intake
  corner (fewer than the approved LOD1). LOD2 and LOD3: see "What still looks wrong".
- No test was edited. No pin had to move.

The full suite was not run here (it runs in CI on push).

## Engine capture passes (4 of the 6 allowed)

| pass | time | state | shots |
|---|---|---|---|
| 1 | 11:02 | approved body (the "before" of every sheet) | car_studio_any 16, garage_aaa 5 |
| 2 | 11:31 | fix 3 + fix 1 | same |
| 3 | 11:40 | + fix 2 | same |
| 4 | 11:53 | + even lamp outline: the final state (the "after" of every sheet) | same |

Fix 3 has no engine pass of its own. Its pass waited more than ten minutes behind other jobs in
the shared GPU queue. By then the nose build was ready, so the waiting job was held for a minute
while that build was imported (a capture of a half-imported car would have been worthless), and
pass 2 shows the lamps and the nose together. At its commit, fix 3 had been judged from CPU
previews only.

Between engine passes the geometry was looked at with a small CPU rasterizer (numpy z-buffer, no
GPU, no materials). It was used to choose between variants and to check all four LODs for holes
and inverted faces. It is not evidence for the look; the engine captures are.

Raw PNGs are not in git. They are in
`C:/Users/berk/AppData/Local/Temp/claude/s/172638298457/scratchpad/lumfix/`: `base_studio`,
`base_garage` (pass 1), `f3_studio`, `f3_garage` (pass 2), `f2_studio`, `f2_garage` (pass 3),
`pol_studio`, `pol_garage` (pass 4).

## What still looks wrong

1. Lamps: flat, low contrast on white paint (see fix 3). A lens with depth needs a lamp material
   pass, which is outside this lane.
2. LOD2 seen from close up (`lod2_close_front`): the lamps are small dark ragged fragments and
   the nose has a decimation fold; the quarter window has a fold too. The approved LOD2 had the
   same kind of lamp fragments and nose fold. In the CPU check the LOD2 nose view has more
   inverted decimation slivers than before (1470 red pixels of 1280 x 720 against 817), along
   the front wheel arch lip and at the base of the A-pillar; LOD1 has fewer (90 against 200).
   At the distance LOD2 is used the car is a few dozen pixels and none of this shows (`lod2`),
   but it is not fixed. The decimation is done by the shared pipeline script.
3. Garage close view: a row of single bright pixels along the lower edge of the new lip (specular
   on a tight edge). Not there in the approved body, which had an open edge at that place.
4. The glasshouse is still dark on top: the roof panel stays black by design. From high front
   cameras the body-colour header and rails are thin lines around it.
5. Not this car: the garage_aaa `rear34` shot is taken while the camera is still moving, so two
   runs do not frame alike. It is left out of the sheets.
6. Not changed here, already in the approved body: faint streaks at the corners of the intake
   lip, the dashed shut line at the cowl, the black step at the base of the windscreen.

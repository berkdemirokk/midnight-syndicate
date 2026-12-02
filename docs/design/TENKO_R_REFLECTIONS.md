# Tenko R (noctra_sable) body reflections: root cause (2026-12-01, cloud session 21)

Symptom (independent review): smeared, crumpled reflections on the Tenko R hood, bumper and front fender in the garage.

Ruled out with same-camera garage captures (cloud lavapipe, real game code):
- automatic mesh LOD (`generate_lods=true`): forcing `lod_bias = 128` on every car mesh gives an identical frame;
- the studio panorama reflection pass (`CarMaterials.set_reflection`): switched off, the blotches stay.

Root causes, measured on the shipped `game/assets/vehicles/noctra_sable/noctra_sable_lod0.glb` with a Cycles zebra render
(glossy 0.02 paint, horizontal stripes; `evidence/screens/tenko_normals_s21/`):
1. **Paint normals disagree between the faces of one vertex.** `prepare_vehicle.py smooth_paint()` computes every corner
   normal relative to its own face (neighbours within 40 degrees of that face) and relaxes it per corner, so the faces
   round one vertex get different normals (corner-vs-face p50 4.0, p99 31.7 degrees). Zebra: blocky broken stripes
   (`zebra_shipped_normals.jpg`); plain smooth normals on the same mesh give flowing stripes (`zebra_plain_smooth.jpg`).
2. **Source topology.** LOD0 does not decimate the body (config `decimate.0` has no `body` entry): the long sliver
   triangles round the headlight recess and the front wheel arch come from the licensed source model ("Track Day Coupe",
   vinish.dev, CC BY 4.0). With smooth normals they show as triangular light patches.

Tried: one shared normal per smooth panel at each welded vertex (union-find within 40, 70, then 50 degrees, corner-angle
weighting, relaxation on the shared normals). The zebra stripes become continuous on the hood and flanks
(`zebra_panel_normals_fix.jpg`), but in the garage the headlight area gains triangular patches while the bumper gets
smoother (`garage_crop_shipped_vs_panel_fix.jpg`, top shipped, bottom fix): not a clear win, so the shipped car was NOT
changed. The method above is described here in enough detail to redo it (about 60 lines in smooth_paint).

Next step that can actually fix it: retopologise the Tenko R body panels (hood, bumper, front fenders) to even quads in
Blender, or move the car to a source with clean topology, then apply the panel-normal smoothing described above to all
licensed cars and re-check every car with the zebra script and a garage capture.

## Retopology (2026-12-02, lane q85, branch q85/tenko-retopo): shipped

`assets_src/pipeline/retopo_body.py` (Blender 5.3, CPU) is a new pipeline step: the noctra_sable config runs it as its
`deform` step, so `py -3.10 assets_src/pipeline/rebuild_vehicles.py noctra_sable` regenerates the derived source
`assets_src/third_party/vinish_cars/retopo/track-day-coupe-retopo.glb` (git-ignored, deterministic: two runs give the same
sha256) and then LOD0-2; `make_lod3_all.py noctra_sable` makes LOD3. Source and attribution unchanged ("Track Day Coupe",
vinish.dev, CC BY 4.0, modified).

Method: isotropic remeshing of the two paint materials only (Paint_Track_White, Paint_Track_Orange stripes): split long
edges, collapse short ones (link condition, no normal flip, merged corner within 0.4 mm of the new fan), flip toward even
triangles (near-flat edges, or a sliver's long edge unless it crosses a crease), tangential relaxation, every moved vertex
projected onto the original surface of its own paint; edges whose midpoint leaves the source by more than 1.5 mm are split.
Locked: every border to another material (panel gaps, lamps, stripe edges), creases above 30 degrees (sliver normals
ignored) and the hood brow under the stripes (a 2 cm crease with a W notch, `keep_boxes`; remeshed it showed jaggies in
the garage). The UV seams of the paint are welded first. Every other face, its corner normals, material slots, objects
and node names are written back unchanged.

Measured (shipped LOD0 body vs new): paint triangle aspect (longest edge over height) p90 23 -> 15, p99 458 -> 75;
two-way surface deviation max 2.38 mm (p99 1.3 mm, median 0.06 mm); bbox identical to 0.2 mm; sections at
y = -2.0 ... 1.9 m: top, half-width and bottom within 0.55 mm. LOD0 89309 -> 93846 triangles (body 25007 -> 29539),
surfaces 23 (draws unchanged), LOD1 23491 -> 24620, LOD2 6619 -> 6524, LOD3 2288. Collision (col_body), handling data,
car id, materials and the 0.3 stripe shade unchanged.

Normals: the panel-normal smoothing described above was implemented again (one shared normal per smooth panel at each
welded vertex, area weighted, relaxation on the shared normals) and tested on the clean topology. In the zebra it is
about as good as smooth_paint() elsewhere, but in the garage it put jaggies on the hood brow between the stripes (red,
blue, near-black), and a 25 degree variant and a sliver fallback were worse. So the shipped car keeps smooth_paint();
on the even topology its corner normals no longer break into blocks. The panel-normal code was not kept.

Evidence (all looked at): Cycles zebra, same cameras, top shipped / bottom retopo
(`evidence/screens/tenko_retopo_q85/zebra_wide_shipped_vs_retopo.jpg`, `zebra_front_shipped_vs_retopo.jpg`,
`wire_front_shipped_vs_retopo.jpg`): continuous flowing stripes on hood, bumper and fenders instead of blocks. Garage
(desktop capture, RTX 5060 Ti, `capture_boot.tscn -- --capture=garage_normals` with `GARAGE_PAINTS=1`, red, white,
near-black, blue, front and overview views, same cameras), left before / right after:
`evidence/screens/tenko_retopo_q85/garage_front_*.jpg` and `garage_overview_*.jpg`. Front: the crumpled bumper (V notch),
the hood waves and the blotches round the left headlight are gone, fenders smoother, hood brow as before. Overview: the
paint reads smoother and a little darker (it now mirrors the dark wall evenly instead of scattered glints).

Still open: the residual slivers along locked borders (p99 aspect 75) and the rear flank were not hand-checked beyond the
zebra; the garage draws about 16k fewer primitives with the new file (164.8k vs 180.6k at the same views; not explained,
possibly Godot's automatic LOD or shadow mesh choice); other licensed cars are not retopologised.

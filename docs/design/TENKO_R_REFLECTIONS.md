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

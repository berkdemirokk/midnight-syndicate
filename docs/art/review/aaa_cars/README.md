# Aurelion (bosfor_yildirim) AAA gate 1 and round 2

Image: aurelion_before_after.jpg. Left = before (1ba2463f, the source before any aaa_aurelion work), right = after (aaa/cars). Same camera angle and paint in every pair. Rows 1-4 are the new workshop garage (scenario garage_premium); rows 5-10 are the aaa_aurelion studio scenario (silver paint; LOD1 row in red, forced LOD1).

Design sheet: assets_src/ai_generated/chatgpt/car_design/aurelion_design_sheet.png

Pipeline: assets_src/vehicles/hero_reshape/aurelion_aaa.py is the last post step of vehicle_configs/bosfor_yildirim.json.
`py -3.10 assets_src/pipeline/rebuild_vehicles.py bosfor_yildirim` rebuilds all four GLBs from the source and the sha256 of every file is identical to the shipped file (checked 2026-12-12 17:45, before/after hashes diffed empty).

Gate 1: smooth paint normals, light blade on the nose lip (hood bar removed), recessed intake mouth, corner lamp units, smooth hood vents.
Round 2 (one commit each):
1. Door and sill: flank vertices pulled onto a fitted surface (max 2 cm, feathered), analytic normals. Paint noise p99 8.4 degrees (gate 9).
2. Tail lamps: carbon housing rim, clear lens (M_Lens on the lights_rear node) over the lit block, and a rimmed light bar.
3. Brakes: vented disc with drilled slots and hat, red monobloc caliper with bolts, behind the spokes. 3280 tris per brake; wheel rig 29480 (floor 29000).
4. Panel seams: shallow dark ribbons (7 mm wide, 1.2 mm proud) along door, hood, fender, bumper and deck cut lines (LOD0 and LOD1).
5. Glass: the glass itself is the shared smoked material (opacity capped by the car_look tests), so it stays as it was and was already see-through; the cabin vertex colours are lifted so seats, dash and wheel read as silhouettes. The effect is small.

Triangles, Godot-measured: LOD0 89080 to 89423 (budget 90000, the brakes and the lamps use the room), LOD1 22865 to 24356 (budget 28000), LOD2 6185 to 6887 (budget 7000), LOD3 unchanged shape (the lamp work would push it over 3000), wheel rig 29552 to 29480.

Known gaps: the intake and splitter are still coarse, LOD0 has about 580 tris of headroom, LOD2/LOD3 do not get the tail lamp, brake or seam work, glass opacity/tint was not changed because it is a shared material.

## Round 3 (Gate 1 re-review: nose, paint, wing)

Sheet: `aurelion_round3_before_after.jpg` (workshop garage, `garage_premium`, same four camera presets; before = round-2 GLBs and the old titanium default, after = this round).

- Nose and splitter: the white shards were a fan of large flat M_Trim triangles across the intake, upward-facing satin lips around the mouth and the old radiator slabs, all mirroring the garage's ceiling light bars. The old splitter slivers and undertray are deleted; the splitter is one closed 12 mm carbon plate with outward normals; the mouth is a dense grid in near-black paint that follows the nose (flat normals, no paint-noise cost); the chin paint shade falls to black under the blade.
- Garage paint: `CarBrands.MODEL_PAINT["bosfor_yildirim"]` is now a deep petrol-blue (0.035, 0.13, 0.22) instead of titanium grey. It is only the factory colour of an unpainted car (`BrandPaint.for_car`); saved paints are untouched.
- Rear wing: a cambered 15 percent aerofoil (8 degrees of incidence) with two end plates replaces the flat sheet; pylons are unchanged.
- LOD0 89301 tris (budget 90000), LOD1 24210, LOD2 6911, paint noise p99 8.1, car tests 63 / 0 failed, validate 0 failing, `rebuild_vehicles.py bosfor_yildirim` run twice gives identical GLB hashes.
- Debug scenario `aaa_garage_id` colours every LOD0 surface flat in the garage frame, to name what a shape on screen belongs to.
- Still short: the splitter top reads pale under the room lights (a gloss carbon top mirrors the ceiling); the intake has no depth any more (a recessed cavity mirrored the lights as shards); LOD1 and LOD2 share the flat-paint mouth.

## Kagero (noctra_sable), final ship day

Diagnosis (Blender renders of the shipped LOD0, garage captures): the block look came from geometry, the flank was nearly flat between the sill and the shoulder (cove depth 0.115 m, tuck 0.12 m) and the roof was tall. The white sill strip was geometry plus material: a 6 mm wedge blade of M_Trim standing 13 cm proud of the rocker, whose thin upward-facing edge mirrored the garage light bars. The artificial glass joins came from a 40 mm hard DLO frame sitting on the pillar and a tall cabin. Not LOD or normals: all LODs inherit the same body.

Changes (source, kagero.json and kg2.py, no shader changes): side cove 0.115 to 0.165 m and tuck x1.45 so the flank turns under instead of standing flat, roof 55 mm lower, DLO frame 40 to 26 mm, sill replaced by a 6 cm closed rocker insert 3 cm proud, rising at both ends. Set iteration in the cut helper made ordered.

Tris (Godot-measured via the car tests are unchanged in budget; Blender raw): LOD0 122309, LOD1 22396, LOD2 7715. Tests: 63 run, 0 failed. validate: 0 failing.

Sheet: docs/art/review/aaa_cars/kagero_before_after.jpg (left: before, from the aaa-int garage capture; right: after). The two garage builds differ in plinth and light, so compare the car, not the room.

Known gaps: door detail is still a single seam ribbon plus handle; a pale sliver remains at the rocker line and at the rear edge in the side view; the build script is not byte-reproducible (the committed HEAD version is not either; the glTF index order of one small mesh varies between runs), only geometry-reproducible.

## Lumessa (kestrel_vanta), final ship day

Diagnosis (Blender renders of the shipped LOD0 and the garage): all three problems were geometry. The lamps were four identical domed rounded squares per side (bubble row, toy read). The grille was a fine square wire grid inside an oval, which reads as a sieve. The wheel was five fat swept blades that read as a fan. Normals and LODs were not the cause (LOD1 and LOD2 inherit the same shapes).

Changes (source only, lumessa_parts.py and wheels.py, no shader changes): each corner lamp is now a round projector over a slim vertical blade in the same housing, with a bezel that stays a constant 12 mm; the grille is nine horizontal slats and four dividers over a dark floor; the wheel has ten slim spokes in five twin pairs with a 7 degree sweep instead of five 20 degree fat blades.

Tris (Blender raw, rebuilt by rebuild_vehicles.py kestrel_vanta): LOD0 90311, LOD1 22735, LOD2 6228, unchanged within a few tris. Tests: 63 run, 0 failed. validate: 0 failing.

Sheet: docs/art/review/aaa_cars/lumessa_before_after.jpg (left: before from the aaa-int garage capture, right: after). The garage rooms differ between the two builds, and the rear 3/4 camera of the aaa-cars garage is blocked by a pillar, so rear detail is judged from the Blender renders.

Known gaps: the body is still a smooth blob with no crease or shoulder line (the toy-car feel is mostly this and was not changed), the door has a single seam, the rear lamps are still two rings.

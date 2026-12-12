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

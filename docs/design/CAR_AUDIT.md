# Catalog car audit (2026-11-30)

Scope: the 30 cars in `game/vehicles/car_catalog.gd` `DEFAULT_CARS`. Scenario: `game/devtools/scenarios/car_audit.gd`.
Shots: `evidence/screens/car_audit/<id>_{front34,side,rear34,top}.jpg` (plus `<id>_empty` as the stage baseline). Contact sheet: `evidence/screens/car_audit/contact_sheet.png`.

## Method

- Real renders from the capture harness on the Vanta studio stage (ShowroomSet). One paint for every car (candy red, the Vanta scenario's `PAINTS[0]`), so maker paint is not judged here.
- LOD forced to 0 (`set_forced(0)`). Camera distance and height scale with each car's own LOD0 bounds.
- Draws and primitives: `RenderingServer` counters via the harness `PerfProbe` (peak over 60 frames). The car's own cost is the car shot minus the `<id>_empty` shot. The frame delta includes the car's shadow-pass draws, so it is an upper bound for the car's main-pass draws.
- LOD triangle counts: `game/assets/vehicles/*/<id>_prepare_stats.json` (`lod0`, `lod1`, `lod2`).
- Visual verdict: each car's four PNGs read by eye. Interior visibility is judged from the same four angles.
- Machine: Windows 11, RTX 5060 Ti 8 GB, Godot 4.7.2 (desktop renderer). Draw counts do not depend on GPU, primitives are engine counts.

## Results

Draw target: at most 20 draws for the car alone at LOD0. Visual verdict: PASS or FAIL on geometry, paint, glass, lights, wheels and artefacts.

| id | Car | Draws (car) | Draws <= 20 | Primitives | LOD0 tris | LOD1 tris | LOD2 tris | Visual | Reason |
|---|---|---|---|---|---|---|---|---|---|
| noctra_sable | Shinryu Tenko R | 34 | FAIL | 165,840 | 89,185 | 23,479 | 6,627 | PASS | Proportions, wing, plate and paint read right; no artefacts. |
| atmaca_modified | Shinryu Kumo D | 34 | FAIL | 159,238 | 86,997 | 26,952 | 6,585 | PASS | Sedan proportions right; lights, wheels and plate in place. |
| noctra_vela | Marigny Voile R | 34 | FAIL | 161,198 | 87,685 | 27,092 | 6,504 | PASS | Hatch with stripes and twin exhaust; interior visible. |
| bosfor_kivilcim | Marigny Lucette e | 34 | FAIL | 151,748 | 83,186 | 27,458 | 6,951 | PASS | Clean; interior visible through glass. |
| bosfor_serce | Marigny Moineau S | 34 | FAIL | 156,094 | 78,137 | 21,782 | 6,177 | PASS | Clean; dark roof reads as a painted roof. |
| bosfor_kartal | Lodos Rüzgar | 34 | FAIL | 62,252 | 47,861 | 10,845 | 2,958 | PASS | Roadster; side-view wheel arches look thin, no holes. |
| bosfor_lale | Lodos Sümbül | 34 | FAIL | 73,016 | 45,858 | 10,157 | 2,548 | PASS | Open car, interior visible; spoked wheels dark but intact. |
| bosfor_galata | Lodos Galata | 34 | FAIL | 65,652 | 49,273 | 11,513 | 3,005 | PASS | Black roof reads as a deliberate two-tone; no artefacts. |
| bosfor_moda | Lodos Liman | 34 | FAIL | 63,988 | 47,045 | 10,830 | 3,158 | PASS | Open car, clean from all four angles. |
| bosfor_pera | Lodos Ufuk | 34 | FAIL | 62,118 | 47,282 | 9,881 | 2,903 | PASS | Open car, dark seats; plain but intact. |
| bosfor_sahil | Lodos Kumsal | 34 | FAIL | 64,932 | 45,957 | 12,318 | 3,781 | PASS | Cream body with orange rear door reads as a split livery; a judgement call, not a hole or floating part. |
| arden_bruiser | Gallatin Sledge | 34 | FAIL | 145,572 | 88,630 | 24,193 | 5,271 | PASS | Coupe proportions right; lights, wheels, plate in place. |
| kestrel_gtr | Vossberg Funkel GT | 34 | FAIL | 157,948 | 85,455 | 24,454 | 6,716 | PASS | Clean; canopy and wing right. |
| kestrel_vanta | Ardore Rombo | 34 | FAIL | 162,658 | 87,595 | 23,132 | 6,453 | PASS | Reference car; clean. |
| arden_havoc | Gallatin Anvil | 34 | FAIL | 175,284 | 88,132 | 27,200 | 6,679 | PASS | Clean; stripes and vents right. |
| kestrel_marten | Vossberg Elster | 34 | FAIL | 172,080 | 89,515 | 24,647 | 5,689 | PASS | Clean; interior visible. |
| arden_ramjet | Gallatin Ironclad | 34 | FAIL | 137,856 | 85,056 | 25,292 | 6,515 | PASS | Clean; wing and vents right. |
| arden_shaker | Gallatin Mallet | 34 | FAIL | 137,992 | 85,126 | 25,540 | 6,605 | PASS | Clean. |
| noctra_meridian | Ashcombe Calder | 34 | FAIL | 166,454 | 89,532 | 23,943 | 6,696 | PASS | Clean; interior visible. |
| noctra_sovereign | Ashcombe Ravenscar | 34 | FAIL | 152,976 | 77,827 | 25,179 | 6,510 | PASS | Clean; wing and plate right. |
| noctra_volta | Vossberg Donner | 34 | FAIL | 163,538 | 88,184 | 25,286 | 6,945 | PASS | Clean; interior visible. |
| noctra_titan | Vossberg Gipfel | 35 | FAIL | 133,622 | 67,087 | 19,231 | 6,887 | PASS | Estate; interior and roof rack right. |
| bosfor_vali | Shinryu Kaede | 34 | FAIL | 136,902 | 70,059 | 21,178 | 6,261 | PASS | Clean saloon. |
| noctra_regent | Ashcombe Ellerby | 35 | FAIL | 81,754 | 58,415 | 19,242 | 4,718 | PASS | Clean saloon; sits right of centre in frame. |
| kestrel_lynx | Shinryu Tsuki | 34 | FAIL | 133,780 | 68,465 | 22,603 | 6,529 | PASS | Clean; shading a little flat. |
| noctra_azure | Ashcombe Kelham | 34 | FAIL | 124,402 | 75,068 | 20,374 | 6,062 | PASS | Concept body clean; underside of rear bumper dark. |
| kestrel_strike | Ardore Favilla | 34 | FAIL | 139,490 | 78,714 | 20,459 | 6,001 | PASS | Clean; dark canopy glass, no artefacts. |
| kestrel_apex | Ardore Tromba | 34 | FAIL | 110,072 | 86,436 | 27,320 | 6,684 | PASS | Clean; carbon panels read. |
| bosfor_yildirim | Ardore Vampa | 34 | FAIL | 165,714 | 89,123 | 23,436 | 6,614 | PASS | Clean. |
| kestrel_revenant | Ardore Vortice | 34 | FAIL | 145,970 | 80,608 | 20,663 | 6,886 | PASS | Re-audited 2026-11-30 after the fix: roof glass closed and smooth in the top view, quarters intact in all four angles. Small facets at the right front bonnet corner remain. |

Summary: visual PASS 30, FAIL 0. Draw target (<= 20): 0 of 30 pass, every car measures 34 to 35 draws.

## Worst five

1. `kestrel_revenant` (fixed, was FAIL): the glass roof (26k triangles) was collapsed to 4k at LOD0 and broke into slivers. Fixed with a per-car LOD0 glass budget of 12000 and the LOD2 node drops the committed config already had, which keeps LOD2 under 7000. Now PASS.
2. `bosfor_sahil` (judgement): cream body with an orange rear door reads as a split livery, not a defect.
3. `bosfor_kartal` (judgement): roadster silhouette is thin in side view; wheel arches read light. No holes.
4. `kestrel_strike` (judgement): dark canopy glass reads almost black from the top; no artefacts.
5. `noctra_azure` (judgement): dark underside at the rear bumper in the rear view.

Items 2 to 5 are judgement calls on a clean render, not failures.

## Draw calls over 20

All 30 cars are over 20 draws (34 to 35 each). Cause: LOD0 is split into separate meshes per node (body, trim, glass, interior, wheels, brakes, lights, exhaust, underbody) and each carries its own material surfaces. Reaching 20 needs a merge of material surfaces per car (for example one body mesh with shared material, wheels and brakes merged), which is a modelling/import task, not a scenario change.

## Not covered

- Maker paint and brand decals were not rendered (candy red for all); see the brand UI evidence for those.
- Interior detail was judged only from the four angles; no close-up interior shots.
- Performance numbers are draw and primitive counts only, not frame time. No iPhone numbers.

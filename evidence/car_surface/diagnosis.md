# Car paint surface diagnosis (2026-12-07)

Tool: `tools/car_paint_noise.py` (Blender 5.3). Noise = p99 angle between a corner normal and the mean of the other
corners of its face on the same panel (30 deg). Three readings per car body:
stored normals as shipped, plain smooth normals on the welded mesh (30 deg creases), and the face dihedral p99
(normal-independent: how faceted the geometry itself is).

| car | stored | plain smooth | face dihedral p99 (p50) | reading |
|---|---|---|---|---|
| noctra_sable | 26.4 | 15.0 | 17.8 (1.0) | shipped normals are the main fault (worse than plain); geometry also faceted |
| kestrel_apex | 10.7 | 15.1 | 17.3 (1.0) | shipped normals already help; flowing zebra; geometry faceted at the p99 |
| kestrel_revenant | 17.9 | 22.7 | 26.4 (1.8) | geometry is the fault (coarse, faceted body) |

Conclusion: neither the current `smooth_paint()` nor plain smoothing reaches the 9 deg gate, because the bodies are
faceted (dihedral p99 17-26 deg). Raising LOD0 triangles is not open (hero LOD0 cap 90,000). The fix is to take the
paint normals from a smoothed version of the body: a welded copy subdivided (Catmull-Clark, creases above 30 deg and
material and stripe borders kept sharp), then the normals transferred back to the shipped triangles. Reflections
follow the normals, so the paint reads as a smooth surface at the same triangle count; only the silhouette keeps its
facets. Plan Task 2 is changed to this method.

## Tried 2026-12-07: smoothed-body normal transfer (plan Task 2) - rejected

Method: paint faces copied, welded (0.1 mm), creases above 30 deg and open borders at full crease, Catmull-Clark level 2,
then each paint corner took the interpolated normal of the nearest subdivided triangle (BVH, the side facing like the
corner's own face at a crease). On a synthetic faceted cylinder it is exact inside the panel (11.25 -> 0.12 deg from
the true normal), keeps a 90 deg crease, and leaves other materials alone.

On real cars it made the gate metric worse (Godot `test_car_paint_surface`, LOD0, same triangles):
kestrel_revenant noise 18.2 -> 21.3, arden_bruiser 12.9 -> 17.5, bosfor_yildirim 14.8 -> 17.4; the Revenant zebra
stayed broken. Reading: the bodies are many separate panels with open borders and many edges above 30 deg, so most
paint corners sit on a border or crease where the smoothed copy only gives a one-sided estimate, and the Revenant
(an AI-generated CC0 concept) is large flat facets by design. Nothing shipped; the code was not kept.

What is left: the paint can only reach the bar from better surfaces, not from normals: (1) welding the panels of each
car into one surface before smoothing (needs per-car gap handling), (2) retopology plus subdivision within the LOD0
cap where triangles are spent badly (the Tenko R retopo route), (3) replacing the weakest bodies (Revenant first) with
cleaner CC0/CC BY sources. Cars that already pass or nearly pass: kestrel_apex 7.9, bosfor_lale 3.0, bosfor_pera 3.5,
bosfor_galata 5.7, bosfor_kartal 6.5, noctra_azure 8.0.

## Tried 2026-12-07: geometric fairing on noctra_sable LOD0 (route 2 probe) - marginal

Laplacian move along the vertex normal, panel borders and edges above 30 deg locked, moves clamped, then plain smooth
normals (Blender, scratch script, not kept). Noise p99 (paint, Blender diagnosis): shipped 15.0, fair 1.5 mm 14.6,
fair 3.0 mm 14.4; face dihedral p99 17.6 in every case. Zebra (side view, shipped vs 3.0 mm): the door bands are a
little calmer, the front wing and sill waves stay. Reading: the waves live in the triangle layout of the derived retopo
source, not in a few millimetres of position noise, so fairing within a safe move budget cannot reach the 9 deg bar.
Route 2 for sable means a new retopology from a cleaner source, not polishing this mesh.

## Tried 2026-12-07: curvature-driven density on arden_bruiser LOD0 (route B probe) - rejected

Paint welded (0.1 mm), plain smooth normals with 30 deg creases, then every paint face whose corner-normal spread was
above a threshold was split once on the smooth surface (bmesh subdivide, smooth 1.0) and re-measured (Blender copy of
the gate metric). Noise p99: welded start 16.5 (shipped stored normals 12.9); threshold 12 deg: 16.5 -> 18.2 (54,749
paint tris) -> 21.2 (72,307); threshold 9 deg: 16.5 -> 18.6 (68,391). More triangles on a lumpy surface sample the
lumps more finely: the spread is in the positions, not in the triangle size. Route B for these bodies would need a new
surface (manual retopology over a clean reference), which we do not have; route A (cleaner sources) is the way.
Side note: the LOD0 GLB holds 97,513 triangles over all meshes in Blender (body 31,108, trim 15,465, interior 7,949,
exhaust 7,327, wheels 4 x ~5,630); test_car_bruiser counts only the meshes visible in game and passes its 90,000 cap.

## Gate status 2026-12-07

CARS_FIXED (regression guard, passing as shipped, not rebuilt): bosfor_galata, bosfor_kartal, bosfor_lale,
bosfor_pera, kestrel_apex, noctra_azure. The other 24 do not pass; no hero was fixed today by normals, fairing or
density. Replacement sources: docs/art/CAR_SOURCE_CANDIDATES_2026-12-07.md (owner download pending).

## Source vs shipped LOD0 (2026-12-07, "fix the cars we have" probe)

Question: is the paint surface clean in the source model and broken by the pipeline (decimation or merge)?
Method: `tools/car_paint_noise.py` with the paint-material filter switched to the source material names
(scratch copy, same per-corner metric), run on the source GLB of each failing car that has a local source.

| car | source file | source stored p99 | source plain-smooth p99 | source face dihedral p99 | shipped LOD0 noise p99 (baseline.json) |
|---|---|---|---|---|---|
| kestrel_revenant | cc050-normalised.glb (`plastic_smooth`, 8 pieces) | 24.6-29.3 | 19.5-26.7 | 23.1-29.0 | 18.2 |
| bosfor_yildirim | ardore/bosfor_yildirim.glb (`Paint_Lava`) | 17.1 | 16.0 | 26.1 | 14.8 |
| arden_bruiser | gallatin/arden_bruiser.glb (`Paint_*`) | 17.4 | 16.5 | 25.7 | 12.9 |
| bosfor_serce | incoming2/pocket-rocket-hatch.glb (`Paint_Pocket_Yellow`) | 15.8 | 14.2 | 26.5 | 20.8 |

Findings:
- No config decimates the paint body at LOD0 (the `decimate["0"]` maps hold only wheel, trim, interior, underbody,
  glass, exhaust). The pipeline does not reduce the paint surface.
- Every source is already far above the 9 deg gate, in stored normals, in plain smooth normals and in raw face
  dihedral (about 26 deg p99). The waviness is in the source geometry.
- The Blender and GDScript metrics differ in scope (weld, panel split), so the columns are not one-to-one; the
  conclusion does not depend on that: no source is near 9 deg.
- noctra_sable, kestrel_strike, noctra_volta have no local source; noctra_meridian and kestrel_gtr have no
  `source_file` in their config. They could not be probed.

Verdict: hypothesis rejected. A pipeline change cannot bring these cars under the gate. With normal transfer,
fairing and density already rejected (above), the remaining route for these cars is a replacement source
(V12 Goblin and sid1304 Supercar, owner download pending, see docs/art/CAR_SOURCE_CANDIDATES_2026-12-07.md)
or a hand remodel of the body panels.

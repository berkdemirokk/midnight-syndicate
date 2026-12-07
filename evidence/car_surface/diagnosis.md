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

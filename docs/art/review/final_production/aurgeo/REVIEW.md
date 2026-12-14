# Independent review: Aurelion front end (final/aurgeo)

Verdict: accept_with_fixes. Visually clearly better; one required test is red (needs an outside garage fix).

## Checks
- Diff: only owned files changed (aurelion_front.py, config, 4 GLBs, ASSET_MANIFEST records, docs). No test edited, no pins changed. Credit fields (source_url, license, author) in the manifest unchanged; THIRD_PARTY_LICENSES.md untouched.
- Mesh (own numpy script over the GLBs, old = merge-base): tris LOD0 101959->102137, LOD1 25598->25152, LOD2 8688->8268, LOD3 2375->2415 (all within +5%). Primitives 24/17/11/9 and slot counts unchanged. Bounds unchanged (LOD3 front 2.3933->2.3900). Degenerate triangles unchanged (46/5/5/0). Faces with normal opposite to face winding: 0.14->0.15 %, 0.46->0.50 %, 1.20->1.15 %, 0.84->0.83 % (no regression).
- Silhouette profile (max y / max |x| per 0.2 m z-bin, z 1.0..2.4): identical across old/new except the last bin: splitter tip half-width shrinks 0.652->0.552 (LOD0), 0.58->0.517 (LOD1/2); LOD3 0.446->0.572. LOD3 splitter is wider than LOD0's by ~2 cm: minor pop.
- Import clean (0 errors). Tests (author's list, 99 tests): 98 pass, 1 FAIL test_garage_view_clear (TrolleyJack blocks rear34 ray on upgrades screen). Reproduced. Not caused by geometry quality; sample index shift as the author reports.
- asset_factory validate: 1779 records, 0 failing.
- Fresh car_studio_any --factory-paint capture through gpu_run.sh: 16 shots, errors=0, all 16 PNGs pixel-identical (mean diff 0.0) to the author's "after" set.

## Visual (harsh)
- Garage front, front 3/4, overview: clearly better. Old: black stickers, black hole, shelf splitter on struts. New: smoked lenses with visible projector dots and a white blade, three framed slotted intakes, thin splitter with end plates.
- Still not hypercar-grade: intakes read as horizontal dark slats (grille-like, little depth), projector dots are flat discs, splitter is still a large flat shelf from the front, small dark wedges where keel pillars meet the nose. Overview from the side: lamps are tiny. It no longer looks broken; a little toy-ish remains.
- LOD2 (lod2_close_front): faceted crumpled shell, closed keel; same as before, no new pop beyond the splitter width. Side and rear unchanged.
- Not verified: daylight on a track, iPhone.

## Blockers for merge
1. test_garage_view_clear red: move the TrolleyJack in game/ui/showroom/garage_workshop.gd (_floor_props, jp) away from the bosfor_yildirim upgrades rear34 camera (lead-owned). Do not edit the test.
2. Thumbnail game/assets/ui/car_thumbs/bosfor_yildirim.png is stale (outside scope).

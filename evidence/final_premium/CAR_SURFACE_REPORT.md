# Car surface report, 2026-12-07

Gate (game/tests/car_paint_metrics.gd, shipped LOD0): paint normal noise p99 <= 9 deg, disagreement p99 <= 12 deg.
All 30 cars measured: evidence/car_surface/baseline.json (commit 23f8a85c).

| Result | Cars |
|---|---|
| Pass both (held in CARS_FIXED as a regression guard, not rebuilt) | bosfor_galata 5.7, bosfor_kartal 6.5, bosfor_lale 3.0, bosfor_pera 3.5, kestrel_apex 7.9, noctra_azure 8.0 |
| Fail noise | the other 24 (worst: kestrel_strike 26.0, noctra_volta 21.5, kestrel_gtr 21.3, bosfor_serce 20.8) |
| Fail disagreement too | kestrel_revenant 12.4, kestrel_gtr 12.1 (marginal), kestrel_strike 14.3, noctra_regent 14.3, noctra_volta 12.4 |

Heroes: kestrel_apex passes; kestrel_revenant 18.2, bosfor_yildirim 14.8, arden_bruiser 12.9, noctra_meridian 14.1,
noctra_sable 18.5 fail.

Methods tried today and rejected, with numbers (evidence/car_surface/diagnosis.md):
1. Smoothed-body normal transfer: worse (Revenant 18.2 -> 21.3, Bruiser 12.9 -> 17.5, Yildirim 14.8 -> 17.4).
2. Geometric fairing on Sable: 15.0 -> 14.4 at 3 mm, face dihedral unchanged 17.6.
3. Curvature-driven density on Bruiser: worse (16.5 -> 21.2): the spread is in the positions.

Conclusion: the failing bodies need new source surfaces. Route A (replacement): candidates viewed, V12 Goblin and the
sid1304 Supercar picked (docs/art/CAR_SOURCE_CANDIDATES_2026-12-07.md); download needs the owner's Sketchfab login:
BLOCKED. Route B (manual retopology over a clean reference) has no clean reference for these bodies.

In-engine renders (5 paints x 4 angles, all six heroes): evidence/final_premium/paint5/. They match the metric: Apex
flows, Sable and Revenant break their highlights.

Not checked today per car: LOD3, collision, bounding box, interior visibility (existing per-car tests cover LOD
budgets and col_body; they pass in the last green CI f5ea1f3a).

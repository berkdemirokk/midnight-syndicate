---
name: vehicle-audit
description: Rank all cars by body-surface quality on the CPU (zebra corner-vs-face normal metric and zebra renders) and fix the weakest within the LOD budgets. Use when asked to improve car models, paint reflections, hood/panel smoothness, or to find the weakest vehicles.
---

# Vehicle audit (CPU, no GPU)

## Rank
`blender -b --factory-startup --python <script> -- game/assets/vehicles/*/*_lod0.glb` with a numeric-only copy of
`tools/zebra_check.py` (corner-vs-face deviation p50/p90/p99 on the `body*` meshes). Higher p99 = blockier paint
reflections. 2026-12-02 ranking (worst): kestrel_strike 71.8, (revenant, lynx, azure fixed), police cars, sovereign, titan.

Do not trust p99 alone: the vintage Bosfor cars (sahil, kartal, moda; p99 ~38) have clean, continuous zebra
stripes; their p99 comes from real sharp edges on a coarse but clean source. Always look at the zebra render.

## Known causes and fixes
- LOD0 body decimated (`decimate.0.body` in `assets_src/pipeline/vehicle_configs/<car>.json`): the collapse resets the
  carried paint normals to smooth + 35 degree creases. Fix that worked: drop the LOD0 body ratio (Havoc, Vali, Revenant,
  Lynx, Azure). Check `test_car_licensed.test_budgets` (LOD0 40k-90k); trim interior/glass ratios if just over.
- Dense sub-D source over budget without decimation (Kestrel Strike 117k): `"decimate_mode": {"0": {"body": "unsubdiv:1"}}`
  un-subdivides instead of collapsing: same triangle count, continuous zebra stripes (shipped 2026-12-02).
- Rejected, do not repeat without a new idea: DATA_TRANSFER of undecimated custom normals onto the decimated body
  (nearest, polynor and lnorproj all flipped corners, p99 133-179); a 3 mm fairing on the Tenko R; a 0.8 body ratio
  (normal reset still dominates, p99 57.7).

## Rebuild one LOD0 only
1. Normalised source: if `source_file` is missing, run `assets_src/pipeline/ingest_vehicle.py -- assets_src/pipeline/ingest_configs/<car>.json`.
2. Copy the config with `"lods": [0]` and the change, run
   `blender -b --factory-startup -P assets_src/pipeline/prepare_vehicle.py -- <source> <car> <scratch_out> --config=<cfg>`.
3. Compare `<car>_prepare_stats.json` lod0 with the shipped one: only the body may differ (bounds, slots, collision same).
4. Zebra render before/after (`tools/zebra_check.py ... keep front`) and look at it.
5. Ship the LOD0 GLB, merge the lod0 block into the shipped stats (keep CRLF line endings), update the config, refresh
   manifest bytes/sha256/tris, run car tests (`test_car_*`, `test_garage_fit`). GPU VALIDATION PENDING (garage softbox).

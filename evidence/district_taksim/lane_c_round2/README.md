# Taksim lane C round 2: tram lifeguard tray, enamel paint, near crowd density (2026-12-08)

sheet_round2.jpg. Left column: d058291a, the tram LOD0 round. Right column: this round. Row 3 right is the new
panel close-up spot.

## Changes
- **Lifeguard tray** (build_tram.py, body0). The old version was a tall rake of slats from 16 to 48 cm.
  The new tray is a slim dark frame: its bottom bar sits 10 cm over the rails and its top bar at 30 cm.
  Nine thin raked slats join the two bars, and two brackets hang the tray from the buffer beam.
- **Enamel paint** (taksim_tram.gd). M_Tram_Red is now a satin base (roughness 0.42) under a clear coat
  (0.7, coat roughness 0.12).
- **Panel shading.** A new material, M_Tram_RedShade, adds a darker shade line under each panel's top bar
  and inside its leading stile, so the panels read as sunk.
- **Near crowd** (taksim_crowd.gd). 3D figure density goes up: High 0.55 to 0.8, Low 0.2 to 0.3.
  Figure LOD0 now ends at 12 m (was 18) to pay for it.

LOD0 tris: 13,350. ASSET_MANIFEST.json is updated, and `tools/asset_factory.py validate` reports 0 failing.

## Budgets (RTX 5060 Ti desktop, not iPhone numbers), lighting_valid true on every frame
| Run | Primitives | Draw calls |
|---|---|---|
| High night at=1, run 1 | 399,369 | 389 |
| High night at=1, run 2 | 410,428 | 394 |
| High night at=1, run 3 | 410,428 | 394 |
| High day at=1 | 387,276 | 336 |
| Low phone night at=1 | 210,134 | 208 |

Worst High night: 410,428 / 394 (limit 420k / 500). Worst Low phone: 210,134 / 208 (limit 230k / 250).

Tests: test_taksim_crowd, test_istanbul_taksim, test_district_taksim and test_taksim_square pass 16/16.

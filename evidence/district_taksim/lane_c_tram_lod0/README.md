# Taksim tram LOD0, hand-built (2026-12-08)

sheet_tram_lod0.jpg. Row 1 compares round 1b's box tram (left, b4ea7036, before the near-guard fix) with LOD0 (right).
The other rows show LOD0 only: head-on night and day, Low phone night, the bogie close-up and the tram side.

## What changed (assets_src/world/taksim_tram/build_tram.py, body0 + bogies + interior)
- Lower body: lofted, with tumblehome and parabolic bow ends that narrow to a 1.6 m dash.
- Trim: chamfered (octagon prisms), with waist, beading and skirt rails that follow the plan.
- Glass: one pane per window edge, with no glass volumes. The old glass box and the end panes stacked two
  transparent layers in front of an emissive ceiling, so the windscreen read as solid brown head-on.
- Window frames: bow pillars, dash mullions with rubber gaskets, and framed door leaves with glass over a kick panel.
- Cabs: controller, brake column, posts and header. A driver sits in the -X cab, which faces the start.
- Saloon ceiling: lit, crossed by dark wood ribs as a depth cue.
- Bogies: side frames, axle boxes with lids, leaf-spring stacks, brake shoes, gauge-side flanges, motor.
- taksim_tram.gd: glass alpha 0.14 and metallic_specular 0.45, so it reads as a pane.

Tris: LOD0 13,326 (was 8,150), LOD1 2,714 (unchanged).

## Budgets (RTX 5060 Ti desktop, not iPhone numbers), lighting_valid true on every frame
| Run | Primitives | Draw calls |
|---|---|---|
| High night at=1, run 1 | 394,149 | 380 |
| High night at=1, run 2 | 394,959 | 384 |
| High night at=1, run 3 | 378,634 | 368 |
| High day at=1 | 386,787 | 333 |
| Low phone night at=1 | 190,512 | 204 |

Worst High night: 394,959 prims (limit 420k) and 384 draws (limit 500).

Spots: hero 638:-2.4:1.2:0.3:40:3.0, head-on 637:0:1.5:0:10:2.0, side 640:3.5:1.6:-1.5:12:1.8, bogie 645:3.0:0.8:-1.2:6:0.5.

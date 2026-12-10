# Yildirim High day worst case: cars beside the camera - 2026-12-08, RTX 5060 Ti, desktop numbers

Frame: tod_tracks --tods=day --preset=high --at=1 (start grid 1 s after GO: five AI cars around the camera, s=1485.7).
People LOD0 end 40 -> 25 m on High. lighting_valid true on every frame.

| lod0_end_desktop_m | primitives | draws |
|---|---|---|
| 24 | 391,475 | 334 |
| 27 | 412,973 | 334 |
| 30 | 424,703 | 337 |
| 32 | 424,785 | 337 |

Kept 27 m: the furthest of the measured values under the 420k target (30k headroom to the 450k cap).

# Yildirim High cut - 2026-12-08, RTX 5060 Ti, desktop numbers (tod_tracks, 1920x1061, lighting_valid true)

Cuts: street_props shadows off; day vista uses the 420-house set (night keeps 700); cafe sets on High end at 50 m (was 70);
lod0_end_desktop_m 45 -> 32 (runs 1-2) -> 24 (run 3).

| run | tod | lod0 desktop | primitives | draws |
|---|---|---|---|---|
| 1 | night | 32 m | 317,415 | 351 |
| 1 | day | 32 m | 386,060 | 325 |
| 2 | day | 32 m | 383,878 | 325 |
| 3 | day | 24 m | 366,528 | 324 |

None of these frames had an AI car beside the camera. The 514,345 frame (041c58b5) did; the same framing without the car
measured 438,147, so the car adds about 76k. Estimated worst case with a car beside the camera: 366.5k + 76k = about 443k
(under the 450k cap, over the 420k headroom target). Not measured.

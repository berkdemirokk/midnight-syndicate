# Yildirim p7 (kerb fix + LOD1 relief) - capture 2026-12-08 00:39-00:40, RTX 5060 Ti, desktop numbers

Sidecar render/perf blocks (tod_tracks, 1920x1061, mobile renderer, lighting_valid true on all four):

| frame | preset | phone_profile | primitives | draw_calls |
|---|---|---|---|---|
| night | high | false | 328,830 | 351 |
| day | high | false | 514,345 | 342 |
| night | low | true | 209,436 | 159 |
| day | low | true | 203,830 | 160 |

Day High is over the 450k cap in this frame. The scene change cannot add High triangles (Low-only lamp dim,
material looks). The framing differs: an AI car sits beside the camera (compare prev_sbs_day_high.jpg, 438,147).
The sidecar JSONs were overwritten by a checkout; these numbers were read from them before that.

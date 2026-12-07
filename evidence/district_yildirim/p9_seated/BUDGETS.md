# Yildirim p9: seated cafe guests (High) + Low night worst case - 2026-12-08, RTX 5060 Ti, desktop numbers

lighting_valid true on every frame. --at=1 = start grid 1 s after GO, AI cars around the camera.

| frame | preset | phone_profile | primitives | draws |
|---|---|---|---|---|
| low_night_t1 (grid) | low | true | 222,536 | 191 |
| high_night (10 s, with seated guests, final) | high | false | 412,457 | 375 |
| high_night_t1 (grid) | high | false | 382,154 | 365 |
| high_day_t1 (grid) | high | false | 412,973 | 334 |

The grid frames were captured before the seated-guest orientation fix; the grid (s 1485) has no cafe tables in range.
Seated guests: 4 vinish.dev figures (CC BY 4.0) posed sitting (prepare_seated.py), 900 tris LOD0, High only, 60 % of
cafe chairs, end 50 m, no shadow pass. Low unchanged (no seated guests).

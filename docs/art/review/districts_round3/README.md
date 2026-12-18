# District, UI and garage round 3 (2026-12-11): before (left) against after (right)

Real GPU frames, RTX 5060 Ti, 1920x1080, desktop, render scale 0.67, phone_profile false. These are not iPhone numbers.
District sheets: rows top to bottom are day Low, night Low, High night (`tod_tracks --only=<track>:<tod>`). Before is the
round 2 head (scratchpad combo_d2, Bogaz from combo2), after is commit 725310da plus the merge of 52836600.

| District | Low day | Low night | High night | High night before | Verdict |
|---|---|---|---|---|---|
| Nisantasi | 166 / 168,110 | 189 / 172,350 | 399 / 351,546 | 396 / 355,022 | better: navy sky, wet film, no dry brown kerb sheets |
| Galata | 197 / 144,835 | 199 / 143,565 | 321 / 212,667 | 321 / 212,667 | better: lavender haze gone, grey-blue clouds |
| Yildirim | 201 / 161,943 | 206 / 158,467 | 397 / 259,066 | 402 / 260,246 | better: purple sky gone, mosque reads on navy |
| Dolapdere | 206 / 167,312 | 208 / 164,314 | 405 / 300,988 | 404 / 300,842 | better: lit YOKUSBASI OTO SERVIS board, navy sky, mirror wedge gone |
| Maslak | 133 / 140,358 | 135 / 138,602 | 241 / 258,713 | 242 / 258,325 | better: crown slab gone, clean glass lobby (the neon arcade frontage was dropped for realism) |
| Bogaz (Ortakoy) | 141 / 196,607 | 151 / 196,980 | 267 / 324,849 | 267 / 315,099 | equal in the race view; landmarks sheet: no sponsor board at the mosque, groves on the hill, teal far water |
| Taksim | not changed this round | | | | |

Numbers are 60-frame averages from the sidecar JSON (`perf.draw_calls` / `perf.primitives`). Every Low frame is inside
250 draws / 230,000 prims. High night stays over the Low budget on five districts; which counter is the High budget is
BLOCKERS B23. Frame time is not compared: single desktop runs move by up to 1 ms between identical builds.

`ui.jpg` (after only): main menu, city map, garage and garage upgrades, loading screen (ui_audit TR, phone profile) and
the desktop garage overview (garage_premium). Fixes: full reward line on the map, no QUIT on phones, TR percent `%62`,
garage NITRO in km/h that matches its bar, stat bars that rank the roster by real performance.

Not done this round: a bigger HUD position chip (the race HUD uses 15 of its 16 draws, measured with UIDRAWS);
the loading wordmark tagline is still English (brand lockup, lead decision).

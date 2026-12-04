# GPU verification 20261202_091133 (quick mode)

Commit: `a0362056c9cb1978e35e7a65f03cc17d07817a5d` (game/ has uncommitted changes).
Machine: NVIDIA GeForce RTX 5060 Ti (desktop GPU; NOT an iPhone number). Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`.
Car LOD logic gate: PASS.

Budgets: Low 230000 primitives / 230 draws, High 450000 / 500.

## Chase view 10 s after GO (tod_tracks)

| track | tod | preset | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|
| city | day | low | 189076 | 207 | 4.303 | 7.671 | PASS |
| city | night | low | 172012 | 207 | 4.566 | 7.839 | PASS |
| maslak | day | low | 156045 | 183 | 4.135 | 6.913 | PASS |
| maslak | night | low | 154395 | 183 | 4.473 | 7.281 | PASS |
| bogaz | day | low | 234159 | 197 | 4.267 | 7.269 | FAIL |
| bogaz | night | low | 243095 | 246 | 4.839 | 9.218 | FAIL |
| galata | day | low | 198745 | 211 | 4.26 | 7.314 | PASS |
| galata | night | low | 196911 | 221 | 4.425 | 8.148 | PASS |
| yildirim | day | low | 158480 | 174 | 4.114 | 6.898 | PASS |
| yildirim | night | low | 139093 | 176 | 3.808 | 7.272 | PASS |
| dolapdere | day | low | 154748 | 178 | 4.548 | 8.047 | PASS |
| dolapdere | night | low | 149399 | 193 | 4.311 | 7.885 | PASS |
| taksim | day | low | 155746 | 198 | 3.574 | 6.404 | PASS |
| taksim | night | low | 151792 | 216 | 2.777 | 4.294 | PASS |
| nisantasi | day | low | 140646 | 159 | 3.153 | 6.324 | PASS |
| nisantasi | night | low | 138128 | 162 | 2.815 | 6.327 | PASS |
| city | day | high | 304244 | 363 | 6.044 | 10.034 | PASS |
| city | night | high | 335516 | 402 | 6.658 | 10.146 | PASS |
| maslak | day | high | 231391 | 277 | 5.632 | 8.616 | PASS |
| maslak | night | high | 256108 | 301 | 5.864 | 8.767 | PASS |
| bogaz | day | high | 372531 | 277 | 5.707 | 8.651 | PASS |
| bogaz | night | high | 399622 | 369 | 6.367 | 9.741 | PASS |
| galata | day | high | 299746 | 368 | 5.551 | 8.986 | PASS |
| galata | night | high | 367602 | 427 | 6.862 | 10.335 | PASS |
| yildirim | day | high | 321468 | 289 | 5.749 | 8.47 | PASS |
| yildirim | night | high | 309006 | 338 | 5.847 | 8.768 | PASS |
| dolapdere | day | high | 302006 | 284 | 5.909 | 10.079 | PASS |
| dolapdere | night | high | 275623 | 341 | 6.303 | 9.404 | PASS |
| taksim | day | high | 314941 | 339 | 3.125 | 4.084 | PASS |
| taksim | night | high | 297232 | 400 | 7.087 | 10.192 | PASS |
| nisantasi | day | high | 299173 | 272 | 5.985 | 9.58 | PASS |
| nisantasi | night | high | 309072 | 350 | 6.211 | 9.41 | PASS |

## Race start peak, all passes (car_launch, night, 5 rivals)

| track | preset | run | peak primitives | at s | peak draws | verdict |
|---|---|---|---|---|---|---|
| city | low | 1 | 190348 | 0.55 | 220 | PASS |
| maslak | low | 1 | 180631 | 1.04 | 194 | PASS |
| bogaz | low | 1 | 284358 | 3.00 | 280 | FAIL |
| galata | low | 1 | 201931 | 9.48 | 189 | PASS |
| yildirim | low | 1 | 178816 | 8.21 | 116 | PASS |
| dolapdere | low | 1 | 162282 | 5.55 | 180 | PASS |
| taksim | low | 1 | 180155 | 0.26 | 250 | FAIL |
| nisantasi | low | 1 | 159914 | 3.49 | 180 | PASS |
| city | high | 1 | 368763 | 1.99 | 297 | PASS |
| maslak | high | 1 | 337741 | 1.05 | 232 | PASS |
| bogaz | high | 1 | 489503 | 2.70 | 347 | FAIL |
| galata | high | 1 | 386280 | 5.63 | 248 | PASS |
| yildirim | high | 1 | 439895 | 8.26 | 201 | PASS |
| dolapdere | high | 1 | 325825 | 2.86 | 234 | PASS |
| taksim | high | 1 | 363123 | 2.83 | 309 | PASS |
| nisantasi | high | 1 | 337123 | 0.93 | 278 | PASS |

## Prioritised defects (worst first)

1. bogaz launch run 1 low: 284358 primitives / 280 draws (124 % of budget)
2. bogaz launch run 1 high: 489503 primitives / 347 draws (109 % of budget)
3. taksim launch run 1 low: 180155 primitives / 250 draws (109 % of budget)
4. bogaz night low: 243095 primitives / 246 draws (107 % of budget)
5. bogaz day low: 234159 primitives / 197 draws (102 % of budget)

Visual defects are not detected automatically: look at every contact sheet before scoring (CLAUDE.md, graphics first).

## Contact sheets (real captures of this run)

- `sheet_tracks_low.jpg`
- `sheet_tracks_high.jpg`
- `before_after_bogaz_day.jpg`
- `before_after_bogaz_day_low.jpg`
- `before_after_bogaz_night.jpg`
- `before_after_bogaz_night_low.jpg`
- `before_after_city_day.jpg`
- `before_after_city_day_low.jpg`
- `before_after_city_night.jpg`
- `before_after_city_night_low.jpg`
- `before_after_dolapdere_day.jpg`
- `before_after_dolapdere_day_low.jpg`
- `before_after_dolapdere_night.jpg`
- `before_after_dolapdere_night_low.jpg`
- `before_after_galata_day.jpg`
- `before_after_galata_day_low.jpg`
- `before_after_galata_night.jpg`
- `before_after_galata_night_low.jpg`
- `before_after_maslak_day.jpg`
- `before_after_maslak_day_low.jpg`
- `before_after_maslak_night.jpg`
- `before_after_maslak_night_low.jpg`
- `before_after_nisantasi_day.jpg`
- `before_after_nisantasi_day_low.jpg`
- `before_after_nisantasi_night.jpg`
- `before_after_nisantasi_night_low.jpg`
- `before_after_taksim_day.jpg`
- `before_after_taksim_day_low.jpg`
- `before_after_taksim_night.jpg`
- `before_after_taksim_night_low.jpg`
- `before_after_yildirim_day.jpg`
- `before_after_yildirim_day_low.jpg`
- `before_after_yildirim_night.jpg`
- `before_after_yildirim_night_low.jpg`

Cells over budget or missing: 5. Paste this file into GRAPHICS_BENCHMARK.md with the date and machine.

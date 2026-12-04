# GPU verification 20261202_100243 (quick mode)

Commit: `a0362056c9cb1978e35e7a65f03cc17d07817a5d` (game/ has uncommitted changes).
Machine: NVIDIA GeForce RTX 5060 Ti (desktop GPU; NOT an iPhone number). Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`.
Car LOD logic gate: PASS.

Budgets: Low 230000 primitives / 230 draws, High 450000 / 500.

## Chase view 10 s after GO (tod_tracks)

| track | tod | preset | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|
| city | day | low | 173441 | 205 | 2.891 | 4.791 | PASS |
| city | night | low | 171487 | 206 | 3.39 | 4.661 | PASS |
| maslak | day | low | 155897 | 183 | 2.18 | 3.027 | PASS |
| maslak | night | low | 154377 | 183 | 3.451 | 5.581 | PASS |
| bogaz | day | low | 234260 | 188 | 2.829 | 5.002 | FAIL |
| bogaz | night | low | 234820 | 237 | 3.106 | 4.972 | FAIL |
| galata | day | low | 200431 | 212 | 2.694 | 4.826 | PASS |
| galata | night | low | 194934 | 215 | 2.557 | 5.132 | PASS |
| yildirim | day | low | 140756 | 171 | 2.901 | 5.301 | PASS |
| yildirim | night | low | 138202 | 170 | 2.167 | 3.521 | PASS |
| dolapdere | day | low | 153991 | 176 | 2.255 | 3.226 | PASS |
| dolapdere | night | low | 148642 | 191 | 2.433 | 3.78 | PASS |
| taksim | day | low | 162981 | 201 | 3.963 | 6.396 | PASS |
| taksim | night | low | 159027 | 218 | 2.392 | 3.357 | PASS |
| nisantasi | day | low | 136508 | 155 | 2.372 | 3.803 | PASS |
| nisantasi | night | low | 133644 | 158 | 2.459 | 4.572 | PASS |
| city | day | high | 304244 | 363 | 3.838 | 5.481 | PASS |
| city | night | high | 336174 | 402 | 3.589 | 4.953 | PASS |
| maslak | day | high | 231391 | 277 | 3.246 | 4.185 | PASS |
| maslak | night | high | 256108 | 301 | 3.325 | 4.491 | PASS |
| bogaz | day | high | 353947 | 275 | 3.134 | 4.317 | PASS |
| bogaz | night | high | 381874 | 364 | 3.368 | 4.772 | PASS |
| galata | day | high | 291882 | 365 | 4.122 | 7.496 | PASS |
| galata | night | high | 356563 | 421 | 3.349 | 4.624 | PASS |
| yildirim | day | high | 342059 | 283 | 3.241 | 4.579 | PASS |
| yildirim | night | high | 308878 | 340 | 3.288 | 4.376 | PASS |
| dolapdere | day | high | 292936 | 280 | 3.564 | 4.938 | PASS |
| dolapdere | night | high | 266251 | 338 | 3.641 | 4.854 | PASS |
| taksim | day | high | 314378 | 322 | 3.554 | 5.16 | PASS |
| taksim | night | high | 303310 | 382 | 3.696 | 5.635 | PASS |
| nisantasi | day | high | 298006 | 266 | 3.184 | 4.264 | PASS |
| nisantasi | night | high | 304784 | 344 | 3.312 | 4.619 | PASS |

## Race start peak, all passes (car_launch, night, 5 rivals)

| track | preset | run | peak primitives | at s | peak draws | verdict |
|---|---|---|---|---|---|---|
| city | low | 1 | 190348 | 0.56 | 220 | PASS |
| maslak | low | 1 | 180631 | 1.05 | 194 | PASS |
| bogaz | low | 1 | 276470 | 3.29 | 276 | FAIL |
| galata | low | 1 | 200927 | 5.21 | 153 | PASS |
| yildirim | low | 1 | 167482 | 4.29 | 139 | PASS |
| dolapdere | low | 1 | 159281 | 5.38 | 164 | PASS |
| taksim | low | 1 | 185402 | 3.29 | 221 | PASS |
| nisantasi | low | 1 | 158400 | 3.51 | 176 | PASS |
| city | high | 1 | 368907 | 2.05 | 297 | PASS |
| maslak | high | 1 | 338121 | 0.78 | 238 | PASS |
| bogaz | high | 1 | 489150 | 1.53 | 334 | FAIL |
| galata | high | 1 | 444937 | 5.56 | 246 | PASS |
| yildirim | high | 1 | 450452 | 8.13 | 181 | FAIL |
| dolapdere | high | 1 | 328301 | 2.86 | 236 | PASS |
| taksim | high | 1 | - | - | - | MISSING |
| nisantasi | high | 1 | - | - | - | MISSING |

## Prioritised defects (worst first)

1. taksim launch run 1 high: capture missing (see its log)
2. nisantasi launch run 1 high: capture missing (see its log)
3. bogaz launch run 1 low: 276470 primitives / 276 draws (120 % of budget)
4. bogaz launch run 1 high: 489150 primitives / 334 draws (109 % of budget)
5. bogaz night low: 234820 primitives / 237 draws (103 % of budget)
6. bogaz day low: 234260 primitives / 188 draws (102 % of budget)
7. yildirim launch run 1 high: 450452 primitives / 181 draws (100 % of budget)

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

Cells over budget or missing: 7. Paste this file into GRAPHICS_BENCHMARK.md with the date and machine.

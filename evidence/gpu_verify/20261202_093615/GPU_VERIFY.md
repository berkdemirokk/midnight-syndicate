# GPU verification 20261202_093615 (quick mode)

Commit: `a0362056c9cb1978e35e7a65f03cc17d07817a5d` (game/ has uncommitted changes).
Machine: NVIDIA GeForce RTX 5060 Ti (desktop GPU; NOT an iPhone number). Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`.
Car LOD logic gate: PASS.

Budgets: Low 230000 primitives / 230 draws, High 450000 / 500.

## Chase view 10 s after GO (tod_tracks)

| track | tod | preset | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|
| city | day | low | 188319 | 205 | 3.259 | 4.84 | PASS |
| city | night | low | 188193 | 208 | 3.182 | 4.779 | PASS |
| maslak | day | low | 155839 | 183 | 2.22 | 3.507 | PASS |
| maslak | night | low | 154229 | 183 | 2.21 | 3.26 | PASS |
| bogaz | day | low | 243589 | 193 | 3.262 | 24.714 | FAIL |
| bogaz | night | low | 244149 | 241 | 2.728 | 4.883 | FAIL |
| galata | day | low | 198213 | 209 | 3.711 | 4.928 | PASS |
| galata | night | low | 194934 | 215 | 3.222 | 4.978 | PASS |
| yildirim | day | low | 158462 | 174 | 3.492 | 5.613 | PASS |
| yildirim | night | low | 155941 | 173 | 2.098 | 2.871 | PASS |
| dolapdere | day | low | 153991 | 176 | 2.263 | 3.368 | PASS |
| dolapdere | night | low | 148642 | 191 | 3.18 | 5.394 | PASS |
| taksim | day | low | 162981 | 201 | 2.252 | 3.448 | PASS |
| taksim | night | low | 159027 | 218 | 2.272 | 3.231 | PASS |
| nisantasi | day | low | 136353 | 155 | 2.077 | 3.208 | PASS |
| nisantasi | night | low | 135646 | 158 | 2.866 | 6.321 | PASS |
| city | day | high | 304244 | 363 | 2.744 | 3.568 | PASS |
| city | night | high | 336166 | 402 | 2.928 | 4.012 | PASS |
| maslak | day | high | 231147 | 277 | 2.656 | 3.825 | PASS |
| maslak | night | high | 256116 | 301 | 2.913 | 3.806 | PASS |
| bogaz | day | high | 352978 | 275 | 2.654 | 3.748 | PASS |
| bogaz | night | high | 380631 | 370 | 2.963 | 4.029 | PASS |
| galata | day | high | 291882 | 365 | 2.621 | 3.379 | PASS |
| galata | night | high | 358183 | 424 | 2.935 | 4.678 | PASS |
| yildirim | day | high | 320435 | 284 | 2.777 | 3.807 | PASS |
| yildirim | night | high | 311256 | 341 | 3.018 | 4.48 | PASS |
| dolapdere | day | high | 292936 | 280 | 2.902 | 4.023 | PASS |
| dolapdere | night | high | 266453 | 338 | 3.217 | 4.42 | PASS |
| taksim | day | high | 300324 | 320 | 2.815 | 4.546 | PASS |
| taksim | night | high | 303268 | 382 | 3.231 | 4.977 | PASS |
| nisantasi | day | high | 296216 | 266 | 2.714 | 3.865 | PASS |
| nisantasi | night | high | 304794 | 344 | 2.985 | 4.373 | PASS |

## Race start peak, all passes (car_launch, night, 5 rivals)

| track | preset | run | peak primitives | at s | peak draws | verdict |
|---|---|---|---|---|---|---|
| city | low | 1 | 190348 | 0.92 | 220 | PASS |
| maslak | low | 1 | 180631 | 1.04 | 194 | PASS |
| bogaz | low | 1 | 286383 | 3.25 | 280 | FAIL |
| galata | low | 1 | 200927 | 5.21 | 153 | PASS |
| yildirim | low | 1 | 179145 | 8.01 | 116 | PASS |
| dolapdere | low | 1 | 159299 | 5.38 | 164 | PASS |
| taksim | low | 1 | 185402 | 3.31 | 221 | PASS |
| nisantasi | low | 1 | 158400 | 3.51 | 176 | PASS |
| city | high | 1 | 368907 | 2.05 | 297 | PASS |
| maslak | high | 1 | 338121 | 0.80 | 238 | PASS |
| bogaz | high | 1 | 488723 | 0.56 | 337 | FAIL |
| galata | high | 1 | 381016 | 5.56 | 245 | PASS |
| yildirim | high | 1 | 440378 | 8.26 | 201 | PASS |
| dolapdere | high | 1 | 327809 | 2.86 | 235 | PASS |
| taksim | high | 1 | 367398 | 2.96 | 299 | PASS |
| nisantasi | high | 1 | 336001 | 1.25 | 273 | PASS |

## Barcelona city pack (barcelona_tracks)

| frame | preset | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|
| bcn_eixample_night_gameplay | high | 286425 | 283 | 2.242 | 3.204 | PASS |
| bcn_eixample_night_gameplay_low | low | 170624 | 157 | 2.777 | 4.17 | PASS |
| bcn_eixample_night_grid | high | 275256 | 221 | 1.755 | 2.785 | PASS |
| bcn_eixample_night_grid_low | low | 163910 | 136 | 1.06 | 1.42 | PASS |
| bcn_eixample_night_line25 | high | 91611 | 119 | 1.431 | 1.872 | PASS |
| bcn_eixample_night_line25_low | low | 66701 | 79 | 1.051 | 1.379 | PASS |
| bcn_eixample_night_line50 | high | 96886 | 133 | 1.372 | 1.723 | PASS |
| bcn_eixample_night_line50_low | low | 63120 | 61 | 1.008 | 1.386 | PASS |
| bcn_eixample_night_line75 | high | 95606 | 146 | 1.413 | 2.441 | PASS |
| bcn_eixample_night_line75_low | low | 69566 | 100 | 1.054 | 1.328 | PASS |
| bcn_eixample_night_street | high | 164507 | 188 | 1.564 | 2.033 | PASS |
| bcn_eixample_night_street_low | low | 103718 | 113 | 1.067 | 1.465 | PASS |
| bcn_garraf_night_gameplay | high | 305922 | 245 | 2.344 | 3.103 | PASS |
| bcn_garraf_night_gameplay_low | low | 157013 | 149 | 2.342 | 3.754 | PASS |
| bcn_garraf_night_grid | high | 280603 | 191 | 1.59 | 2.756 | PASS |
| bcn_garraf_night_grid_low | low | 148241 | 108 | 1.099 | 1.585 | PASS |
| bcn_garraf_night_line25 | high | 105513 | 140 | 1.297 | 1.916 | PASS |
| bcn_garraf_night_line25_low | low | 69098 | 85 | 1.011 | 1.432 | PASS |
| bcn_garraf_night_line50 | high | 66139 | 119 | 1.278 | 1.704 | PASS |
| bcn_garraf_night_line50_low | low | 43631 | 60 | 1.002 | 1.396 | PASS |
| bcn_garraf_night_line75 | high | 64129 | 132 | 1.318 | 2.236 | PASS |
| bcn_garraf_night_line75_low | low | 40914 | 69 | 1.034 | 1.536 | PASS |
| bcn_garraf_night_street | high | 155391 | 157 | 1.419 | 1.768 | PASS |
| bcn_garraf_night_street_low | low | 82861 | 91 | 1.005 | 1.408 | PASS |
| bcn_montjuic_night_gameplay | high | 268557 | 247 | 2.338 | 3.204 | PASS |
| bcn_montjuic_night_gameplay_low | low | 147735 | 147 | 2.511 | 3.795 | PASS |
| bcn_montjuic_night_grid | high | 237976 | 199 | 1.922 | 3.064 | PASS |
| bcn_montjuic_night_grid_low | low | 134136 | 96 | 1.001 | 1.302 | PASS |
| bcn_montjuic_night_line25 | high | 66049 | 69 | 1.218 | 1.752 | PASS |
| bcn_montjuic_night_line25_low | low | 50146 | 45 | 0.964 | 1.569 | PASS |
| bcn_montjuic_night_line50 | high | 64671 | 100 | 1.183 | 1.705 | PASS |
| bcn_montjuic_night_line50_low | low | 34732 | 44 | 0.96 | 1.336 | PASS |
| bcn_montjuic_night_line75 | high | 90479 | 142 | 1.296 | 1.709 | PASS |
| bcn_montjuic_night_line75_low | low | 62933 | 74 | 1.023 | 1.439 | PASS |
| bcn_montjuic_night_street | high | 111155 | 149 | 1.43 | 1.808 | PASS |
| bcn_montjuic_night_street_low | low | 68253 | 66 | 1.006 | 1.429 | PASS |
| bcn_sitges_night_gameplay | high | 289269 | 250 | 2.373 | 3.017 | PASS |
| bcn_sitges_night_gameplay_low | low | 160286 | 131 | 2.197 | 3.717 | PASS |
| bcn_sitges_night_grid | high | 224966 | 180 | 1.659 | 2.617 | PASS |
| bcn_sitges_night_grid_low | low | 104841 | 86 | 0.995 | 1.336 | PASS |
| bcn_sitges_night_line25 | high | 91879 | 140 | 1.354 | 1.7 | PASS |
| bcn_sitges_night_line25_low | low | 54338 | 79 | 1.044 | 1.414 | PASS |
| bcn_sitges_night_line50 | high | 54691 | 85 | 1.219 | 1.576 | PASS |
| bcn_sitges_night_line50_low | low | 22801 | 45 | 0.999 | 1.374 | PASS |
| bcn_sitges_night_line75 | high | 124742 | 178 | 1.271 | 1.651 | PASS |
| bcn_sitges_night_line75_low | low | 73444 | 122 | 0.964 | 1.447 | PASS |
| bcn_sitges_night_street | high | 129633 | 141 | 1.453 | 1.771 | PASS |
| bcn_sitges_night_street_low | low | 63384 | 64 | 1.052 | 1.505 | PASS |

## Prioritised defects (worst first)

1. bogaz launch run 1 low: 286383 primitives / 280 draws (125 % of budget)
2. bogaz launch run 1 high: 488723 primitives / 337 draws (109 % of budget)
3. bogaz night low: 244149 primitives / 241 draws (106 % of budget)
4. bogaz day low: 243589 primitives / 193 draws (106 % of budget)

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

Cells over budget or missing: 4. Paste this file into GRAPHICS_BENCHMARK.md with the date and machine.

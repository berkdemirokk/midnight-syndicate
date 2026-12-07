# GPU verification 20261202_043737 (quick mode)

Commit: `9bf7657ea841702ec0be84f7756dca91176f7311`.
Machine: NVIDIA GeForce RTX 5060 Ti (desktop GPU; NOT an iPhone number). Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`.
Car LOD logic gate: PASS.

Budgets: Low 230000 primitives / 230 draws, High 450000 / 500.

## Chase view 10 s after GO (tod_tracks)

| track | tod | preset | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|
| city | day | low | 190904 | 209 | 2.988 | 4.899 | PASS |
| city | night | low | 168410 | 208 | 3.435 | 4.683 | PASS |
| maslak | day | low | 156045 | 183 | 3.638 | 5.407 | PASS |
| maslak | night | low | 154229 | 183 | 2.253 | 3.102 | PASS |
| bogaz | day | low | 242647 | 242 | 3.627 | 5.045 | FAIL |
| bogaz | night | low | 243095 | 246 | 3.301 | 5.013 | FAIL |
| galata | day | low | 198911 | 219 | 3.673 | 5.024 | PASS |
| galata | night | low | 197569 | 219 | 2.812 | 4.946 | PASS |
| yildirim | day | low | 156677 | 194 | 2.237 | 3.277 | PASS |
| yildirim | night | low | 155146 | 201 | 3.967 | 6.203 | PASS |
| dolapdere | day | low | 154454 | 218 | 2.967 | 5.454 | PASS |
| dolapdere | night | low | 151024 | 217 | 3.787 | 5.314 | PASS |
| taksim | day | low | 153873 | 229 | 3.143 | 6.518 | PASS |
| taksim | night | low | 151119 | 228 | 3.832 | 5.826 | PASS |
| nisantasi | day | low | 149115 | 170 | 2.048 | 2.85 | PASS |
| nisantasi | night | low | 147483 | 171 | 2.082 | 3.125 | PASS |
| city | day | high | 304244 | 363 | 2.697 | 3.77 | PASS |
| city | night | high | 330378 | 401 | 2.911 | 4.152 | PASS |
| maslak | day | high | 231147 | 277 | 2.666 | 3.92 | PASS |
| maslak | night | high | 247598 | 268 | 2.825 | 3.948 | PASS |
| bogaz | day | high | 390017 | 320 | 2.796 | 3.732 | PASS |
| bogaz | night | high | 413685 | 366 | 2.994 | 4.703 | PASS |
| galata | day | high | 338292 | 375 | 2.736 | 3.845 | PASS |
| galata | night | high | 407977 | 435 | 2.918 | 4.249 | PASS |
| yildirim | day | high | 346119 | 313 | 2.733 | 3.684 | PASS |
| yildirim | night | high | 301542 | 363 | 2.913 | 3.973 | PASS |
| dolapdere | day | high | 302681 | 316 | 2.853 | 3.715 | PASS |
| dolapdere | night | high | 297417 | 383 | 3.207 | 4.301 | PASS |
| taksim | day | high | 303814 | 332 | 2.906 | 3.985 | PASS |
| taksim | night | high | 281584 | 368 | 3.098 | 4.065 | PASS |
| nisantasi | day | high | 334292 | 280 | 2.714 | 3.6 | PASS |
| nisantasi | night | high | 323057 | 354 | 2.995 | 4.324 | PASS |

## Race start peak, all passes (car_launch, night, 5 rivals)

| track | preset | run | peak primitives | at s | peak draws | verdict |
|---|---|---|---|---|---|---|
| city | low | 1 | 190348 | 0.55 | 220 | PASS |
| maslak | low | 1 | 180631 | 1.03 | 194 | PASS |
| bogaz | low | 1 | 284358 | 3.00 | 288 | FAIL |
| galata | low | 1 | 200960 | 5.21 | 156 | PASS |
| yildirim | low | 1 | 176895 | 8.00 | 123 | PASS |
| dolapdere | low | 1 | 167105 | 7.89 | 239 | FAIL |
| taksim | low | 1 | 174377 | 3.30 | 246 | FAIL |
| nisantasi | low | 1 | 158009 | 1.04 | 210 | PASS |
| city | high | 1 | 396526 | 2.00 | 300 | PASS |
| maslak | high | 1 | 365773 | 1.05 | 235 | PASS |
| bogaz | high | 1 | 526095 | 1.56 | 345 | FAIL |
| galata | high | 1 | 466755 | 5.60 | 251 | FAIL |
| yildirim | high | 1 | 469634 | 7.26 | 156 | FAIL |
| dolapdere | high | 1 | 370218 | 1.51 | 308 | PASS |
| taksim | high | 1 | 400753 | 0.85 | 335 | PASS |
| nisantasi | high | 1 | 374025 | 1.11 | 289 | PASS |

## Barcelona city pack (barcelona_tracks)

| frame | preset | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|
| bcn_eixample_night_gameplay | high | 279651 | 279 | 2.255 | 3.067 | PASS |
| bcn_eixample_night_gameplay_low | low | 171399 | 159 | 2.975 | 4.169 | PASS |
| bcn_eixample_night_grid | high | 304749 | 229 | 1.779 | 2.983 | PASS |
| bcn_eixample_night_grid_low | low | 163910 | 136 | 1.053 | 1.401 | PASS |
| bcn_eixample_night_line25 | high | 98719 | 120 | 1.492 | 2.728 | PASS |
| bcn_eixample_night_line25_low | low | 67491 | 82 | 1.053 | 1.34 | PASS |
| bcn_eixample_night_line50 | high | 101822 | 133 | 1.389 | 2.294 | PASS |
| bcn_eixample_night_line50_low | low | 63120 | 61 | 0.982 | 1.508 | PASS |
| bcn_eixample_night_line75 | high | 98082 | 148 | 1.415 | 1.824 | PASS |
| bcn_eixample_night_line75_low | low | 69566 | 100 | 1.034 | 1.496 | PASS |
| bcn_eixample_night_street | high | 187370 | 192 | 1.559 | 2.245 | PASS |
| bcn_eixample_night_street_low | low | 103718 | 113 | 1.08 | 1.336 | PASS |
| bcn_garraf_night_gameplay | high | 310269 | 241 | 2.307 | 3.1 | PASS |
| bcn_garraf_night_gameplay_low | low | 161431 | 151 | 2.349 | 3.665 | PASS |
| bcn_garraf_night_grid | high | 313475 | 197 | 1.575 | 2.847 | PASS |
| bcn_garraf_night_grid_low | low | 150512 | 111 | 1.039 | 1.366 | PASS |
| bcn_garraf_night_line25 | high | 114050 | 140 | 1.319 | 1.877 | PASS |
| bcn_garraf_night_line25_low | low | 72372 | 89 | 1.025 | 1.329 | PASS |
| bcn_garraf_night_line50 | high | 66139 | 119 | 1.247 | 1.917 | PASS |
| bcn_garraf_night_line50_low | low | 43631 | 60 | 1.045 | 1.469 | PASS |
| bcn_garraf_night_line75 | high | 68629 | 132 | 1.275 | 1.641 | PASS |
| bcn_garraf_night_line75_low | low | 40914 | 69 | 1.034 | 1.4 | PASS |
| bcn_garraf_night_street | high | 182468 | 163 | 1.424 | 1.766 | PASS |
| bcn_garraf_night_street_low | low | 85132 | 94 | 1.017 | 1.434 | PASS |
| bcn_montjuic_night_gameplay | high | 268950 | 248 | 2.339 | 2.915 | PASS |
| bcn_montjuic_night_gameplay_low | low | 148492 | 149 | 3.074 | 3.945 | PASS |
| bcn_montjuic_night_grid | high | 260401 | 204 | 1.657 | 3.013 | PASS |
| bcn_montjuic_night_grid_low | low | 134136 | 96 | 1.096 | 1.765 | PASS |
| bcn_montjuic_night_line25 | high | 73025 | 71 | 1.224 | 1.719 | PASS |
| bcn_montjuic_night_line25_low | low | 50146 | 45 | 0.984 | 1.305 | PASS |
| bcn_montjuic_night_line50 | high | 64193 | 99 | 1.173 | 1.8 | PASS |
| bcn_montjuic_night_line50_low | low | 36937 | 46 | 0.966 | 1.4 | PASS |
| bcn_montjuic_night_line75 | high | 97947 | 143 | 1.301 | 1.705 | PASS |
| bcn_montjuic_night_line75_low | low | 65204 | 78 | 1.039 | 1.6 | PASS |
| bcn_montjuic_night_street | high | 135733 | 155 | 1.434 | 1.831 | PASS |
| bcn_montjuic_night_street_low | low | 68253 | 66 | 1.011 | 1.388 | PASS |
| bcn_sitges_night_gameplay | high | 414388 | 264 | 2.403 | 3.398 | PASS |
| bcn_sitges_night_gameplay_low | low | 161245 | 137 | 2.514 | 3.74 | PASS |
| bcn_sitges_night_grid | high | 247483 | 186 | 1.67 | 3.088 | PASS |
| bcn_sitges_night_grid_low | low | 106560 | 86 | 0.972 | 1.285 | PASS |
| bcn_sitges_night_line25 | high | 91879 | 140 | 1.351 | 1.674 | PASS |
| bcn_sitges_night_line25_low | low | 54338 | 79 | 1.036 | 1.441 | PASS |
| bcn_sitges_night_line50 | high | 52215 | 83 | 1.172 | 1.588 | PASS |
| bcn_sitges_night_line50_low | low | 22801 | 45 | 0.997 | 1.599 | PASS |
| bcn_sitges_night_line75 | high | 140232 | 178 | 1.273 | 1.684 | PASS |
| bcn_sitges_night_line75_low | low | 73510 | 124 | 0.929 | 1.225 | PASS |
| bcn_sitges_night_street | high | 152496 | 145 | 1.474 | 1.855 | PASS |
| bcn_sitges_night_street_low | low | 65103 | 64 | 1.012 | 1.172 | PASS |

## Prioritised defects (worst first)

1. bogaz launch run 1 low: 284358 primitives / 288 draws (125 % of budget)
2. bogaz launch run 1 high: 526095 primitives / 345 draws (117 % of budget)
3. taksim launch run 1 low: 174377 primitives / 246 draws (107 % of budget)
4. bogaz night low: 243095 primitives / 246 draws (107 % of budget)
5. bogaz day low: 242647 primitives / 242 draws (105 % of budget)
6. yildirim launch run 1 high: 469634 primitives / 156 draws (104 % of budget)
7. dolapdere launch run 1 low: 167105 primitives / 239 draws (104 % of budget)
8. galata launch run 1 high: 466755 primitives / 251 draws (104 % of budget)

Visual defects are not detected automatically: look at every contact sheet before scoring (CLAUDE.md, graphics first).

## Contact sheets (real captures of this run)

- `sheet_tracks_low.jpg`
- `sheet_garage_low.jpg`
- `sheet_tracks_high.jpg`
- `sheet_garage_high.jpg`
- `before_after_bcn_eixample_night_gameplay.jpg`
- `before_after_bcn_eixample_night_gameplay_low.jpg`
- `before_after_bcn_eixample_night_grid.jpg`
- `before_after_bcn_eixample_night_grid_low.jpg`
- `before_after_bcn_eixample_night_line25.jpg`
- `before_after_bcn_eixample_night_line25_low.jpg`
- `before_after_bcn_eixample_night_line50.jpg`
- `before_after_bcn_eixample_night_line50_low.jpg`
- `before_after_bcn_eixample_night_line75.jpg`
- `before_after_bcn_eixample_night_line75_low.jpg`
- `before_after_bcn_eixample_night_street.jpg`
- `before_after_bcn_eixample_night_street_low.jpg`
- `before_after_bcn_garraf_night_gameplay.jpg`
- `before_after_bcn_garraf_night_gameplay_low.jpg`
- `before_after_bcn_garraf_night_grid.jpg`
- `before_after_bcn_garraf_night_grid_low.jpg`
- `before_after_bcn_garraf_night_line25.jpg`
- `before_after_bcn_garraf_night_line25_low.jpg`
- `before_after_bcn_garraf_night_line50.jpg`
- `before_after_bcn_garraf_night_line50_low.jpg`
- `before_after_bcn_garraf_night_line75.jpg`
- `before_after_bcn_garraf_night_line75_low.jpg`
- `before_after_bcn_garraf_night_street.jpg`
- `before_after_bcn_garraf_night_street_low.jpg`
- `before_after_bcn_montjuic_night_gameplay.jpg`
- `before_after_bcn_montjuic_night_gameplay_low.jpg`
- `before_after_bcn_montjuic_night_grid.jpg`
- `before_after_bcn_montjuic_night_grid_low.jpg`
- `before_after_bcn_montjuic_night_line25.jpg`
- `before_after_bcn_montjuic_night_line25_low.jpg`
- `before_after_bcn_montjuic_night_line50.jpg`
- `before_after_bcn_montjuic_night_line50_low.jpg`
- `before_after_bcn_montjuic_night_line75.jpg`
- `before_after_bcn_montjuic_night_line75_low.jpg`
- `before_after_bcn_montjuic_night_street.jpg`
- `before_after_bcn_montjuic_night_street_low.jpg`
- `before_after_bcn_sitges_night_gameplay.jpg`
- `before_after_bcn_sitges_night_gameplay_low.jpg`
- `before_after_bcn_sitges_night_grid.jpg`
- `before_after_bcn_sitges_night_grid_low.jpg`
- `before_after_bcn_sitges_night_line25.jpg`
- `before_after_bcn_sitges_night_line25_low.jpg`
- `before_after_bcn_sitges_night_line50.jpg`
- `before_after_bcn_sitges_night_line50_low.jpg`
- `before_after_bcn_sitges_night_line75.jpg`
- `before_after_bcn_sitges_night_line75_low.jpg`
- `before_after_bcn_sitges_night_street.jpg`
- `before_after_bcn_sitges_night_street_low.jpg`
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

Cells over budget or missing: 8. Paste this file into GRAPHICS_BENCHMARK.md with the date and machine.

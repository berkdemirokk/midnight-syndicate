# GPU verification 20261202_090324 (quick mode)

Commit: `a0362056c9cb1978e35e7a65f03cc17d07817a5d` (game/ has uncommitted changes).
Machine: NVIDIA GeForce RTX 5060 Ti (desktop GPU; NOT an iPhone number). Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`.
Car LOD logic gate: PASS.

Budgets: Low 230000 primitives / 230 draws, High 450000 / 500.

## Chase view 10 s after GO (tod_tracks)

| track | tod | preset | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|
| bogaz | day | low | 243534 | 237 | 3.137 | 4.853 | FAIL |
| bogaz | night | low | 243047 | 244 | 2.794 | 4.761 | FAIL |
| taksim | day | low | 153562 | 234 | 3.001 | 5.568 | FAIL |
| taksim | night | low | 150930 | 233 | 2.316 | 3.241 | FAIL |
| nisantasi | day | low | 136426 | 163 | 2.63 | 4.957 | PASS |
| nisantasi | night | low | 136503 | 162 | 3.392 | 5.371 | PASS |
| dolapdere | day | low | 150205 | 208 | 3.605 | 5.271 | PASS |
| dolapdere | night | low | 146829 | 207 | 3.218 | 5.416 | PASS |
| yildirim | day | low | 157342 | 202 | 2.933 | 4.599 | PASS |
| yildirim | night | low | 155146 | 201 | 3.148 | 4.688 | PASS |
| bogaz | day | high | 378685 | 324 | 2.867 | 4.473 | PASS |
| bogaz | night | high | 417108 | 372 | 6.775 | 9.596 | PASS |
| taksim | day | high | 303380 | 377 | 6.543 | 9.079 | PASS |
| taksim | night | high | 293528 | 414 | 7.046 | 10.024 | PASS |
| nisantasi | day | high | 291726 | 268 | 5.793 | 8.789 | PASS |
| nisantasi | night | high | 301358 | 352 | 6.128 | 9.338 | PASS |
| dolapdere | day | high | 319057 | 317 | 6.168 | 9.869 | PASS |
| dolapdere | night | high | 293326 | 357 | 6.596 | 8.817 | PASS |
| yildirim | day | high | 367935 | 315 | 5.81 | 8.831 | PASS |
| yildirim | night | high | 299074 | 345 | 6.098 | 9.27 | PASS |

## Barcelona city pack (barcelona_tracks)

| frame | preset | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|
| bcn_eixample_night_gameplay | high | 279651 | 279 | 4.39 | 59.12 | PASS |
| bcn_eixample_night_gameplay_low | low | 171399 | 159 | 3.711 | 19.092 | PASS |
| bcn_eixample_night_grid | high | 304749 | 229 | 2.578 | 6.573 | PASS |
| bcn_eixample_night_grid_low | low | 163910 | 136 | 1.71 | 4.027 | PASS |
| bcn_eixample_night_line25 | high | 98719 | 120 | 1.859 | 3.672 | PASS |
| bcn_eixample_night_line25_low | low | 67491 | 82 | 1.361 | 2.462 | PASS |
| bcn_eixample_night_line50 | high | 101822 | 133 | 1.897 | 3.332 | PASS |
| bcn_eixample_night_line50_low | low | 63120 | 61 | 0.961 | 1.422 | PASS |
| bcn_eixample_night_line75 | high | 98082 | 148 | 2.163 | 3.851 | PASS |
| bcn_eixample_night_line75_low | low | 69566 | 100 | 1.026 | 1.483 | PASS |
| bcn_eixample_night_street | high | 187370 | 192 | 2.246 | 4.217 | PASS |
| bcn_eixample_night_street_low | low | 103718 | 113 | 1.565 | 3.371 | PASS |
| bcn_garraf_night_gameplay | high | 312948 | 243 | 2.351 | 3.139 | PASS |
| bcn_garraf_night_gameplay_low | low | 161527 | 146 | 3.766 | 6.628 | PASS |
| bcn_garraf_night_grid | high | 313475 | 197 | 1.604 | 2.748 | PASS |
| bcn_garraf_night_grid_low | low | 150512 | 111 | 1.403 | 3.513 | PASS |
| bcn_garraf_night_line25 | high | 114050 | 140 | 1.316 | 1.783 | PASS |
| bcn_garraf_night_line25_low | low | 72372 | 89 | 1.392 | 3.215 | PASS |
| bcn_garraf_night_line50 | high | 66139 | 119 | 1.337 | 2.215 | PASS |
| bcn_garraf_night_line50_low | low | 43631 | 60 | 1.267 | 2.445 | PASS |
| bcn_garraf_night_line75 | high | 68629 | 132 | 1.258 | 1.59 | PASS |
| bcn_garraf_night_line75_low | low | 40914 | 69 | 1.4 | 2.539 | PASS |
| bcn_garraf_night_street | high | 182468 | 163 | 1.435 | 1.86 | PASS |
| bcn_garraf_night_street_low | low | 85132 | 94 | 1.405 | 2.982 | PASS |
| bcn_montjuic_night_gameplay | high | 270182 | 249 | 4.328 | 7.514 | PASS |
| bcn_montjuic_night_gameplay_low | low | 148492 | 149 | 3.375 | 6.366 | PASS |
| bcn_montjuic_night_grid | high | 260401 | 204 | 2.487 | 6.735 | PASS |
| bcn_montjuic_night_grid_low | low | 134136 | 96 | 1.431 | 2.896 | PASS |
| bcn_montjuic_night_line25 | high | 73025 | 71 | 1.632 | 3.71 | PASS |
| bcn_montjuic_night_line25_low | low | 50146 | 45 | 1.264 | 2.335 | PASS |
| bcn_montjuic_night_line50 | high | 64193 | 99 | 1.5 | 3.25 | PASS |
| bcn_montjuic_night_line50_low | low | 36937 | 46 | 1.192 | 2.107 | PASS |
| bcn_montjuic_night_line75 | high | 97947 | 143 | 1.759 | 3.74 | PASS |
| bcn_montjuic_night_line75_low | low | 65204 | 78 | 1.337 | 2.406 | PASS |
| bcn_montjuic_night_street | high | 135733 | 155 | 2.131 | 4.222 | PASS |
| bcn_montjuic_night_street_low | low | 68253 | 66 | 1.269 | 2.311 | PASS |
| bcn_sitges_night_gameplay | high | 414626 | 266 | 2.411 | 3.292 | PASS |
| bcn_sitges_night_gameplay_low | low | 161043 | 133 | 3.263 | 6.707 | PASS |
| bcn_sitges_night_grid | high | 247483 | 186 | 1.656 | 2.964 | PASS |
| bcn_sitges_night_grid_low | low | 106560 | 86 | 1.534 | 3.105 | PASS |
| bcn_sitges_night_line25 | high | 91879 | 140 | 1.346 | 1.75 | PASS |
| bcn_sitges_night_line25_low | low | 54338 | 79 | 1.365 | 2.632 | PASS |
| bcn_sitges_night_line50 | high | 52215 | 83 | 1.236 | 1.72 | PASS |
| bcn_sitges_night_line50_low | low | 22801 | 45 | 1.277 | 2.64 | PASS |
| bcn_sitges_night_line75 | high | 140232 | 178 | 1.272 | 1.61 | PASS |
| bcn_sitges_night_line75_low | low | 73510 | 124 | 1.262 | 3.527 | PASS |
| bcn_sitges_night_street | high | 152496 | 145 | 1.461 | 1.872 | PASS |
| bcn_sitges_night_street_low | low | 65103 | 64 | 1.352 | 2.576 | PASS |

## Prioritised defects (worst first)

1. bogaz night low: 243047 primitives / 244 draws (106 % of budget)
2. bogaz day low: 243534 primitives / 237 draws (106 % of budget)
3. taksim day low: 153562 primitives / 234 draws (102 % of budget)
4. taksim night low: 150930 primitives / 233 draws (101 % of budget)

Visual defects are not detected automatically: look at every contact sheet before scoring (CLAUDE.md, graphics first).

## Contact sheets (real captures of this run)

- `sheet_tracks_low.jpg`
- `sheet_tracks_high.jpg`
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
- `before_after_dolapdere_day.jpg`
- `before_after_dolapdere_day_low.jpg`
- `before_after_dolapdere_night.jpg`
- `before_after_dolapdere_night_low.jpg`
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

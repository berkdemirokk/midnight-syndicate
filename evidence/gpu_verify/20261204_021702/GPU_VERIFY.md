# GPU verification 20261204_021702 (quick mode)

Commit: `28d22d6e9a79f6377bb8083d2d1799272541dd35`.
Machine: NVIDIA GeForce RTX 5060 Ti (desktop GPU; NOT an iPhone number). Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`.
Car LOD logic gate: PASS.

Budgets: Low 230000 primitives / 230 draws, High 450000 / 500.
Profiles: the budget tables are measured on the phone detail profile (`-- --phone-profile`), the look pass on the desktop detail profile (what a desktop player sees). Each row names its profile and preset; "not confirmed" means the capture left no record of it.

## Chase view 10 s after GO (tod_tracks)

| track | tod | preset | profile | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|---|
| city | day | low | phone | 169745 | 185 | 3.799 | 7.296 | PASS |
| city | night | low | phone | 165991 | 185 | 3.462 | 4.397 | PASS |
| maslak | day | low | phone | 129749 | 159 | 3.898 | 6.759 | PASS |
| maslak | night | low | phone | 127731 | 159 | 3.397 | 4.615 | PASS |
| bogaz | day | low | phone | 191931 | 209 | 3.487 | 7.219 | PASS |
| bogaz | night | low | phone | 192323 | 214 | 3.498 | 4.525 | PASS |
| galata | day | low | phone | 185788 | 203 | 3.374 | 4.329 | PASS |
| galata | night | low | phone | 184496 | 203 | 3.578 | 4.993 | PASS |
| yildirim | day | low | phone | 143529 | 181 | 3.341 | 4.426 | PASS |
| yildirim | night | low | phone | 141333 | 180 | 3.67 | 5.005 | PASS |
| dolapdere | day | low | phone | 128304 | 196 | 3.473 | 4.445 | PASS |
| dolapdere | night | low | phone | 125344 | 196 | 3.553 | 4.639 | PASS |
| taksim | day | low | phone | 143193 | 185 | 3.595 | 4.967 | PASS |
| taksim | night | low | phone | 140573 | 184 | 3.423 | 4.539 | PASS |
| nisantasi | day | low | phone | 116892 | 139 | 3.266 | 4.247 | PASS |
| nisantasi | night | low | phone | 115304 | 139 | 3.386 | 4.825 | PASS |
| city | day | high | phone | 291730 | 340 | 3.854 | 6.432 | PASS |
| city | night | high | phone | 296977 | 373 | 3.76 | 4.61 | PASS |
| maslak | day | high | phone | 207763 | 254 | 3.988 | 5.425 | PASS |
| maslak | night | high | phone | 223797 | 274 | 3.714 | 4.84 | PASS |
| bogaz | day | high | phone | 311372 | 295 | 3.585 | 4.299 | PASS |
| bogaz | night | high | phone | 332437 | 340 | 3.852 | 4.894 | PASS |
| galata | day | high | phone | 320258 | 356 | 3.935 | 6.427 | PASS |
| galata | night | high | phone | 371629 | 415 | 4.628 | 17.709 | PASS |
| yildirim | day | high | phone | 358378 | 293 | 3.694 | 4.671 | PASS |
| yildirim | night | high | phone | 309137 | 364 | 3.869 | 4.875 | PASS |
| dolapdere | day | high | phone | 271238 | 296 | 3.922 | 6.052 | PASS |
| dolapdere | night | high | phone | 246205 | 340 | 4.519 | 5.723 | PASS |
| taksim | day | high | phone | 304441 | 325 | 4.275 | 14.855 | PASS |
| taksim | night | high | phone | 286852 | 373 | 4.858 | 9.919 | PASS |
| nisantasi | day | high | phone | 278382 | 247 | 3.656 | 4.613 | PASS |
| nisantasi | night | high | phone | 278544 | 323 | 3.986 | 4.814 | PASS |

## Barcelona city pack (barcelona_tracks)

| frame | preset | profile | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|
| bcn_eixample_night_gameplay | high | phone | 256001 | 268 | 3.24 | 4.022 | PASS |
| bcn_eixample_night_gameplay_low | low | phone | 160163 | 139 | 3.003 | 3.827 | PASS |
| bcn_eixample_night_grid | high | phone | 254169 | 236 | 2.051 | 3.318 | PASS |
| bcn_eixample_night_grid_low | low | phone | 162514 | 139 | 1.039 | 1.342 | PASS |
| bcn_eixample_night_line25 | high | phone | 91231 | 127 | 1.599 | 2.716 | PASS |
| bcn_eixample_night_line25_low | low | phone | 66771 | 82 | 0.998 | 1.383 | PASS |
| bcn_eixample_night_line50 | high | phone | 96164 | 131 | 1.432 | 2.147 | PASS |
| bcn_eixample_night_line50_low | low | phone | 63118 | 60 | 0.948 | 1.549 | PASS |
| bcn_eixample_night_line75 | high | phone | 94488 | 150 | 1.485 | 2.206 | PASS |
| bcn_eixample_night_line75_low | low | phone | 69612 | 101 | 1.003 | 1.429 | PASS |
| bcn_eixample_night_street | high | phone | 176423 | 199 | 1.804 | 2.35 | PASS |
| bcn_eixample_night_street_low | low | phone | 103788 | 116 | 1.047 | 1.521 | PASS |
| bcn_garraf_night_gameplay | high | phone | 277379 | 222 | 3.385 | 4.116 | PASS |
| bcn_garraf_night_gameplay_low | low | phone | 145224 | 122 | 3.13 | 3.88 | PASS |
| bcn_garraf_night_grid | high | phone | 264571 | 195 | 1.628 | 2.756 | PASS |
| bcn_garraf_night_grid_low | low | phone | 144054 | 108 | 0.953 | 1.32 | PASS |
| bcn_garraf_night_line25 | high | phone | 106154 | 124 | 1.226 | 1.707 | PASS |
| bcn_garraf_night_line25_low | low | phone | 65313 | 81 | 0.99 | 1.256 | PASS |
| bcn_garraf_night_line50 | high | phone | 72562 | 124 | 1.25 | 1.677 | PASS |
| bcn_garraf_night_line50_low | low | phone | 50151 | 64 | 0.979 | 1.493 | PASS |
| bcn_garraf_night_line75 | high | phone | 70637 | 139 | 1.311 | 1.657 | PASS |
| bcn_garraf_night_line75_low | low | phone | 47386 | 69 | 0.995 | 1.26 | PASS |
| bcn_garraf_night_street | high | phone | 174935 | 162 | 1.46 | 1.862 | PASS |
| bcn_garraf_night_street_low | low | phone | 88597 | 91 | 0.972 | 1.317 | PASS |
| bcn_montjuic_night_gameplay | high | phone | 245773 | 235 | 3.271 | 4.16 | PASS |
| bcn_montjuic_night_gameplay_low | low | phone | 136935 | 123 | 2.919 | 3.571 | PASS |
| bcn_montjuic_night_grid | high | phone | 216352 | 199 | 1.666 | 2.231 | PASS |
| bcn_montjuic_night_grid_low | low | phone | 132573 | 94 | 1.005 | 1.447 | PASS |
| bcn_montjuic_night_line25 | high | phone | 65607 | 67 | 1.095 | 1.514 | PASS |
| bcn_montjuic_night_line25_low | low | phone | 46523 | 43 | 0.903 | 1.467 | PASS |
| bcn_montjuic_night_line50 | high | phone | 64717 | 103 | 1.106 | 1.465 | PASS |
| bcn_montjuic_night_line50_low | low | phone | 34730 | 43 | 0.909 | 1.256 | PASS |
| bcn_montjuic_night_line75 | high | phone | 89124 | 142 | 1.261 | 1.622 | PASS |
| bcn_montjuic_night_line75_low | low | phone | 62931 | 73 | 0.996 | 1.42 | PASS |
| bcn_montjuic_night_street | high | phone | 123701 | 146 | 1.472 | 1.852 | PASS |
| bcn_montjuic_night_street_low | low | phone | 67651 | 63 | 0.994 | 1.384 | PASS |
| bcn_sitges_night_gameplay | high | phone | 322113 | 243 | 3.231 | 4.094 | PASS |
| bcn_sitges_night_gameplay_low | low | phone | 146895 | 112 | 2.958 | 3.664 | PASS |
| bcn_sitges_night_grid | high | phone | 204000 | 185 | 1.689 | 3.105 | PASS |
| bcn_sitges_night_grid_low | low | phone | 103373 | 85 | 0.951 | 1.394 | PASS |
| bcn_sitges_night_line25 | high | phone | 108356 | 153 | 1.322 | 1.653 | PASS |
| bcn_sitges_night_line25_low | low | phone | 68727 | 80 | 1.0 | 1.344 | PASS |
| bcn_sitges_night_line50 | high | phone | 54547 | 87 | 1.135 | 1.506 | PASS |
| bcn_sitges_night_line50_low | low | phone | 22799 | 44 | 0.94 | 1.286 | PASS |
| bcn_sitges_night_line75 | high | phone | 141099 | 171 | 1.257 | 1.659 | PASS |
| bcn_sitges_night_line75_low | low | phone | 79434 | 111 | 0.928 | 1.289 | PASS |
| bcn_sitges_night_street | high | phone | 143666 | 150 | 1.438 | 1.88 | PASS |
| bcn_sitges_night_street_low | low | phone | 63382 | 63 | 0.98 | 1.381 | PASS |

## Prioritised defects (worst first)

None over budget.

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

Cells over budget, missing or on the wrong profile: 0 (of which look pass 0, golden comparison 0). Paste this file into GRAPHICS_BENCHMARK.md with the date and machine.

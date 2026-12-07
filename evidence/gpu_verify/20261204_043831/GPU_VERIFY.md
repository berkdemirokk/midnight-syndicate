# GPU verification 20261204_043831 (quick mode)

Commit: `0a5eeb59870ea4b91ac22408c006658c408d5ee5`.
Machine: NVIDIA GeForce RTX 5060 Ti (desktop GPU; NOT an iPhone number). Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`.
Car LOD logic gate: PASS.

Budgets: Low 230000 primitives / 230 draws, High 450000 / 500.
Profiles: the budget tables are measured on the phone detail profile (`-- --phone-profile`), the look pass on the desktop detail profile (what a desktop player sees). Each row names its profile and preset; "not confirmed" means the capture left no record of it.

## Chase view 10 s after GO (tod_tracks)

| track | tod | preset | profile | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|---|
| yildirim | day | low | phone | 164683 | 184 | 3.945 | 5.577 | PASS |
| yildirim | night | low | phone | 144262 | 166 | 3.701 | 5.319 | PASS |
| dolapdere | day | low | phone | 127494 | 199 | 3.58 | 4.883 | PASS |
| dolapdere | night | low | phone | 120712 | 196 | 3.843 | 4.885 | PASS |
| taksim | day | low | phone | 143377 | 190 | 4.701 | 6.426 | PASS |
| taksim | night | low | phone | 140757 | 192 | 4.449 | 9.698 | PASS |
| nisantasi | day | low | phone | 114934 | 144 | 4.463 | 7.465 | PASS |
| nisantasi | night | low | phone | 113223 | 143 | 3.977 | 6.028 | PASS |
| yildirim | day | high | phone | 339362 | 302 | 4.103 | 5.375 | PASS |
| yildirim | night | high | phone | 307841 | 362 | 4.397 | 6.444 | PASS |
| dolapdere | day | high | phone | 266510 | 296 | 4.613 | 6.464 | PASS |
| dolapdere | night | high | phone | 246621 | 346 | 4.719 | 6.383 | PASS |
| taksim | day | high | phone | 301662 | 331 | 4.671 | 7.202 | PASS |
| taksim | night | high | phone | 288645 | 379 | 4.769 | 6.438 | PASS |
| nisantasi | day | high | phone | 278267 | 246 | 4.174 | 5.922 | PASS |
| nisantasi | night | high | phone | 277094 | 323 | 4.405 | 5.984 | PASS |

## Race start peak, all passes (car_launch, night, 5 rivals)

| track | preset | profile | run | peak primitives | at s | peak draws | verdict |
|---|---|---|---|---|---|---|---|
| yildirim | low | phone | 1 | 173638 | 8.43 | 134 | PASS |
| dolapdere | low | phone | 1 | 146671 | 2.26 | 204 | PASS |
| taksim | low | phone | 1 | 168608 | 0.24 | 226 | PASS |
| nisantasi | low | phone | 1 | 138651 | 0.98 | 206 | PASS |
| yildirim | high | phone | 1 | 422654 | 7.36 | 149 | PASS |
| dolapdere | high | phone | 1 | 285612 | 2.49 | 265 | PASS |
| taksim | high | phone | 1 | 332888 | 2.76 | 285 | PASS |
| nisantasi | high | phone | 1 | 299551 | 0.26 | 291 | PASS |

## Barcelona city pack (barcelona_tracks)

| frame | preset | profile | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|
| bcn_eixample_night_gameplay | high | phone | 250313 | 270 | 3.655 | 4.675 | PASS |
| bcn_eixample_night_gameplay_low | low | phone | 160137 | 140 | 3.357 | 4.298 | PASS |
| bcn_eixample_night_grid | high | phone | 254169 | 236 | 2.13 | 3.494 | PASS |
| bcn_eixample_night_grid_low | low | phone | 162514 | 139 | 1.095 | 1.483 | PASS |
| bcn_eixample_night_line25 | high | phone | 91231 | 127 | 1.416 | 1.779 | PASS |
| bcn_eixample_night_line25_low | low | phone | 66771 | 82 | 1.023 | 1.406 | PASS |
| bcn_eixample_night_line50 | high | phone | 96164 | 131 | 1.361 | 1.734 | PASS |
| bcn_eixample_night_line50_low | low | phone | 63118 | 60 | 0.969 | 1.441 | PASS |
| bcn_eixample_night_line75 | high | phone | 94488 | 150 | 1.398 | 1.799 | PASS |
| bcn_eixample_night_line75_low | low | phone | 69612 | 101 | 0.999 | 1.333 | PASS |
| bcn_eixample_night_street | high | phone | 176423 | 199 | 1.756 | 2.598 | PASS |
| bcn_eixample_night_street_low | low | phone | 103788 | 116 | 1.055 | 1.413 | PASS |
| bcn_garraf_night_gameplay | high | phone | 277345 | 221 | 3.919 | 5.226 | PASS |
| bcn_garraf_night_gameplay_low | low | phone | 147447 | 121 | 3.626 | 4.974 | PASS |
| bcn_garraf_night_grid | high | phone | 264571 | 195 | 1.644 | 2.925 | PASS |
| bcn_garraf_night_grid_low | low | phone | 144054 | 108 | 1.003 | 1.396 | PASS |
| bcn_garraf_night_line25 | high | phone | 106154 | 124 | 1.293 | 2.1 | PASS |
| bcn_garraf_night_line25_low | low | phone | 65313 | 81 | 0.976 | 1.457 | PASS |
| bcn_garraf_night_line50 | high | phone | 72562 | 124 | 1.434 | 2.283 | PASS |
| bcn_garraf_night_line50_low | low | phone | 50151 | 64 | 0.982 | 1.352 | PASS |
| bcn_garraf_night_line75 | high | phone | 70637 | 139 | 1.313 | 1.697 | PASS |
| bcn_garraf_night_line75_low | low | phone | 47386 | 69 | 0.977 | 1.567 | PASS |
| bcn_garraf_night_street | high | phone | 174935 | 162 | 1.464 | 1.854 | PASS |
| bcn_garraf_night_street_low | low | phone | 88597 | 91 | 1.0 | 1.435 | PASS |
| bcn_montjuic_night_gameplay | high | phone | 246511 | 235 | 3.809 | 4.913 | PASS |
| bcn_montjuic_night_gameplay_low | low | phone | 137181 | 125 | 3.446 | 4.838 | PASS |
| bcn_montjuic_night_grid | high | phone | 216352 | 199 | 1.59 | 2.366 | PASS |
| bcn_montjuic_night_grid_low | low | phone | 132573 | 94 | 1.038 | 1.368 | PASS |
| bcn_montjuic_night_line25 | high | phone | 65607 | 67 | 1.081 | 1.388 | PASS |
| bcn_montjuic_night_line25_low | low | phone | 46523 | 43 | 0.946 | 1.492 | PASS |
| bcn_montjuic_night_line50 | high | phone | 64717 | 103 | 1.103 | 1.439 | PASS |
| bcn_montjuic_night_line50_low | low | phone | 34730 | 43 | 0.927 | 1.283 | PASS |
| bcn_montjuic_night_line75 | high | phone | 89124 | 142 | 1.26 | 1.625 | PASS |
| bcn_montjuic_night_line75_low | low | phone | 62931 | 73 | 0.993 | 1.421 | PASS |
| bcn_montjuic_night_street | high | phone | 123701 | 146 | 1.393 | 1.775 | PASS |
| bcn_montjuic_night_street_low | low | phone | 67651 | 63 | 0.994 | 1.331 | PASS |
| bcn_sitges_night_gameplay | high | phone | 293197 | 237 | 3.75 | 4.938 | PASS |
| bcn_sitges_night_gameplay_low | low | phone | 146965 | 113 | 3.772 | 5.448 | PASS |
| bcn_sitges_night_grid | high | phone | 204000 | 185 | 1.955 | 4.224 | PASS |
| bcn_sitges_night_grid_low | low | phone | 103373 | 85 | 0.971 | 1.408 | PASS |
| bcn_sitges_night_line25 | high | phone | 108356 | 153 | 1.328 | 1.655 | PASS |
| bcn_sitges_night_line25_low | low | phone | 68727 | 80 | 0.996 | 1.304 | PASS |
| bcn_sitges_night_line50 | high | phone | 54547 | 87 | 1.138 | 1.47 | PASS |
| bcn_sitges_night_line50_low | low | phone | 22799 | 44 | 0.944 | 1.366 | PASS |
| bcn_sitges_night_line75 | high | phone | 141099 | 171 | 1.313 | 1.673 | PASS |
| bcn_sitges_night_line75_low | low | phone | 79434 | 111 | 0.972 | 1.482 | PASS |
| bcn_sitges_night_street | high | phone | 143666 | 150 | 2.032 | 3.412 | PASS |
| bcn_sitges_night_street_low | low | phone | 63382 | 63 | 1.056 | 1.841 | PASS |

## Prioritised defects (worst first)

None over budget.

Visual defects are not detected automatically: look at every contact sheet before scoring (CLAUDE.md, graphics first).

## Contact sheets (real captures of this run)

- `sheet_tracks_low.jpg`
- `sheet_tracks_high.jpg`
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

Cells over budget, missing or on the wrong profile: 0 (of which look pass 0, golden comparison 0). Paste this file into GRAPHICS_BENCHMARK.md with the date and machine.

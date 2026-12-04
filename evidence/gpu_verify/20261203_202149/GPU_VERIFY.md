# GPU verification 20261203_202149 (quick mode)

Commit: `815b4b2f62104b3ff442c8f1c24f9f24b32f96d5` (game/ has uncommitted changes).
Machine: NVIDIA GeForce RTX 5060 Ti (desktop GPU; NOT an iPhone number). Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`.
Car LOD logic gate: PASS.

Budgets: Low 230000 primitives / 230 draws, High 450000 / 500.
Profiles: the budget tables are measured on the phone detail profile (`-- --phone-profile`), the look pass on the desktop detail profile (what a desktop player sees). Each row names its profile and preset; "not confirmed" means the capture left no record of it.

## Chase view 10 s after GO (tod_tracks)

| track | tod | preset | profile | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|---|
| city | day | low | phone | 178444 | 192 | 9.142 | 11.624 | PASS |
| city | night | low | phone | 178860 | 195 | 9.182 | 11.494 | PASS |
| maslak | day | low | phone | 147465 | 161 | 7.759 | 10.447 | PASS |
| maslak | night | low | phone | 145787 | 161 | 8.5 | 11.056 | PASS |
| bogaz | day | low | phone | 208800 | 224 | 8.766 | 11.208 | PASS |
| bogaz | night | low | phone | 209210 | 228 | 8.215 | 10.516 | PASS |
| galata | day | low | phone | 191588 | 209 | 7.051 | 9.0 | PASS |
| galata | night | low | phone | 190368 | 210 | 11.361 | 13.804 | PASS |
| yildirim | day | low | phone | 151070 | 180 | 7.063 | 10.023 | PASS |
| yildirim | night | low | phone | 148890 | 180 | 6.984 | 9.272 | PASS |
| dolapdere | day | low | phone | 144951 | 208 | 10.831 | 12.662 | PASS |
| dolapdere | night | low | phone | 135271 | 197 | 10.325 | 12.554 | PASS |
| taksim | day | low | phone | 147068 | 222 | 7.751 | 9.667 | PASS |
| taksim | night | low | phone | 144448 | 214 | 5.907 | 9.74 | PASS |
| nisantasi | day | low | phone | 129626 | 143 | 4.958 | 7.901 | PASS |
| nisantasi | night | low | phone | 129047 | 147 | 5.97 | 9.596 | PASS |
| city | day | high | phone | 297135 | 341 | 8.6 | 10.626 | PASS |
| city | night | high | phone | 357353 | 390 | 10.433 | 13.113 | PASS |
| maslak | day | high | phone | 223454 | 255 | 8.972 | 11.694 | PASS |
| maslak | night | high | phone | 247498 | 278 | 8.777 | 11.019 | PASS |
| bogaz | day | high | phone | 385157 | 304 | 6.472 | 9.674 | PASS |
| bogaz | night | high | phone | 412786 | 351 | 6.551 | 7.895 | PASS |
| galata | day | high | phone | 390317 | 362 | 6.906 | 11.024 | PASS |
| galata | night | high | phone | 471736 | 423 | 8.561 | 11.49 | FAIL |
| yildirim | day | high | phone | 317908 | 287 | 8.054 | 10.639 | PASS |
| yildirim | night | high | phone | 291974 | 324 | 9.27 | 14.634 | PASS |
| dolapdere | day | high | phone | 322581 | 314 | 10.186 | 12.64 | PASS |
| dolapdere | night | high | phone | 284674 | 347 | 10.484 | 13.127 | PASS |
| taksim | day | high | phone | 299057 | 356 | 5.822 | 7.658 | PASS |
| taksim | night | high | phone | 289660 | 392 | 8.177 | 11.811 | PASS |
| nisantasi | day | high | phone | 285563 | 253 | 7.811 | 10.122 | PASS |
| nisantasi | night | high | phone | 295930 | 332 | 8.724 | 12.116 | PASS |

## Barcelona city pack (barcelona_tracks)

| frame | preset | profile | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|
| bcn_eixample_night_gameplay_low | low | phone | 165661 | 140 | 6.301 | 8.074 | PASS |
| bcn_eixample_night_grid | high | phone | 304963 | 240 | 2.935 | 4.731 | PASS |
| bcn_eixample_night_grid_low | low | phone | 163980 | 139 | 1.424 | 1.867 | PASS |
| bcn_eixample_night_line25 | high | phone | 98885 | 129 | 1.573 | 2.432 | PASS |
| bcn_eixample_night_line25_low | low | phone | 67561 | 85 | 1.231 | 1.725 | PASS |
| bcn_eixample_night_line50 | high | phone | 101892 | 136 | 1.667 | 2.96 | PASS |
| bcn_eixample_night_line50_low | low | phone | 63118 | 60 | 1.116 | 1.67 | PASS |
| bcn_eixample_night_line75 | high | phone | 98224 | 155 | 1.504 | 2.171 | PASS |
| bcn_eixample_night_line75_low | low | phone | 69612 | 101 | 1.157 | 2.828 | PASS |
| bcn_eixample_night_street | high | phone | 187608 | 205 | 1.702 | 2.377 | PASS |
| bcn_eixample_night_street_low | low | phone | 103788 | 116 | 1.226 | 1.888 | PASS |
| bcn_garraf_night_gameplay_low | low | phone | 156893 | 127 | 6.836 | 8.871 | PASS |
| bcn_garraf_night_grid_low | low | phone | 147791 | 111 | 1.361 | 2.043 | PASS |
| bcn_garraf_night_line25_low | low | phone | 68587 | 85 | 1.139 | 1.561 | PASS |
| bcn_garraf_night_line50_low | low | phone | 50151 | 64 | 1.134 | 1.734 | PASS |
| bcn_garraf_night_line75_low | low | phone | 47386 | 69 | 1.206 | 1.684 | PASS |
| bcn_garraf_night_street_low | low | phone | 90868 | 94 | 1.171 | 1.792 | PASS |
| bcn_montjuic_night_gameplay_low | low | phone | 142282 | 127 | 6.279 | 8.559 | PASS |
| bcn_montjuic_night_grid_low | low | phone | 134039 | 94 | 1.48 | 2.031 | PASS |
| bcn_montjuic_night_line25_low | low | phone | 46523 | 43 | 1.116 | 1.75 | PASS |
| bcn_montjuic_night_line50_low | low | phone | 36935 | 45 | 1.059 | 1.488 | PASS |
| bcn_montjuic_night_line75_low | low | phone | 65202 | 77 | 1.159 | 1.88 | PASS |
| bcn_montjuic_night_street_low | low | phone | 67651 | 63 | 1.329 | 2.178 | PASS |
| bcn_sitges_night_gameplay_low | low | phone | 150719 | 114 | 6.411 | 8.423 | PASS |
| bcn_sitges_night_grid_low | low | phone | 106558 | 85 | 1.214 | 1.702 | PASS |
| bcn_sitges_night_line25_low | low | phone | 68727 | 80 | 1.256 | 1.786 | PASS |
| bcn_sitges_night_line50_low | low | phone | 22799 | 44 | 1.215 | 2.243 | PASS |
| bcn_sitges_night_line75_low | low | phone | 79500 | 125 | 1.335 | 2.015 | PASS |
| bcn_sitges_night_street_low | low | phone | 65101 | 63 | 1.204 | 2.097 | PASS |

## Prioritised defects (worst first)

1. galata night high: 471736 primitives / 423 draws (105 % of budget)

Visual defects are not detected automatically: look at every contact sheet before scoring (CLAUDE.md, graphics first).

## Contact sheets (real captures of this run)

- `sheet_tracks_low.jpg`
- `sheet_tracks_high.jpg`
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
- `before_after_bcn_garraf_night_gameplay_low.jpg`
- `before_after_bcn_garraf_night_grid_low.jpg`
- `before_after_bcn_garraf_night_line25_low.jpg`
- `before_after_bcn_garraf_night_line50_low.jpg`
- `before_after_bcn_garraf_night_line75_low.jpg`
- `before_after_bcn_garraf_night_street_low.jpg`
- `before_after_bcn_montjuic_night_gameplay_low.jpg`
- `before_after_bcn_montjuic_night_grid_low.jpg`
- `before_after_bcn_montjuic_night_line25_low.jpg`
- `before_after_bcn_montjuic_night_line50_low.jpg`
- `before_after_bcn_montjuic_night_line75_low.jpg`
- `before_after_bcn_montjuic_night_street_low.jpg`
- `before_after_bcn_sitges_night_gameplay_low.jpg`
- `before_after_bcn_sitges_night_grid_low.jpg`
- `before_after_bcn_sitges_night_line25_low.jpg`
- `before_after_bcn_sitges_night_line50_low.jpg`
- `before_after_bcn_sitges_night_line75_low.jpg`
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

Cells over budget, missing or on the wrong profile: 1 (of which look pass 0, golden comparison 0). Paste this file into GRAPHICS_BENCHMARK.md with the date and machine.

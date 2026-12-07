# GPU verification 20261204_032442 (quick mode)

Commit: `2744107343d1fdb2ef580147a99dc972214a0e5f`.
Machine: NVIDIA GeForce RTX 5060 Ti (desktop GPU; NOT an iPhone number). Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`.
Car LOD logic gate: PASS.

Budgets: Low 230000 primitives / 230 draws, High 450000 / 500.
Profiles: the budget tables are measured on the phone detail profile (`-- --phone-profile`), the look pass on the desktop detail profile (what a desktop player sees). Each row names its profile and preset; "not confirmed" means the capture left no record of it.

## Chase view 10 s after GO (tod_tracks)

| track | tod | preset | profile | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|---|
| city | day | low | phone | 152020 | 192 | 3.416 | 4.493 | PASS |
| city | night | low | phone | 152081 | 186 | 3.512 | 4.446 | PASS |
| maslak | day | low | phone | 127101 | 159 | 3.529 | 14.847 | PASS |
| maslak | night | low | phone | 125083 | 159 | 3.318 | 4.421 | PASS |
| bogaz | day | low | phone | 192573 | 209 | 3.497 | 6.047 | PASS |
| bogaz | night | low | phone | 192863 | 212 | 3.501 | 4.667 | PASS |
| galata | day | low | phone | 183838 | 204 | 3.326 | 4.323 | PASS |
| galata | night | low | phone | 181388 | 204 | 3.583 | 4.506 | PASS |
| yildirim | day | low | phone | 142969 | 182 | 3.386 | 4.355 | PASS |
| yildirim | night | low | phone | 140636 | 181 | 3.454 | 4.672 | PASS |
| dolapdere | day | low | phone | 124342 | 198 | 3.57 | 6.261 | PASS |
| dolapdere | night | low | phone | 120964 | 197 | 3.443 | 4.588 | PASS |
| taksim | day | low | phone | 142325 | 186 | 3.368 | 4.347 | PASS |
| taksim | night | low | phone | 139705 | 185 | 3.71 | 14.273 | PASS |
| nisantasi | day | low | phone | 114811 | 142 | 3.328 | 4.28 | PASS |
| nisantasi | night | low | phone | 113223 | 141 | 3.278 | 4.404 | PASS |
| city | day | high | phone | 292406 | 343 | 3.626 | 4.52 | PASS |
| city | night | high | phone | 297120 | 376 | 3.764 | 4.601 | PASS |
| maslak | day | high | phone | 207668 | 254 | 3.609 | 4.494 | PASS |
| maslak | night | high | phone | 222016 | 276 | 4.087 | 5.334 | PASS |
| bogaz | day | high | phone | 310991 | 293 | 3.674 | 4.63 | PASS |
| bogaz | night | high | phone | 328413 | 332 | 3.838 | 4.997 | PASS |
| galata | day | high | phone | 297935 | 355 | 3.678 | 4.794 | PASS |
| galata | night | high | phone | 371173 | 416 | 3.959 | 5.823 | PASS |
| yildirim | day | high | phone | 337148 | 294 | 3.684 | 4.582 | PASS |
| yildirim | night | high | phone | 268805 | 326 | 3.856 | 4.909 | PASS |
| dolapdere | day | high | phone | 271244 | 298 | 3.989 | 6.075 | PASS |
| dolapdere | night | high | phone | 246501 | 345 | 4.057 | 5.164 | PASS |
| taksim | day | high | phone | 301835 | 328 | 3.764 | 4.655 | PASS |
| taksim | night | high | phone | 286330 | 376 | 4.057 | 6.194 | PASS |
| nisantasi | day | high | phone | 278267 | 245 | 3.66 | 4.584 | PASS |
| nisantasi | night | high | phone | 277104 | 323 | 3.836 | 4.837 | PASS |

## Race start peak, all passes (car_launch, night, 5 rivals)

| track | preset | profile | run | peak primitives | at s | peak draws | verdict |
|---|---|---|---|---|---|---|---|
| city | low | phone | 1 | 171596 | 0.38 | 221 | PASS |
| maslak | low | phone | 1 | 157675 | 0.53 | 214 | PASS |
| bogaz | low | phone | 1 | 228590 | 0.91 | 195 | PASS |
| galata | low | phone | 1 | 187149 | 6.85 | 193 | PASS |
| yildirim | low | phone | 1 | 164028 | 8.53 | 131 | PASS |
| dolapdere | low | phone | 1 | 146671 | 2.26 | 204 | PASS |
| taksim | low | phone | 1 | 168608 | 0.24 | 226 | PASS |
| nisantasi | low | phone | 1 | 138661 | 0.96 | 206 | PASS |
| city | high | phone | 1 | 327267 | 2.18 | 302 | PASS |
| maslak | high | phone | 1 | 291918 | 0.49 | 247 | PASS |
| bogaz | high | phone | 1 | 416139 | 1.46 | 255 | PASS |
| galata | high | phone | 1 | 400410 | 3.86 | 215 | PASS |
| yildirim | high | phone | 1 | 423818 | 8.60 | 204 | PASS |
| dolapdere | high | phone | 1 | 285807 | 2.76 | 265 | PASS |
| taksim | high | phone | 1 | 331659 | 2.73 | 285 | PASS |
| nisantasi | high | phone | 1 | 299551 | 0.26 | 291 | PASS |

## Barcelona city pack (barcelona_tracks)

| frame | preset | profile | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|
| bcn_eixample_night_gameplay | high | phone | 250313 | 268 | 3.215 | 3.721 | PASS |
| bcn_eixample_night_gameplay_low | low | phone | 160147 | 140 | 3.019 | 4.031 | PASS |
| bcn_eixample_night_grid | high | phone | 254169 | 236 | 1.816 | 2.766 | PASS |
| bcn_eixample_night_grid_low | low | phone | 162514 | 139 | 1.033 | 1.384 | PASS |
| bcn_eixample_night_line25 | high | phone | 91231 | 127 | 1.404 | 1.877 | PASS |
| bcn_eixample_night_line25_low | low | phone | 66771 | 82 | 1.031 | 1.384 | PASS |
| bcn_eixample_night_line50 | high | phone | 96164 | 131 | 1.347 | 1.648 | PASS |
| bcn_eixample_night_line50_low | low | phone | 63118 | 60 | 0.974 | 1.346 | PASS |
| bcn_eixample_night_line75 | high | phone | 94488 | 150 | 1.38 | 1.718 | PASS |
| bcn_eixample_night_line75_low | low | phone | 69612 | 101 | 1.014 | 1.534 | PASS |
| bcn_eixample_night_street | high | phone | 176423 | 199 | 1.536 | 1.939 | PASS |
| bcn_eixample_night_street_low | low | phone | 103788 | 116 | 1.022 | 1.419 | PASS |
| bcn_garraf_night_gameplay | high | phone | 277413 | 222 | 3.337 | 3.993 | PASS |
| bcn_garraf_night_gameplay_low | low | phone | 149531 | 121 | 3.166 | 5.017 | PASS |
| bcn_garraf_night_grid | high | phone | 264571 | 195 | 1.605 | 2.495 | PASS |
| bcn_garraf_night_grid_low | low | phone | 144054 | 108 | 0.911 | 1.182 | PASS |
| bcn_garraf_night_line25 | high | phone | 106154 | 124 | 1.186 | 1.55 | PASS |
| bcn_garraf_night_line25_low | low | phone | 65313 | 81 | 0.98 | 1.385 | PASS |
| bcn_garraf_night_line50 | high | phone | 72562 | 124 | 1.206 | 1.646 | PASS |
| bcn_garraf_night_line50_low | low | phone | 50151 | 64 | 0.992 | 1.444 | PASS |
| bcn_garraf_night_line75 | high | phone | 70637 | 139 | 1.309 | 1.699 | PASS |
| bcn_garraf_night_line75_low | low | phone | 47386 | 69 | 0.986 | 1.38 | PASS |
| bcn_garraf_night_street | high | phone | 174935 | 162 | 1.453 | 1.821 | PASS |
| bcn_garraf_night_street_low | low | phone | 88597 | 91 | 0.946 | 1.314 | PASS |
| bcn_montjuic_night_gameplay | high | phone | 246323 | 235 | 3.173 | 3.908 | PASS |
| bcn_montjuic_night_gameplay_low | low | phone | 136917 | 123 | 2.95 | 3.601 | PASS |
| bcn_montjuic_night_grid | high | phone | 216352 | 199 | 1.59 | 2.278 | PASS |
| bcn_montjuic_night_grid_low | low | phone | 132573 | 94 | 0.945 | 1.28 | PASS |
| bcn_montjuic_night_line25 | high | phone | 65607 | 67 | 1.082 | 1.381 | PASS |
| bcn_montjuic_night_line25_low | low | phone | 46523 | 43 | 0.919 | 1.319 | PASS |
| bcn_montjuic_night_line50 | high | phone | 64717 | 103 | 1.091 | 1.474 | PASS |
| bcn_montjuic_night_line50_low | low | phone | 34730 | 43 | 0.911 | 1.364 | PASS |
| bcn_montjuic_night_line75 | high | phone | 89124 | 142 | 1.322 | 1.858 | PASS |
| bcn_montjuic_night_line75_low | low | phone | 62931 | 73 | 0.979 | 1.338 | PASS |
| bcn_montjuic_night_street | high | phone | 123701 | 146 | 1.378 | 1.772 | PASS |
| bcn_montjuic_night_street_low | low | phone | 67651 | 63 | 0.969 | 1.338 | PASS |
| bcn_sitges_night_gameplay | high | phone | 293788 | 237 | 3.266 | 3.886 | PASS |
| bcn_sitges_night_gameplay_low | low | phone | 146824 | 112 | 3.035 | 4.001 | PASS |
| bcn_sitges_night_grid | high | phone | 204000 | 185 | 1.712 | 2.679 | PASS |
| bcn_sitges_night_grid_low | low | phone | 103373 | 85 | 0.996 | 1.455 | PASS |
| bcn_sitges_night_line25 | high | phone | 108356 | 153 | 1.322 | 1.661 | PASS |
| bcn_sitges_night_line25_low | low | phone | 68727 | 80 | 0.992 | 1.423 | PASS |
| bcn_sitges_night_line50 | high | phone | 54547 | 87 | 1.137 | 1.469 | PASS |
| bcn_sitges_night_line50_low | low | phone | 22799 | 44 | 0.923 | 1.368 | PASS |
| bcn_sitges_night_line75 | high | phone | 141099 | 171 | 1.266 | 1.576 | PASS |
| bcn_sitges_night_line75_low | low | phone | 79434 | 111 | 0.923 | 1.252 | PASS |
| bcn_sitges_night_street | high | phone | 143666 | 150 | 1.433 | 1.776 | PASS |
| bcn_sitges_night_street_low | low | phone | 63382 | 63 | 0.978 | 1.275 | PASS |

## Look pass: what a desktop player sees (desktop detail profile, no budget gate)

Numbers are for information; nothing here is held to the iPhone budgets. Look at the frames in `look_<preset>/` and at the golden side-by-sides.

| scenario | frame | preset | profile | 3D scale | MSAA | post AA | aniso | primitives | draws | ms avg | note |
|---|---|---|---|---|---|---|---|---|---|---|---|
| tod_tracks | city_day_medium | medium | desktop | 0.85 | 0 | off | 16 | 337714 | 332 | 3.753 |  |
| tod_tracks | city_night_medium | medium | desktop | 0.85 | 0 | off | 16 | 286858 | 271 | 3.823 |  |
| tod_tracks | maslak_day_medium | medium | desktop | 0.85 | 0 | off | 16 | 251965 | 247 | 3.908 |  |
| tod_tracks | maslak_night_medium | medium | desktop | 0.85 | 0 | off | 16 | 239149 | 212 | 3.766 |  |
| tod_tracks | bogaz_day_medium | medium | desktop | 0.85 | 0 | off | 16 | 349094 | 297 | 4.2 |  |
| tod_tracks | bogaz_night_medium | medium | desktop | 0.85 | 0 | off | 16 | 338062 | 277 | 4.318 |  |
| tod_tracks | galata_day_medium | medium | desktop | 0.85 | 0 | off | 16 | 338614 | 347 | 4.297 |  |
| tod_tracks | galata_night_medium | medium | desktop | 0.85 | 0 | off | 16 | 326113 | 299 | 4.239 |  |
| tod_tracks | yildirim_day_medium | medium | desktop | 0.85 | 0 | off | 16 | 511782 | 360 | 4.521 |  |
| tod_tracks | yildirim_night_medium | medium | desktop | 0.85 | 0 | off | 16 | 344675 | 311 | 3.868 |  |
| tod_tracks | dolapdere_day_medium | medium | desktop | 0.85 | 0 | off | 16 | 377402 | 326 | 3.966 |  |
| tod_tracks | dolapdere_night_medium | medium | desktop | 0.85 | 0 | off | 16 | 293023 | 290 | 4.154 |  |
| tod_tracks | taksim_day_medium | medium | desktop | 0.85 | 0 | off | 16 | 489752 | 412 | 4.463 |  |
| tod_tracks | taksim_night_medium | medium | desktop | 0.85 | 0 | off | 16 | 351502 | 347 | 4.36 |  |
| tod_tracks | nisantasi_day_medium | medium | desktop | 0.85 | 0 | off | 16 | 426855 | 298 | 3.918 |  |
| tod_tracks | nisantasi_night_medium | medium | desktop | 0.85 | 0 | off | 16 | 339203 | 236 | 4.351 |  |
| garage | closeup_wheel | medium | desktop | 1.0 | 4 | off | 16 | 148593 | 215 | 1.781 |  |
| garage | front | medium | desktop | 1.0 | 4 | off | 16 | 136712 | 233 | 1.34 |  |
| garage | overview | medium | desktop | 1.0 | 4 | off | 16 | 137084 | 237 | 1.498 |  |
| garage | overview_2556x1179 | medium | desktop | 1.0 | 4 | off | 16 | 150387 | 205 | 1.939 |  |
| garage | paint_tab | medium | desktop | 1.0 | 4 | off | 16 | 137084 | 237 | 1.501 |  |
| garage | rear34 | medium | desktop | 1.0 | 4 | off | 16 | 136136 | 221 | 1.314 |  |
| garage | rims_tab | medium | desktop | 1.0 | 4 | off | 16 | 136308 | 232 | 1.444 |  |
| garage | upgrades_tab | medium | desktop | 1.0 | 4 | off | 16 | 139130 | 254 | 1.444 |  |
| tod_tracks | city_day | high | desktop | 1.0 | 2 | off | 16 | 341520 | 350 | 3.755 |  |
| tod_tracks | city_night | high | desktop | 1.0 | 2 | off | 16 | 359891 | 394 | 4.023 |  |
| tod_tracks | maslak_day | high | desktop | 1.0 | 2 | off | 16 | 255163 | 260 | 3.732 |  |
| tod_tracks | maslak_night | high | desktop | 1.0 | 2 | off | 16 | 277746 | 286 | 3.975 |  |
| tod_tracks | bogaz_day | high | desktop | 1.0 | 2 | off | 16 | 350498 | 298 | 3.843 |  |
| tod_tracks | bogaz_night | high | desktop | 1.0 | 2 | off | 16 | 373192 | 345 | 4.111 |  |
| tod_tracks | galata_day | high | desktop | 1.0 | 2 | off | 16 | 340902 | 360 | 3.845 |  |
| tod_tracks | galata_night | high | desktop | 1.0 | 2 | off | 16 | 415440 | 427 | 4.075 |  |
| tod_tracks | yildirim_day | high | desktop | 1.0 | 2 | off | 16 | 513388 | 360 | 3.945 |  |
| tod_tracks | yildirim_night | high | desktop | 1.0 | 2 | off | 16 | 404398 | 386 | 4.199 |  |
| tod_tracks | dolapdere_day | high | desktop | 1.0 | 2 | off | 16 | 380488 | 341 | 4.044 |  |
| tod_tracks | dolapdere_night | high | desktop | 1.0 | 2 | off | 16 | 337766 | 386 | 4.266 |  |
| tod_tracks | taksim_day | high | desktop | 1.0 | 2 | off | 16 | 491216 | 416 | 4.186 |  |
| tod_tracks | taksim_night | high | desktop | 1.0 | 2 | off | 16 | 409913 | 454 | 4.36 |  |
| tod_tracks | nisantasi_day | high | desktop | 1.0 | 2 | off | 16 | 428095 | 300 | 3.873 |  |
| tod_tracks | nisantasi_night | high | desktop | 1.0 | 2 | off | 16 | 396969 | 353 | 4.045 |  |
| garage | closeup_wheel | high | desktop | 1.0 | 4 | off | 16 | 148593 | 215 | 1.804 |  |
| garage | front | high | desktop | 1.0 | 4 | off | 16 | 136712 | 233 | 1.355 |  |
| garage | overview | high | desktop | 1.0 | 4 | off | 16 | 137084 | 237 | 1.519 |  |
| garage | overview_2556x1179 | high | desktop | 1.0 | 4 | off | 16 | 150387 | 205 | 1.955 |  |
| garage | paint_tab | high | desktop | 1.0 | 4 | off | 16 | 137084 | 237 | 1.516 |  |
| garage | rear34 | high | desktop | 1.0 | 4 | off | 16 | 136136 | 221 | 1.387 |  |
| garage | rims_tab | high | desktop | 1.0 | 4 | off | 16 | 136308 | 232 | 1.467 |  |
| garage | upgrades_tab | high | desktop | 1.0 | 4 | off | 16 | 139130 | 254 | 1.466 |  |

## Golden frame comparison (tripwires; the picture decides)

Side-by-sides (golden left, this run right) and `golden_report.json` are in each folder. Rules: docs/quality/GOLDEN_FRAMES.md.

| preset | profile | ok | range broken | candidate missing | unlit | golden unavailable | folder | ranges |
|---|---|---|---|---|---|---|---|---|
| medium | desktop | 1 | 8 | 2 | 0 | 0 | `golden_medium/` | provisional |
| high | desktop | 1 | 8 | 2 | 0 | 0 | `golden_high/` | provisional |

While the manifest's ranges are provisional this table does not count as a failure; once re-baselined, a broken range, an unlit candidate, an unverifiable golden or a missing report does. "candidate missing" is a golden frame this run did not capture (quick mode has no sunset): look at the look table for captures that were asked for and are missing.

## Prioritised defects (worst first)

None over budget.

Visual defects are not detected automatically: look at every contact sheet before scoring (CLAUDE.md, graphics first).

## Contact sheets (real captures of this run)

- `sheet_tracks_low.jpg`
- `sheet_garage_low.jpg`
- `sheet_tracks_high.jpg`
- `sheet_garage_high.jpg`
- `sheet_look_tracks_medium.jpg`
- `sheet_look_garage_medium.jpg`
- `sheet_look_tracks_high.jpg`
- `sheet_look_garage_high.jpg`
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

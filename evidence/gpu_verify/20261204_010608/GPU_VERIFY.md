# GPU verification 20261204_010608 (quick mode)

Commit: `7fe6ef0c834fcc0f565a03c70644d73bd9195049`.
Machine: NVIDIA GeForce RTX 5060 Ti (desktop GPU; NOT an iPhone number). Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`.
Car LOD logic gate: PASS.

Budgets: Low 230000 primitives / 230 draws, High 450000 / 500.
Profiles: the budget tables are measured on the phone detail profile (`-- --phone-profile`), the look pass on the desktop detail profile (what a desktop player sees). Each row names its profile and preset; "not confirmed" means the capture left no record of it.

## Chase view 10 s after GO (tod_tracks)

| track | tod | preset | profile | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|---|
| city | day | low | phone | 169745 | 185 | 3.545 | 4.522 | PASS |
| city | night | low | phone | 150871 | 182 | 3.398 | 4.287 | PASS |
| maslak | day | low | phone | 129749 | 159 | 3.296 | 4.254 | PASS |
| maslak | night | low | phone | 127731 | 159 | 3.458 | 5.878 | PASS |
| bogaz | day | low | phone | 191931 | 210 | 3.413 | 4.312 | PASS |
| bogaz | night | low | phone | 192371 | 214 | 3.705 | 5.329 | PASS |
| galata | day | low | phone | 185780 | 203 | 3.457 | 4.471 | PASS |
| galata | night | low | phone | 184496 | 203 | 3.392 | 4.389 | PASS |
| yildirim | day | low | phone | 143529 | 181 | 3.329 | 4.522 | PASS |
| yildirim | night | low | phone | 141333 | 180 | 3.424 | 4.624 | PASS |
| dolapdere | day | low | phone | 128722 | 197 | 3.385 | 4.722 | PASS |
| dolapdere | night | low | phone | 125344 | 196 | 3.481 | 4.541 | PASS |
| taksim | day | low | phone | 143193 | 185 | 3.45 | 5.017 | PASS |
| taksim | night | low | phone | 140573 | 184 | 3.417 | 4.156 | PASS |
| nisantasi | day | low | phone | 116892 | 140 | 3.254 | 4.23 | PASS |
| nisantasi | night | low | phone | 115304 | 138 | 3.262 | 4.25 | PASS |
| city | day | high | phone | 291222 | 341 | 3.706 | 4.546 | PASS |
| city | night | high | phone | 296642 | 373 | 3.829 | 5.187 | PASS |
| maslak | day | high | phone | 207763 | 254 | 3.65 | 4.687 | PASS |
| maslak | night | high | phone | 223797 | 274 | 3.677 | 4.514 | PASS |
| bogaz | day | high | phone | 311199 | 294 | 3.733 | 6.329 | PASS |
| bogaz | night | high | phone | 332674 | 338 | 3.866 | 4.802 | PASS |
| galata | day | high | phone | 320258 | 356 | 3.761 | 5.239 | PASS |
| galata | night | high | phone | 371868 | 415 | 4.725 | 25.663 | PASS |
| yildirim | day | high | phone | 358176 | 292 | 3.658 | 4.728 | PASS |
| yildirim | night | high | phone | 307363 | 356 | 3.863 | 4.856 | PASS |
| dolapdere | day | high | phone | 271128 | 295 | 3.857 | 4.99 | PASS |
| dolapdere | night | high | phone | 246125 | 339 | 4.003 | 5.274 | PASS |
| taksim | day | high | phone | 301988 | 324 | 3.91 | 6.078 | PASS |
| taksim | night | high | phone | 286852 | 371 | 4.115 | 5.287 | PASS |
| nisantasi | day | high | phone | 279859 | 247 | 3.667 | 4.54 | PASS |
| nisantasi | night | high | phone | 278544 | 324 | 3.898 | 5.059 | PASS |

## Race start peak, all passes (car_launch, night, 5 rivals)

| track | preset | profile | run | peak primitives | at s | peak draws | verdict |
|---|---|---|---|---|---|---|---|
| city | low | phone | 1 | 171606 | 0.18 | 219 | PASS |
| maslak | low | phone | 1 | 157369 | 0.58 | 211 | PASS |
| bogaz | low | phone | 1 | 228606 | 1.13 | 194 | PASS |
| galata | low | phone | 1 | 186470 | 8.38 | 176 | PASS |
| yildirim | low | phone | 1 | 164452 | 8.74 | 127 | PASS |
| dolapdere | low | phone | 1 | 133205 | 6.60 | 209 | PASS |
| taksim | low | phone | 1 | 168622 | 0.25 | 224 | PASS |
| nisantasi | low | phone | 1 | 138665 | 1.00 | 204 | PASS |
| city | high | phone | 1 | 326849 | 2.41 | 294 | PASS |
| maslak | high | phone | 1 | 291312 | 0.80 | 243 | PASS |
| bogaz | high | phone | 1 | 416414 | 1.56 | 258 | PASS |
| galata | high | phone | 1 | 421226 | 5.63 | 257 | PASS |
| yildirim | high | phone | 1 | 398027 | 8.54 | 197 | PASS |
| dolapdere | high | phone | 1 | 283047 | 2.81 | 258 | PASS |
| taksim | high | phone | 1 | 330361 | 3.29 | 282 | PASS |
| nisantasi | high | phone | 1 | 299565 | 0.23 | 289 | PASS |

## Barcelona city pack (barcelona_tracks)

| frame | preset | profile | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|
| bcn_eixample_night_gameplay | high | phone | 255991 | 268 | 3.294 | 4.343 | PASS |
| bcn_eixample_night_gameplay_low | low | phone | 160163 | 139 | 3.064 | 5.341 | PASS |
| bcn_eixample_night_grid | high | phone | 254169 | 236 | 1.704 | 2.522 | PASS |
| bcn_eixample_night_grid_low | low | phone | 162514 | 139 | 1.012 | 1.362 | PASS |
| bcn_eixample_night_line25 | high | phone | 91231 | 127 | 1.399 | 1.698 | PASS |
| bcn_eixample_night_line25_low | low | phone | 66771 | 82 | 0.957 | 1.28 | PASS |
| bcn_eixample_night_line50 | high | phone | 96164 | 131 | 1.346 | 1.683 | PASS |
| bcn_eixample_night_line50_low | low | phone | 63118 | 60 | 0.975 | 1.287 | PASS |
| bcn_eixample_night_line75 | high | phone | 94488 | 150 | 1.378 | 1.696 | PASS |
| bcn_eixample_night_line75_low | low | phone | 69612 | 101 | 1.018 | 1.352 | PASS |
| bcn_eixample_night_street | high | phone | 176423 | 199 | 1.539 | 1.935 | PASS |
| bcn_eixample_night_street_low | low | phone | 103788 | 116 | 1.03 | 1.415 | PASS |
| bcn_garraf_night_gameplay | high | phone | 275767 | 222 | 3.427 | 4.149 | PASS |
| bcn_garraf_night_gameplay_low | low | phone | 147383 | 122 | 3.121 | 3.847 | PASS |
| bcn_garraf_night_grid | high | phone | 264571 | 195 | 1.608 | 2.622 | PASS |
| bcn_garraf_night_grid_low | low | phone | 144054 | 108 | 0.962 | 1.312 | PASS |
| bcn_garraf_night_line25 | high | phone | 106154 | 124 | 1.19 | 1.67 | PASS |
| bcn_garraf_night_line25_low | low | phone | 65313 | 81 | 0.976 | 1.328 | PASS |
| bcn_garraf_night_line50 | high | phone | 72562 | 124 | 1.211 | 1.706 | PASS |
| bcn_garraf_night_line50_low | low | phone | 50151 | 64 | 1.011 | 1.379 | PASS |
| bcn_garraf_night_line75 | high | phone | 70637 | 139 | 1.303 | 1.651 | PASS |
| bcn_garraf_night_line75_low | low | phone | 47386 | 69 | 0.987 | 1.33 | PASS |
| bcn_garraf_night_street | high | phone | 174935 | 162 | 1.456 | 1.836 | PASS |
| bcn_garraf_night_street_low | low | phone | 88597 | 91 | 0.931 | 1.456 | PASS |
| bcn_montjuic_night_gameplay | high | phone | 245588 | 235 | 3.259 | 4.143 | PASS |
| bcn_montjuic_night_gameplay_low | low | phone | 136935 | 123 | 2.975 | 3.843 | PASS |
| bcn_montjuic_night_grid | high | phone | 216352 | 199 | 1.69 | 2.679 | PASS |
| bcn_montjuic_night_grid_low | low | phone | 132573 | 94 | 1.001 | 1.472 | PASS |
| bcn_montjuic_night_line25 | high | phone | 65607 | 67 | 1.091 | 1.551 | PASS |
| bcn_montjuic_night_line25_low | low | phone | 46523 | 43 | 0.937 | 1.215 | PASS |
| bcn_montjuic_night_line50 | high | phone | 64717 | 103 | 1.109 | 1.505 | PASS |
| bcn_montjuic_night_line50_low | low | phone | 34730 | 43 | 0.92 | 1.337 | PASS |
| bcn_montjuic_night_line75 | high | phone | 89124 | 142 | 1.268 | 1.622 | PASS |
| bcn_montjuic_night_line75_low | low | phone | 62931 | 73 | 0.971 | 1.298 | PASS |
| bcn_montjuic_night_street | high | phone | 123701 | 146 | 1.376 | 1.699 | PASS |
| bcn_montjuic_night_street_low | low | phone | 67651 | 63 | 0.978 | 1.388 | PASS |
| bcn_sitges_night_gameplay | high | phone | 317099 | 236 | 3.614 | 5.995 | PASS |
| bcn_sitges_night_gameplay_low | low | phone | 146895 | 112 | 2.945 | 3.58 | PASS |
| bcn_sitges_night_grid | high | phone | 204000 | 185 | 1.662 | 2.893 | PASS |
| bcn_sitges_night_grid_low | low | phone | 103373 | 85 | 0.957 | 1.258 | PASS |
| bcn_sitges_night_line25 | high | phone | 108356 | 153 | 1.326 | 1.653 | PASS |
| bcn_sitges_night_line25_low | low | phone | 68727 | 80 | 0.999 | 1.277 | PASS |
| bcn_sitges_night_line50 | high | phone | 54547 | 87 | 1.136 | 1.546 | PASS |
| bcn_sitges_night_line50_low | low | phone | 22799 | 44 | 0.934 | 1.314 | PASS |
| bcn_sitges_night_line75 | high | phone | 141099 | 171 | 1.259 | 1.554 | PASS |
| bcn_sitges_night_line75_low | low | phone | 79434 | 111 | 0.921 | 1.191 | PASS |
| bcn_sitges_night_street | high | phone | 143666 | 150 | 1.424 | 1.792 | PASS |
| bcn_sitges_night_street_low | low | phone | 63382 | 63 | 1.011 | 1.48 | PASS |

## Look pass: what a desktop player sees (desktop detail profile, no budget gate)

Numbers are for information; nothing here is held to the iPhone budgets. Look at the frames in `look_<preset>/` and at the golden side-by-sides.

| scenario | frame | preset | profile | 3D scale | MSAA | post AA | aniso | primitives | draws | ms avg | note |
|---|---|---|---|---|---|---|---|---|---|---|---|
| tod_tracks | city_day_medium | medium | desktop | 0.85 | 0 | off | 16 | 337000 | 329 | 3.679 |  |
| tod_tracks | city_night_medium | medium | desktop | 0.85 | 0 | off | 16 | 285385 | 267 | 3.864 |  |
| tod_tracks | maslak_day_medium | medium | desktop | 0.85 | 0 | off | 16 | 253168 | 245 | 3.627 |  |
| tod_tracks | maslak_night_medium | medium | desktop | 0.85 | 0 | off | 16 | 237628 | 196 | 3.774 |  |
| tod_tracks | bogaz_day_medium | medium | desktop | 0.85 | 0 | off | 16 | 367050 | 304 | 3.957 |  |
| tod_tracks | bogaz_night_medium | medium | desktop | 0.85 | 0 | off | 16 | 337872 | 275 | 3.894 |  |
| tod_tracks | galata_day_medium | medium | desktop | 0.85 | 0 | off | 16 | 339716 | 347 | 3.71 |  |
| tod_tracks | galata_night_medium | medium | desktop | 0.85 | 0 | off | 16 | 326845 | 300 | 4.146 |  |
| tod_tracks | yildirim_day_medium | medium | desktop | 0.85 | 0 | off | 16 | 511591 | 359 | 3.911 |  |
| tod_tracks | yildirim_night_medium | medium | desktop | 0.85 | 0 | off | 16 | 337045 | 302 | 3.917 |  |
| tod_tracks | dolapdere_day_medium | medium | desktop | 0.85 | 0 | off | 16 | 376641 | 318 | 3.991 |  |
| tod_tracks | dolapdere_night_medium | medium | desktop | 0.85 | 0 | off | 16 | 292819 | 286 | 3.962 |  |
| tod_tracks | taksim_day_medium | medium | desktop | 0.85 | 0 | off | 16 | 490694 | 404 | 4.059 |  |
| tod_tracks | taksim_night_medium | medium | desktop | 0.85 | 0 | off | 16 | 354306 | 343 | 4.279 |  |
| tod_tracks | nisantasi_day_medium | medium | desktop | 0.85 | 0 | off | 16 | 427023 | 301 | 4.502 |  |
| tod_tracks | nisantasi_night_medium | medium | desktop | 0.85 | 0 | off | 16 | 340705 | 241 | 4.342 |  |
| garage | closeup_wheel | medium | desktop | 1.0 | 4 | off | 16 | 149825 | 208 | 1.852 |  |
| garage | front | medium | desktop | 1.0 | 4 | off | 16 | 136744 | 235 | 1.345 |  |
| garage | overview | medium | desktop | 1.0 | 4 | off | 16 | 137068 | 238 | 1.443 |  |
| garage | overview_2556x1179 | medium | desktop | 1.0 | 4 | off | 16 | 150385 | 204 | 1.957 |  |
| garage | paint_tab | medium | desktop | 1.0 | 4 | off | 16 | 137068 | 238 | 1.493 |  |
| garage | rear34 | medium | desktop | 1.0 | 4 | off | 16 | 136028 | 218 | 1.316 |  |
| garage | rims_tab | medium | desktop | 1.0 | 4 | off | 16 | 136292 | 233 | 1.439 |  |
| garage | upgrades_tab | medium | desktop | 1.0 | 4 | off | 16 | 139114 | 255 | 1.439 |  |
| tod_tracks | city_day | high | desktop | 1.0 | 2 | off | 16 | 339578 | 347 | 3.816 |  |
| tod_tracks | city_night | high | desktop | 1.0 | 2 | off | 16 | 364829 | 391 | 4.026 |  |
| tod_tracks | maslak_day | high | desktop | 1.0 | 2 | off | 16 | 256476 | 260 | 3.808 |  |
| tod_tracks | maslak_night | high | desktop | 1.0 | 2 | off | 16 | 279290 | 286 | 3.885 |  |
| tod_tracks | bogaz_day | high | desktop | 1.0 | 2 | off | 16 | 368655 | 303 | 4.126 |  |
| tod_tracks | bogaz_night | high | desktop | 1.0 | 2 | off | 16 | 373058 | 344 | 4.112 |  |
| tod_tracks | galata_day | high | desktop | 1.0 | 2 | off | 16 | 342268 | 359 | 3.859 |  |
| tod_tracks | galata_night | high | desktop | 1.0 | 2 | off | 16 | 416427 | 424 | 4.136 |  |
| tod_tracks | yildirim_day | high | desktop | 1.0 | 2 | off | 16 | 513382 | 360 | 3.888 |  |
| tod_tracks | yildirim_night | high | desktop | 1.0 | 2 | off | 16 | 405664 | 409 | 4.165 |  |
| tod_tracks | dolapdere_day | high | desktop | 1.0 | 2 | off | 16 | 379651 | 336 | 4.048 |  |
| tod_tracks | dolapdere_night | high | desktop | 1.0 | 2 | off | 16 | 337460 | 381 | 4.348 |  |
| tod_tracks | taksim_day | high | desktop | 1.0 | 2 | off | 16 | 486676 | 408 | 4.243 |  |
| tod_tracks | taksim_night | high | desktop | 1.0 | 2 | off | 16 | 417770 | 448 | 4.435 |  |
| tod_tracks | nisantasi_day | high | desktop | 1.0 | 2 | off | 16 | 428808 | 303 | 4.152 |  |
| tod_tracks | nisantasi_night | high | desktop | 1.0 | 2 | off | 16 | 396825 | 355 | 4.117 |  |
| garage | closeup_wheel | high | desktop | 1.0 | 4 | off | 16 | 149825 | 208 | 1.872 |  |
| garage | front | high | desktop | 1.0 | 4 | off | 16 | 136744 | 235 | 1.37 |  |
| garage | overview | high | desktop | 1.0 | 4 | off | 16 | 137068 | 238 | 1.464 |  |
| garage | overview_2556x1179 | high | desktop | 1.0 | 4 | off | 16 | 150385 | 204 | 1.959 |  |
| garage | paint_tab | high | desktop | 1.0 | 4 | off | 16 | 137068 | 238 | 1.516 |  |
| garage | rear34 | high | desktop | 1.0 | 4 | off | 16 | 136028 | 218 | 1.335 |  |
| garage | rims_tab | high | desktop | 1.0 | 4 | off | 16 | 136292 | 233 | 1.463 |  |
| garage | upgrades_tab | high | desktop | 1.0 | 4 | off | 16 | 139114 | 255 | 1.466 |  |

## Golden frame comparison (tripwires; the picture decides)

Side-by-sides (golden left, this run right) and `golden_report.json` are in each folder. Rules: docs/quality/GOLDEN_FRAMES.md.

| preset | profile | ok | range broken | candidate missing | unlit | golden unavailable | folder | ranges |
|---|---|---|---|---|---|---|---|---|
| medium | desktop | 1 | 8 | 2 | 0 | 0 | `golden_medium/` | provisional |
| high | desktop | 2 | 7 | 2 | 0 | 0 | `golden_high/` | provisional |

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

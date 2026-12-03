# GPU verification 20261203_191912 (quick mode)

Commit: `ad6a026c14fe0d03758545126fd0881bd65ace8b` (game/ has uncommitted changes).
Machine: NVIDIA GeForce RTX 5060 Ti (desktop GPU; NOT an iPhone number). Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`.
Car LOD logic gate: PASS.

Budgets: Low 230000 primitives / 230 draws, High 450000 / 500.
Profiles: the budget tables are measured on the phone detail profile (`-- --phone-profile`), the look pass on the desktop detail profile (what a desktop player sees). Each row names its profile and preset; "not confirmed" means the capture left no record of it.

## Chase view 10 s after GO (tod_tracks)

| track | tod | preset | profile | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|---|
| city | day | low | phone | 180486 | 184 | 7.64 | 9.425 | PASS |
| city | night | low | phone | 178532 | 185 | 8.001 | 10.623 | PASS |
| maslak | day | low | phone | 147465 | 161 | 5.621 | 8.259 | PASS |
| maslak | night | low | phone | 145787 | 161 | 7.443 | 9.686 | PASS |
| bogaz | day | low | phone | 214264 | 224 | 6.858 | 26.1 | PASS |
| bogaz | night | low | phone | 209210 | 228 | 7.688 | 9.982 | PASS |
| galata | day | low | phone | 191584 | 209 | 5.799 | 8.211 | PASS |
| galata | night | low | phone | 190294 | 211 | 7.579 | 10.487 | PASS |
| yildirim | day | low | phone | 151110 | 181 | 5.516 | 7.446 | PASS |
| yildirim | night | low | phone | 148840 | 179 | 4.985 | 7.658 | PASS |
| dolapdere | day | low | phone | 144820 | 204 | 6.033 | 7.826 | PASS |
| dolapdere | night | low | phone | 141573 | 207 | 8.195 | 10.638 | PASS |
| taksim | day | low | phone | 147068 | 221 | 7.307 | 9.994 | PASS |
| taksim | night | low | phone | 144448 | 214 | 7.327 | 10.314 | PASS |
| nisantasi | day | low | phone | 130582 | 151 | 6.315 | 8.89 | PASS |
| nisantasi | night | low | phone | 128994 | 150 | 6.001 | 8.173 | PASS |
| city | day | high | phone | 297135 | 340 | 5.919 | 7.14 | PASS |
| city | night | high | phone | 354207 | 387 | 10.426 | 17.365 | PASS |
| maslak | day | high | phone | 223454 | 255 | 6.306 | 7.443 | PASS |
| maslak | night | high | phone | 247506 | 279 | 9.854 | 12.799 | PASS |
| bogaz | day | high | phone | 385554 | 305 | 6.72 | 10.913 | PASS |
| bogaz | night | high | phone | 412376 | 350 | 6.804 | 8.499 | PASS |
| galata | day | high | phone | 334429 | 362 | 5.693 | 7.866 | PASS |
| galata | night | high | phone | 470992 | 423 | 7.276 | 9.368 | FAIL |
| yildirim | day | high | phone | 321684 | 289 | 6.992 | 15.008 | PASS |
| yildirim | night | high | phone | 303374 | 341 | 7.97 | 12.112 | PASS |
| dolapdere | day | high | phone | 322521 | 313 | 6.888 | 8.266 | PASS |
| dolapdere | night | high | phone | 283362 | 346 | 9.84 | 12.442 | PASS |
| taksim | day | high | phone | 291874 | 357 | 10.724 | 13.24 | PASS |
| taksim | night | high | phone | 296713 | 396 | 8.493 | 12.322 | PASS |
| nisantasi | day | high | phone | 287954 | 251 | 7.981 | 10.816 | PASS |
| nisantasi | night | high | phone | 295700 | 329 | 9.672 | 14.22 | PASS |

## Race start peak, all passes (car_launch, night, 5 rivals)

| track | preset | profile | run | peak primitives | at s | peak draws | verdict |
|---|---|---|---|---|---|---|---|
| city | low | phone | 1 | 182930 | 0.56 | 220 | PASS |
| maslak | low | phone | 1 | 173093 | 1.03 | 194 | PASS |
| bogaz | low | phone | 1 | 254063 | 1.56 | 285 | FAIL |
| galata | low | phone | 1 | 192181 | 5.56 | 175 | PASS |
| yildirim | low | phone | 1 | 169308 | 8.25 | 133 | PASS |
| dolapdere | low | phone | 1 | 145989 | 8.60 | 193 | PASS |
| taksim | low | phone | 1 | 172933 | 0.76 | 279 | FAIL |
| nisantasi | low | phone | 1 | 148593 | 1.01 | 212 | PASS |
| city | high | phone | 1 | 389388 | 2.04 | 300 | PASS |
| maslak | high | phone | 1 | 358111 | 1.56 | 234 | PASS |
| bogaz | high | phone | 1 | 518261 | 1.54 | 341 | FAIL |
| galata | high | phone | 1 | 463360 | 5.66 | 263 | FAIL |
| yildirim | high | phone | 1 | 468585 | 8.67 | 200 | FAIL |
| dolapdere | high | phone | 1 | 342575 | 1.53 | 277 | PASS |
| taksim | high | phone | 1 | 373751 | 0.83 | 341 | PASS |
| nisantasi | high | phone | 1 | 360040 | 0.53 | 301 | PASS |

## Barcelona city pack (barcelona_tracks)

| frame | preset | profile | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|
| bcn_eixample_night_gameplay | high | phone | 273807 | 271 | 6.872 | 10.286 | PASS |
| bcn_eixample_night_gameplay_low | low | phone | 165887 | 141 | 5.644 | 7.973 | PASS |
| bcn_eixample_night_grid | high | phone | 304963 | 240 | 2.635 | 5.463 | PASS |
| bcn_eixample_night_grid_low | low | phone | 163980 | 139 | 1.299 | 2.28 | PASS |
| bcn_eixample_night_line25 | high | phone | 98885 | 129 | 1.616 | 2.227 | PASS |
| bcn_eixample_night_line25_low | low | phone | 67561 | 85 | 1.141 | 1.839 | PASS |
| bcn_eixample_night_line50 | high | phone | 101892 | 136 | 1.543 | 3.261 | PASS |
| bcn_eixample_night_line50_low | low | phone | 63118 | 60 | 1.142 | 1.744 | PASS |
| bcn_eixample_night_line75 | high | phone | 98224 | 155 | 1.526 | 2.32 | PASS |
| bcn_eixample_night_line75_low | low | phone | 69612 | 101 | 1.517 | 3.48 | PASS |
| bcn_eixample_night_street | high | phone | 187608 | 205 | 1.859 | 3.506 | PASS |
| bcn_eixample_night_street_low | low | phone | 103788 | 116 | 1.491 | 2.792 | PASS |
| bcn_garraf_night_gameplay | high | phone | 319942 | 229 | 6.071 | 8.703 | PASS |
| bcn_garraf_night_gameplay_low | low | phone | 157509 | 127 | 6.057 | 9.785 | PASS |
| bcn_garraf_night_grid | high | phone | 319947 | 197 | 2.302 | 5.405 | PASS |
| bcn_garraf_night_grid_low | low | phone | 148527 | 111 | 1.394 | 2.219 | PASS |
| bcn_garraf_night_line25 | high | phone | 120570 | 144 | 1.335 | 1.803 | PASS |
| bcn_garraf_night_line25_low | low | phone | 70411 | 91 | 1.114 | 1.658 | PASS |
| bcn_garraf_night_line50 | high | phone | 72707 | 127 | 1.584 | 2.183 | PASS |
| bcn_garraf_night_line50_low | low | phone | 50151 | 64 | 1.122 | 1.586 | PASS |
| bcn_garraf_night_line75 | high | phone | 75269 | 140 | 2.157 | 3.841 | PASS |
| bcn_garraf_night_line75_low | low | phone | 47386 | 69 | 1.188 | 1.672 | PASS |
| bcn_garraf_night_street | high | phone | 188940 | 163 | 1.847 | 3.193 | PASS |
| bcn_garraf_night_street_low | low | phone | 91604 | 94 | 1.511 | 2.954 | PASS |
| bcn_montjuic_night_gameplay | high | phone | 264364 | 239 | 8.539 | 11.68 | PASS |
| bcn_montjuic_night_gameplay_low | low | phone | 142936 | 129 | 5.883 | 8.559 | PASS |
| bcn_montjuic_night_grid | high | phone | 260471 | 207 | 3.324 | 7.101 | PASS |
| bcn_montjuic_night_grid_low | low | phone | 134134 | 95 | 1.312 | 2.04 | PASS |
| bcn_montjuic_night_line25 | high | phone | 73023 | 70 | 1.608 | 2.966 | PASS |
| bcn_montjuic_night_line25_low | low | phone | 46963 | 44 | 1.216 | 1.874 | PASS |
| bcn_montjuic_night_line50 | high | phone | 64239 | 102 | 1.607 | 2.555 | PASS |
| bcn_montjuic_night_line50_low | low | phone | 36935 | 45 | 1.164 | 1.579 | PASS |
| bcn_montjuic_night_line75 | high | phone | 98065 | 148 | 1.769 | 2.984 | PASS |
| bcn_montjuic_night_line75_low | low | phone | 65202 | 77 | 1.26 | 1.758 | PASS |
| bcn_montjuic_night_street | high | phone | 135779 | 158 | 1.716 | 2.645 | PASS |
| bcn_montjuic_night_street_low | low | phone | 68251 | 65 | 1.192 | 1.776 | PASS |
| bcn_sitges_night_gameplay | high | phone | 377889 | 247 | 6.323 | 9.625 | PASS |
| bcn_sitges_night_gameplay_low | low | phone | 150719 | 114 | 6.574 | 9.514 | PASS |
| bcn_sitges_night_grid | high | phone | 247577 | 189 | 1.817 | 3.28 | PASS |
| bcn_sitges_night_grid_low | low | phone | 106558 | 85 | 2.65 | 4.094 | PASS |
| bcn_sitges_night_line25 | high | phone | 108356 | 153 | 1.951 | 3.788 | PASS |
| bcn_sitges_night_line25_low | low | phone | 68727 | 80 | 1.835 | 2.527 | PASS |
| bcn_sitges_night_line50 | high | phone | 52333 | 88 | 1.222 | 1.658 | PASS |
| bcn_sitges_night_line50_low | low | phone | 22799 | 44 | 1.171 | 1.837 | PASS |
| bcn_sitges_night_line75 | high | phone | 156589 | 183 | 1.376 | 2.395 | PASS |
| bcn_sitges_night_line75_low | low | phone | 79500 | 125 | 1.094 | 1.876 | PASS |
| bcn_sitges_night_street | high | phone | 152638 | 152 | 2.723 | 5.988 | PASS |
| bcn_sitges_night_street_low | low | phone | 65101 | 63 | 1.693 | 2.414 | PASS |

## Look pass: what a desktop player sees (desktop detail profile, no budget gate)

Numbers are for information; nothing here is held to the iPhone budgets. Look at the frames in `look_<preset>/` and at the golden side-by-sides.

| scenario | frame | preset | profile | 3D scale | MSAA | post AA | aniso | primitives | draws | ms avg | note |
|---|---|---|---|---|---|---|---|---|---|---|---|
| tod_tracks | city_day_medium | medium | desktop | 0.85 | 0 | off | 16 | 361410 | 337 | 9.337 |  |
| tod_tracks | city_night_medium | medium | desktop | 0.85 | 0 | off | 16 | 290245 | 266 | 6.046 |  |
| tod_tracks | maslak_day_medium | medium | desktop | 0.85 | 0 | off | 16 | 269733 | 253 | 8.003 |  |
| tod_tracks | maslak_night_medium | medium | desktop | 0.85 | 0 | off | 16 | 254075 | 217 | 9.491 |  |
| tod_tracks | bogaz_day_medium | medium | desktop | 0.85 | 0 | off | 16 | 437703 | 312 | 10.833 |  |
| tod_tracks | bogaz_night_medium | medium | desktop | 0.85 | 0 | off | 16 | 420863 | 285 | 10.813 |  |
| tod_tracks | galata_day_medium | medium | desktop | 0.85 | 0 | off | 16 | 408034 | 360 | 9.728 |  |
| tod_tracks | galata_night_medium | medium | desktop | 0.85 | 0 | off | 16 | 338046 | 309 | 7.262 |  |
| tod_tracks | yildirim_day_medium | medium | desktop | 0.85 | 0 | off | 16 | 506486 | 354 | 10.354 |  |
| tod_tracks | yildirim_night_medium | medium | desktop | 0.85 | 0 | off | 16 | 340580 | 285 | 7.167 |  |
| tod_tracks | dolapdere_day_medium | medium | desktop | 0.85 | 0 | off | 16 | 386984 | 326 | 10.037 |  |
| tod_tracks | dolapdere_night_medium | medium | desktop | 0.85 | 0 | off | 16 | 297351 | 295 | 11.445 |  |
| tod_tracks | taksim_day_medium | medium | desktop | 0.85 | 0 | off | 16 | 482384 | 454 | 12.118 |  |
| tod_tracks | taksim_night_medium | medium | desktop | 0.85 | 0 | off | 16 | 351393 | 377 | 10.921 |  |
| tod_tracks | nisantasi_day_medium | medium | desktop | 0.85 | 0 | off | 16 | 428769 | 298 | 5.798 |  |
| tod_tracks | nisantasi_night_medium | medium | desktop | 0.85 | 0 | off | 16 | 343771 | 240 | 5.67 |  |
| garage | closeup_wheel | medium | desktop | 1.0 | 4 | off | 16 | 150072 | 208 | 1.869 |  |
| garage | front | medium | desktop | 1.0 | 4 | off | 16 | 136717 | 235 | 1.366 |  |
| garage | overview | medium | desktop | 1.0 | 4 | off | 16 | 137041 | 238 | 1.459 |  |
| garage | overview_2556x1179 | medium | desktop | 1.0 | 4 | off | 16 | 150632 | 204 | 1.999 |  |
| garage | paint_tab | medium | desktop | 1.0 | 4 | off | 16 | 137041 | 238 | 1.524 |  |
| garage | rear34 | medium | desktop | 1.0 | 4 | off | 16 | 136001 | 218 | 1.35 |  |
| garage | rims_tab | medium | desktop | 1.0 | 4 | off | 16 | 136265 | 233 | 1.467 |  |
| garage | upgrades_tab | medium | desktop | 1.0 | 4 | off | 16 | 139087 | 255 | 1.561 |  |
| tod_tracks | city_day | high | desktop | 1.0 | 2 | off | 16 | 345507 | 347 | 5.989 |  |
| tod_tracks | city_night | high | desktop | 1.0 | 2 | off | 16 | 369488 | 391 | 5.967 |  |
| tod_tracks | maslak_day | high | desktop | 1.0 | 2 | off | 16 | 272167 | 261 | 5.675 |  |
| tod_tracks | maslak_night | high | desktop | 1.0 | 2 | off | 16 | 296345 | 291 | 7.695 |  |
| tod_tracks | bogaz_day | high | desktop | 1.0 | 2 | off | 16 | 439451 | 313 | 9.285 |  |
| tod_tracks | bogaz_night | high | desktop | 1.0 | 2 | off | 16 | 466813 | 362 | 9.267 |  |
| tod_tracks | galata_day | high | desktop | 1.0 | 2 | off | 16 | 410163 | 366 | 7.584 |  |
| tod_tracks | galata_night | high | desktop | 1.0 | 2 | off | 16 | 435890 | 433 | 7.696 |  |
| tod_tracks | yildirim_day | high | desktop | 1.0 | 2 | off | 16 | 504734 | 357 | 8.795 |  |
| tod_tracks | yildirim_night | high | desktop | 1.0 | 2 | off | 16 | 411179 | 397 | 7.539 |  |
| tod_tracks | dolapdere_day | high | desktop | 1.0 | 2 | off | 16 | 390476 | 344 | 7.531 |  |
| tod_tracks | dolapdere_night | high | desktop | 1.0 | 2 | off | 16 | 337345 | 380 | 9.379 |  |
| tod_tracks | taksim_day | high | desktop | 1.0 | 2 | off | 16 | 485900 | 458 | 8.719 |  |
| tod_tracks | taksim_night | high | desktop | 1.0 | 2 | off | 16 | 412198 | 474 | 7.712 |  |
| tod_tracks | nisantasi_day | high | desktop | 1.0 | 2 | off | 16 | 431977 | 303 | 6.103 |  |
| tod_tracks | nisantasi_night | high | desktop | 1.0 | 2 | off | 16 | 393748 | 353 | 6.924 |  |
| garage | closeup_wheel | high | desktop | 1.0 | 4 | off | 16 | 150072 | 208 | 1.893 |  |
| garage | front | high | desktop | 1.0 | 4 | off | 16 | 136717 | 235 | 1.391 |  |
| garage | overview | high | desktop | 1.0 | 4 | off | 16 | 137041 | 238 | 1.537 |  |
| garage | overview_2556x1179 | high | desktop | 1.0 | 4 | off | 16 | 150632 | 204 | 2.002 |  |
| garage | paint_tab | high | desktop | 1.0 | 4 | off | 16 | 137041 | 238 | 1.522 |  |
| garage | rear34 | high | desktop | 1.0 | 4 | off | 16 | 136001 | 218 | 1.352 |  |
| garage | rims_tab | high | desktop | 1.0 | 4 | off | 16 | 136265 | 233 | 1.489 |  |
| garage | upgrades_tab | high | desktop | 1.0 | 4 | off | 16 | 139087 | 255 | 1.532 |  |

## Golden frame comparison (tripwires; the picture decides)

Side-by-sides (golden left, this run right) and `golden_report.json` are in each folder. Rules: docs/quality/GOLDEN_FRAMES.md.

| preset | profile | ok | range broken | candidate missing | unlit | golden unavailable | folder | ranges |
|---|---|---|---|---|---|---|---|---|
| medium | desktop | 1 | 8 | 2 | 0 | 0 | `golden_medium/` | provisional |
| high | desktop | 3 | 6 | 2 | 0 | 0 | `golden_high/` | provisional |

While the manifest's ranges are provisional this table does not count as a failure; once re-baselined, a broken range, an unlit candidate, an unverifiable golden or a missing report does. "candidate missing" is a golden frame this run did not capture (quick mode has no sunset): look at the look table for captures that were asked for and are missing.

## Prioritised defects (worst first)

1. bogaz launch run 1 low: 254063 primitives / 285 draws (124 % of budget)
2. taksim launch run 1 low: 172933 primitives / 279 draws (121 % of budget)
3. bogaz launch run 1 high: 518261 primitives / 341 draws (115 % of budget)
4. galata night high: 470992 primitives / 423 draws (105 % of budget)
5. yildirim launch run 1 high: 468585 primitives / 200 draws (104 % of budget)
6. galata launch run 1 high: 463360 primitives / 263 draws (103 % of budget)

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

Cells over budget, missing or on the wrong profile: 6 (of which look pass 0, golden comparison 0). Paste this file into GRAPHICS_BENCHMARK.md with the date and machine.

# GPU verification 20261203_205009 (quick mode)

Commit: `5cf468f3f6dbde83480041261b1fcc7f7dabf962` (game/ has uncommitted changes).
Machine: NVIDIA GeForce RTX 5060 Ti (desktop GPU; NOT an iPhone number). Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`.
Car LOD logic gate: PASS.

Budgets: Low 230000 primitives / 230 draws, High 450000 / 500.
Profiles: the budget tables are measured on the phone detail profile (`-- --phone-profile`), the look pass on the desktop detail profile (what a desktop player sees). Each row names its profile and preset; "not confirmed" means the capture left no record of it.

## Chase view 10 s after GO (tod_tracks)

| track | tod | preset | profile | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|---|
| city | day | low | phone | 183112 | 187 | 5.71 | 8.808 | PASS |
| city | night | low | phone | 164212 | 185 | 5.905 | 9.303 | PASS |
| maslak | day | low | phone | 147455 | 161 | 6.08 | 8.381 | PASS |
| maslak | night | low | phone | 145787 | 161 | 7.404 | 10.328 | PASS |
| bogaz | day | low | phone | 214312 | 224 | 7.186 | 10.933 | PASS |
| bogaz | night | low | phone | 214794 | 228 | 5.856 | 8.282 | PASS |
| galata | day | low | phone | 191391 | 209 | 5.075 | 7.705 | PASS |
| galata | night | low | phone | 189988 | 209 | 5.188 | 7.29 | PASS |
| yildirim | day | low | phone | 151110 | 181 | 4.727 | 7.681 | PASS |
| yildirim | night | low | phone | 148826 | 179 | 4.946 | 6.442 | PASS |
| dolapdere | day | low | phone | 141468 | 202 | 5.882 | 6.96 | PASS |
| dolapdere | night | low | phone | 141573 | 207 | 6.073 | 7.15 | PASS |
| taksim | day | low | phone | 147058 | 218 | 5.994 | 9.703 | PASS |
| taksim | night | low | phone | 144448 | 214 | 6.034 | 7.24 | PASS |
| nisantasi | day | low | phone | 129616 | 143 | 5.445 | 9.604 | PASS |
| nisantasi | night | low | phone | 128038 | 142 | 4.625 | 7.459 | PASS |
| city | day | high | phone | 296975 | 340 | 6.019 | 8.197 | PASS |
| city | night | high | phone | 321646 | 379 | 6.394 | 8.274 | PASS |
| maslak | day | high | phone | 223454 | 255 | 5.58 | 6.972 | PASS |
| maslak | night | high | phone | 247518 | 279 | 5.81 | 7.716 | PASS |
| bogaz | day | high | phone | 379719 | 304 | 5.909 | 7.416 | PASS |
| bogaz | night | high | phone | 406863 | 351 | 5.866 | 6.862 | PASS |
| galata | day | high | phone | 325059 | 362 | 5.016 | 6.207 | PASS |
| galata | night | high | phone | 467022 | 423 | 5.39 | 7.886 | FAIL |
| yildirim | day | high | phone | 361989 | 294 | 5.072 | 7.644 | PASS |
| yildirim | night | high | phone | 331991 | 351 | 5.437 | 8.512 | PASS |
| dolapdere | day | high | phone | 307488 | 306 | 6.087 | 6.635 | PASS |
| dolapdere | night | high | phone | 293011 | 358 | 6.445 | 7.836 | PASS |
| taksim | day | high | phone | 300801 | 358 | 5.95 | 7.889 | PASS |
| taksim | night | high | phone | 288218 | 391 | 6.244 | 11.09 | PASS |
| nisantasi | day | high | phone | 285563 | 248 | 5.646 | 7.462 | PASS |
| nisantasi | night | high | phone | 293538 | 325 | 5.109 | 6.036 | PASS |

## Barcelona city pack (barcelona_tracks)

| frame | preset | profile | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|
| bcn_eixample_night_gameplay_low | low | phone | 165877 | 141 | 4.573 | 27.804 | PASS |
| bcn_eixample_night_grid | high | phone | 304963 | 240 | 1.833 | 3.276 | PASS |
| bcn_eixample_night_grid_low | low | phone | 163980 | 139 | 1.061 | 1.426 | PASS |
| bcn_eixample_night_line25_low | low | phone | 67561 | 85 | 1.021 | 1.405 | PASS |
| bcn_eixample_night_line50_low | low | phone | 63118 | 60 | 0.984 | 1.355 | PASS |
| bcn_eixample_night_line75_low | low | phone | 69612 | 101 | 1.02 | 1.357 | PASS |
| bcn_eixample_night_street_low | low | phone | 103788 | 116 | 1.056 | 1.396 | PASS |
| bcn_garraf_night_gameplay_low | low | phone | 156504 | 126 | 4.471 | 5.315 | PASS |
| bcn_garraf_night_grid_low | low | phone | 147791 | 111 | 1.009 | 1.533 | PASS |
| bcn_garraf_night_line25_low | low | phone | 68587 | 85 | 1.038 | 1.509 | PASS |
| bcn_garraf_night_line50_low | low | phone | 50151 | 64 | 1.077 | 1.84 | PASS |
| bcn_garraf_night_line75_low | low | phone | 47386 | 69 | 1.004 | 1.422 | PASS |
| bcn_garraf_night_street_low | low | phone | 90868 | 94 | 1.004 | 1.446 | PASS |
| bcn_montjuic_night_gameplay_low | low | phone | 142292 | 127 | 3.895 | 5.711 | PASS |
| bcn_montjuic_night_grid_low | low | phone | 134039 | 94 | 1.025 | 1.534 | PASS |
| bcn_montjuic_night_line25_low | low | phone | 46523 | 43 | 0.948 | 1.308 | PASS |
| bcn_montjuic_night_line50_low | low | phone | 36935 | 45 | 0.951 | 1.348 | PASS |
| bcn_montjuic_night_line75_low | low | phone | 65202 | 77 | 1.023 | 1.536 | PASS |
| bcn_montjuic_night_street_low | low | phone | 67651 | 63 | 1.02 | 1.386 | PASS |
| bcn_sitges_night_gameplay_low | low | phone | 150719 | 114 | 3.979 | 4.692 | PASS |
| bcn_sitges_night_grid_low | low | phone | 106558 | 85 | 0.999 | 1.304 | PASS |
| bcn_sitges_night_line25_low | low | phone | 68727 | 80 | 1.039 | 1.457 | PASS |
| bcn_sitges_night_line50_low | low | phone | 22799 | 44 | 0.969 | 1.615 | PASS |
| bcn_sitges_night_line75_low | low | phone | 79500 | 125 | 0.956 | 1.361 | PASS |
| bcn_sitges_night_street_low | low | phone | 65101 | 63 | 0.989 | 1.438 | PASS |

## Prioritised defects (worst first)

1. galata night high: 467022 primitives / 423 draws (104 % of budget)

Visual defects are not detected automatically: look at every contact sheet before scoring (CLAUDE.md, graphics first).

## Contact sheets (real captures of this run)

- `sheet_tracks_low.jpg`
- `sheet_tracks_high.jpg`
- `before_after_bcn_eixample_night_gameplay_low.jpg`
- `before_after_bcn_eixample_night_grid.jpg`
- `before_after_bcn_eixample_night_grid_low.jpg`
- `before_after_bcn_eixample_night_line25_low.jpg`
- `before_after_bcn_eixample_night_line50_low.jpg`
- `before_after_bcn_eixample_night_line75_low.jpg`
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

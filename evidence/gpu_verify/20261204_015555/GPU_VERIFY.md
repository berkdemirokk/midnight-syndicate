# GPU verification 20261204_015555 (quick mode)

Commit: `3209a9808b0e34fe0bf2d30e673b6f15403d2145` (game/ has uncommitted changes).
Machine: NVIDIA GeForce RTX 5060 Ti (desktop GPU; NOT an iPhone number). Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`.
Car LOD logic gate: PASS.

Budgets: Low 230000 primitives / 230 draws, High 450000 / 500.
Profiles: the budget tables are measured on the phone detail profile (`-- --phone-profile`), the look pass on the desktop detail profile (what a desktop player sees). Each row names its profile and preset; "not confirmed" means the capture left no record of it.

## Chase view 10 s after GO (tod_tracks)

| track | tod | preset | profile | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|---|
| bogaz | day | low | phone | 191698 | 208 | 4.215 | 7.504 | PASS |
| bogaz | night | low | phone | 192883 | 214 | 3.952 | 4.797 | PASS |
| galata | day | low | phone | 184130 | 203 | 3.528 | 4.372 | PASS |
| galata | night | low | phone | 182836 | 203 | 4.108 | 7.062 | PASS |
| yildirim | day | low | phone | 143168 | 181 | 3.985 | 6.172 | PASS |
| yildirim | night | low | phone | 121960 | 164 | 3.346 | 4.337 | PASS |
| city | day | low | phone | 170709 | 187 | 3.613 | 4.873 | PASS |
| city | night | low | phone | 152069 | 186 | 3.748 | 5.01 | PASS |
| bogaz | day | high | phone | 325863 | 301 | 4.314 | 6.793 | PASS |
| bogaz | night | high | phone | 344707 | 346 | 4.247 | 7.22 | PASS |
| galata | day | high | phone | 320018 | 356 | 4.033 | 6.129 | PASS |
| galata | night | high | phone | 347129 | 416 | 4.287 | 7.27 | PASS |
| yildirim | day | high | phone | 320124 | 276 | 3.879 | 5.669 | PASS |
| yildirim | night | high | phone | 274742 | 342 | 4.097 | 5.783 | PASS |
| city | day | high | phone | 292404 | 343 | 4.155 | 6.167 | PASS |
| city | night | high | phone | 297108 | 376 | 4.628 | 6.699 | PASS |

## Race start peak, all passes (car_launch, night, 5 rivals)

| track | preset | profile | run | peak primitives | at s | peak draws | verdict |
|---|---|---|---|---|---|---|---|
| bogaz | low | phone | 1 | 228740 | 1.56 | 200 | PASS |
| galata | low | phone | 1 | 185742 | 8.38 | 176 | PASS |
| yildirim | low | phone | 1 | 164566 | 8.51 | 129 | PASS |
| city | low | phone | 1 | 171610 | 0.18 | 221 | PASS |
| bogaz | high | phone | 1 | 415272 | 1.56 | 260 | PASS |
| galata | high | phone | 1 | 416314 | 5.71 | 257 | PASS |
| yildirim | high | phone | 1 | 423398 | 8.63 | 214 | PASS |
| city | high | phone | 1 | 327123 | 2.31 | 295 | PASS |

## Prioritised defects (worst first)

None over budget.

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
- `before_after_galata_day.jpg`
- `before_after_galata_day_low.jpg`
- `before_after_galata_night.jpg`
- `before_after_galata_night_low.jpg`
- `before_after_yildirim_day.jpg`
- `before_after_yildirim_day_low.jpg`
- `before_after_yildirim_night.jpg`
- `before_after_yildirim_night_low.jpg`

Cells over budget, missing or on the wrong profile: 0 (of which look pass 0, golden comparison 0). Paste this file into GRAPHICS_BENCHMARK.md with the date and machine.

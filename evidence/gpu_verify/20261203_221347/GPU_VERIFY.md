# GPU verification 20261203_221347 (quick mode)

Commit: `a285523ed52f8e170c741f4b6eb7e4b595729474`.
Machine: NVIDIA GeForce RTX 5060 Ti (desktop GPU; NOT an iPhone number). Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`.
Car LOD logic gate: PASS.

Budgets: Low 230000 primitives / 230 draws, High 450000 / 500.
Profiles: the budget tables are measured on the phone detail profile (`-- --phone-profile`), the look pass on the desktop detail profile (what a desktop player sees). Each row names its profile and preset; "not confirmed" means the capture left no record of it.

## Chase view 10 s after GO (tod_tracks)

| track | tod | preset | profile | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|---|
| taksim | day | high | phone | 302219 | 315 | 5.815 | 8.005 | PASS |
| taksim | night | high | phone | 292175 | 359 | 6.584 | 9.481 | PASS |
| city | day | high | phone | 296975 | 340 | 5.842 | 8.501 | PASS |
| city | night | high | phone | 296572 | 355 | 5.825 | 6.96 | PASS |
| maslak | day | high | phone | 223454 | 255 | 5.584 | 6.471 | PASS |
| maslak | night | high | phone | 240844 | 279 | 5.945 | 8.171 | PASS |
| dolapdere | day | high | phone | 291475 | 299 | 6.219 | 7.265 | PASS |
| dolapdere | night | high | phone | 252352 | 339 | 6.688 | 10.07 | PASS |
| nisantasi | day | high | phone | 283008 | 248 | 4.923 | 6.268 | PASS |
| nisantasi | night | high | phone | 281759 | 325 | 5.518 | 7.581 | PASS |

## Race start peak, all passes (car_launch, night, 5 rivals)

| track | preset | profile | run | peak primitives | at s | peak draws | verdict |
|---|---|---|---|---|---|---|---|
| taksim | high | phone | 1 | 330793 | 3.06 | 273 | PASS |
| city | high | phone | 1 | 331868 | 2.26 | 299 | PASS |
| maslak | high | phone | 1 | 302305 | 0.86 | 235 | PASS |
| dolapdere | high | phone | 1 | 289323 | 2.86 | 260 | PASS |
| nisantasi | high | phone | 1 | 302570 | 0.25 | 289 | PASS |

## Prioritised defects (worst first)

None over budget.

Visual defects are not detected automatically: look at every contact sheet before scoring (CLAUDE.md, graphics first).

## Contact sheets (real captures of this run)

- `sheet_tracks_high.jpg`
- `before_after_city_day.jpg`
- `before_after_city_night.jpg`
- `before_after_dolapdere_day.jpg`
- `before_after_dolapdere_night.jpg`
- `before_after_maslak_day.jpg`
- `before_after_maslak_night.jpg`
- `before_after_nisantasi_day.jpg`
- `before_after_nisantasi_night.jpg`
- `before_after_taksim_day.jpg`
- `before_after_taksim_night.jpg`

Cells over budget, missing or on the wrong profile: 0 (of which look pass 0, golden comparison 0). Paste this file into GRAPHICS_BENCHMARK.md with the date and machine.

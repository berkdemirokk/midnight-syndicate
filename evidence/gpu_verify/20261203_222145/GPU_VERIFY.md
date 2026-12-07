# GPU verification 20261203_222145 (quick mode)

Commit: `a285523ed52f8e170c741f4b6eb7e4b595729474` (game/ has uncommitted changes).
Machine: NVIDIA GeForce RTX 5060 Ti (desktop GPU; NOT an iPhone number). Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`.
Car LOD logic gate: PASS.

Budgets: Low 230000 primitives / 230 draws, High 450000 / 500.
Profiles: the budget tables are measured on the phone detail profile (`-- --phone-profile`), the look pass on the desktop detail profile (what a desktop player sees). Each row names its profile and preset; "not confirmed" means the capture left no record of it.

## Chase view 10 s after GO (tod_tracks)

| track | tod | preset | profile | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|---|
| taksim | day | low | phone | 148319 | 193 | 5.195 | 7.757 | PASS |
| taksim | night | low | phone | 145699 | 192 | 5.329 | 8.014 | PASS |
| bogaz | day | low | phone | 201897 | 213 | 5.428 | 7.943 | PASS |
| bogaz | night | low | phone | 202279 | 217 | 5.373 | 7.363 | PASS |
| taksim | day | high | phone | 301601 | 334 | 5.66 | 6.871 | PASS |
| taksim | night | high | phone | 291879 | 372 | 6.109 | 8.225 | PASS |
| bogaz | day | high | phone | 349898 | 298 | 6.149 | 7.025 | PASS |
| bogaz | night | high | phone | 368851 | 344 | 6.086 | 9.774 | PASS |

## Race start peak, all passes (car_launch, night, 5 rivals)

| track | preset | profile | run | peak primitives | at s | peak draws | verdict |
|---|---|---|---|---|---|---|---|
| taksim | low | phone | 1 | 173097 | 0.26 | 224 | PASS |
| taksim | low | phone | 2 | 173097 | 0.26 | 224 | PASS |
| bogaz | low | phone | 1 | 243131 | 3.30 | 224 | FAIL |
| bogaz | low | phone | 2 | 242913 | 0.95 | 194 | FAIL |
| taksim | high | phone | 1 | 335149 | 2.65 | 286 | PASS |
| taksim | high | phone | 2 | 335328 | 2.58 | 286 | PASS |
| bogaz | high | phone | 1 | 441978 | 1.56 | 258 | PASS |
| bogaz | high | phone | 2 | 441594 | 1.50 | 254 | PASS |

## Prioritised defects (worst first)

1. bogaz launch run 1 low: 243131 primitives / 224 draws (106 % of budget)
2. bogaz launch run 2 low: 242913 primitives / 194 draws (106 % of budget)

Visual defects are not detected automatically: look at every contact sheet before scoring (CLAUDE.md, graphics first).

## Contact sheets (real captures of this run)

- `sheet_tracks_low.jpg`
- `sheet_tracks_high.jpg`
- `before_after_bogaz_day.jpg`
- `before_after_bogaz_day_low.jpg`
- `before_after_bogaz_night.jpg`
- `before_after_bogaz_night_low.jpg`
- `before_after_taksim_day.jpg`
- `before_after_taksim_day_low.jpg`
- `before_after_taksim_night.jpg`
- `before_after_taksim_night_low.jpg`

Cells over budget, missing or on the wrong profile: 2 (of which look pass 0, golden comparison 0). Paste this file into GRAPHICS_BENCHMARK.md with the date and machine.

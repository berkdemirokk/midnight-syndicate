# GPU verification 20261203_213032 (quick mode)

Commit: `a285523ed52f8e170c741f4b6eb7e4b595729474`.
Machine: NVIDIA GeForce RTX 5060 Ti (desktop GPU; NOT an iPhone number). Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`.
Car LOD logic gate: PASS.

Budgets: Low 230000 primitives / 230 draws, High 450000 / 500.
Profiles: the budget tables are measured on the phone detail profile (`-- --phone-profile`), the look pass on the desktop detail profile (what a desktop player sees). Each row names its profile and preset; "not confirmed" means the capture left no record of it.

## Chase view 10 s after GO (tod_tracks)

| track | tod | preset | profile | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|---|
| bogaz | day | high | phone | 349906 | 298 | 8.919 | 12.156 | PASS |
| bogaz | night | high | phone | 368731 | 343 | 6.818 | 9.2 | PASS |
| galata | day | high | phone | 332288 | 356 | 6.237 | 9.687 | PASS |
| galata | night | high | phone | 390941 | 414 | 5.603 | 7.014 | PASS |
| yildirim | day | high | phone | 361673 | 291 | 5.31 | 8.967 | PASS |
| yildirim | night | high | phone | 311536 | 361 | 6.116 | 9.543 | PASS |
| taksim | day | high | phone | 302219 | 315 | 5.922 | 8.391 | PASS |
| taksim | night | high | phone | - | - | - | - | MISSING |

## Race start peak, all passes (car_launch, night, 5 rivals)

| track | preset | profile | run | peak primitives | at s | peak draws | verdict |
|---|---|---|---|---|---|---|---|
| bogaz | high | phone | 1 | 441986 | 1.56 | 258 | PASS |
| galata | high | phone | 1 | 403368 | 5.66 | 254 | PASS |
| yildirim | high | phone | 1 | 427243 | 8.19 | 205 | PASS |
| taksim | high | phone | 1 | - | - | - | MISSING |

## Prioritised defects (worst first)

1. taksim night high: capture missing (see its log)
2. taksim launch run 1 high: capture missing (see its log)

Visual defects are not detected automatically: look at every contact sheet before scoring (CLAUDE.md, graphics first).

## Contact sheets (real captures of this run)

- `sheet_tracks_high.jpg`
- `before_after_bogaz_day.jpg`
- `before_after_bogaz_night.jpg`
- `before_after_galata_day.jpg`
- `before_after_galata_night.jpg`
- `before_after_taksim_day.jpg`
- `before_after_yildirim_day.jpg`
- `before_after_yildirim_night.jpg`

Cells over budget, missing or on the wrong profile: 2 (of which look pass 0, golden comparison 0). Paste this file into GRAPHICS_BENCHMARK.md with the date and machine.

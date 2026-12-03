# GPU verification 20261203_235158 (quick mode)

Commit: `319114dc40d2b067f9d3c2f0b77a8ebebb4174ad` (game/ has uncommitted changes).
Machine: NVIDIA GeForce RTX 5060 Ti (desktop GPU; NOT an iPhone number). Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`.
Car LOD logic gate: PASS.

Budgets: Low 230000 primitives / 230 draws, High 450000 / 500.
Profiles: the budget tables are measured on the phone detail profile (`-- --phone-profile`), the look pass on the desktop detail profile (what a desktop player sees). Each row names its profile and preset; "not confirmed" means the capture left no record of it.

## Chase view 10 s after GO (tod_tracks)

| track | tod | preset | profile | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|---|
| bogaz | day | low | phone | 191883 | 209 | 3.704 | 5.107 | PASS |
| bogaz | night | low | phone | 192371 | 214 | 3.856 | 7.45 | PASS |

## Race start peak, all passes (car_launch, night, 5 rivals)

| track | preset | profile | run | peak primitives | at s | peak draws | verdict |
|---|---|---|---|---|---|---|---|
| bogaz | low | phone | 1 | 228736 | 1.56 | 198 | PASS |
| bogaz | low | phone | 2 | 228736 | 1.56 | 198 | PASS |

## Prioritised defects (worst first)

None over budget.

Visual defects are not detected automatically: look at every contact sheet before scoring (CLAUDE.md, graphics first).

## Contact sheets (real captures of this run)

- `sheet_tracks_low.jpg`
- `before_after_bogaz_day_low.jpg`
- `before_after_bogaz_night_low.jpg`

Cells over budget, missing or on the wrong profile: 0 (of which look pass 0, golden comparison 0). Paste this file into GRAPHICS_BENCHMARK.md with the date and machine.

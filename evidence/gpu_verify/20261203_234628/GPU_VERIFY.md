# GPU verification 20261203_234628 (quick mode)

Commit: `319114dc40d2b067f9d3c2f0b77a8ebebb4174ad` (game/ has uncommitted changes).
Machine: NVIDIA GeForce RTX 5060 Ti (desktop GPU; NOT an iPhone number). Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`.
Car LOD logic gate: PASS.

Budgets: Low 230000 primitives / 230 draws, High 450000 / 500.
Profiles: the budget tables are measured on the phone detail profile (`-- --phone-profile`), the look pass on the desktop detail profile (what a desktop player sees). Each row names its profile and preset; "not confirmed" means the capture left no record of it.

## Chase view 10 s after GO (tod_tracks)

| track | tod | preset | profile | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|---|
| bogaz | day | low | phone | 201912 | 213 | 6.24 | 10.187 | PASS |
| bogaz | night | low | phone | 202328 | 217 | 5.346 | 7.543 | PASS |

## Race start peak, all passes (car_launch, night, 5 rivals)

| track | preset | profile | run | peak primitives | at s | peak draws | verdict |
|---|---|---|---|---|---|---|---|
| bogaz | low | phone | 1 | 243128 | 3.30 | 223 | FAIL |
| bogaz | low | phone | 2 | 243194 | 3.30 | 224 | FAIL |

## Prioritised defects (worst first)

1. bogaz launch run 2 low: 243194 primitives / 224 draws (106 % of budget)
2. bogaz launch run 1 low: 243128 primitives / 223 draws (106 % of budget)

Visual defects are not detected automatically: look at every contact sheet before scoring (CLAUDE.md, graphics first).

## Contact sheets (real captures of this run)

- `sheet_tracks_low.jpg`

Cells over budget, missing or on the wrong profile: 2 (of which look pass 0, golden comparison 0). Paste this file into GRAPHICS_BENCHMARK.md with the date and machine.

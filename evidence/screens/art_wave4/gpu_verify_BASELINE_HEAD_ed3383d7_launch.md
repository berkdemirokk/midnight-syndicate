# GPU verification 20261204_192516 (quick mode)

Commit: `ed3383d7d99011a62c3c2d23fe158a718a5e29f9`.
Machine: adapter unknown (desktop GPU; NOT an iPhone number). Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`.
Car LOD logic gate: PASS.

Budgets: Low 230000 primitives / 230 draws, High 450000 / 500.
Profiles: the budget tables are measured on the phone detail profile (`-- --phone-profile`), the look pass on the desktop detail profile (what a desktop player sees). Each row names its profile and preset; "not confirmed" means the capture left no record of it.

## Race start peak, all passes (car_launch, night, 5 rivals)

| track | preset | profile | run | peak primitives | at s | peak draws | verdict |
|---|---|---|---|---|---|---|---|
| bogaz | low | phone | 1 | 257460 | 6.06 | 192 | FAIL |
| bogaz | high | phone | 1 | 546725 | 6.20 | 247 | FAIL |

## Prioritised defects (worst first)

1. bogaz launch run 1 high: 546725 primitives / 247 draws (121 % of budget)
2. bogaz launch run 1 low: 257460 primitives / 192 draws (112 % of budget)

Visual defects are not detected automatically: look at every contact sheet before scoring (CLAUDE.md, graphics first).

## Contact sheets (real captures of this run)

- `sheet_tracks_low.jpg`
- `sheet_tracks_high.jpg`

Cells over budget, missing or on the wrong profile: 2 (of which look pass 0, golden comparison 0). Paste this file into GRAPHICS_BENCHMARK.md with the date and machine.

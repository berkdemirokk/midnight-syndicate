# GPU verification 20261202_093439 (quick mode)

Commit: `a0362056c9cb1978e35e7a65f03cc17d07817a5d` (game/ has uncommitted changes).
Machine: NVIDIA GeForce RTX 5060 Ti (desktop GPU; NOT an iPhone number). Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`.
Car LOD logic gate: PASS.

Budgets: Low 230000 primitives / 230 draws, High 450000 / 500.

## Chase view 10 s after GO (tod_tracks)

| track | tod | preset | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|
| bogaz | day | high | 374145 | 312 | 2.695 | 3.682 | PASS |
| bogaz | night | high | 398599 | 358 | 2.998 | 4.287 | PASS |
| bogaz | day | low | 230886 | 242 | 2.69 | 4.622 | FAIL |
| bogaz | night | low | 243095 | 246 | 3.092 | 4.838 | FAIL |

## Prioritised defects (worst first)

1. bogaz night low: 243095 primitives / 246 draws (107 % of budget)
2. bogaz day low: 230886 primitives / 242 draws (105 % of budget)

Visual defects are not detected automatically: look at every contact sheet before scoring (CLAUDE.md, graphics first).

## Contact sheets (real captures of this run)

- `sheet_tracks_high.jpg`
- `sheet_tracks_low.jpg`
- `before_after_bogaz_day.jpg`
- `before_after_bogaz_day_low.jpg`
- `before_after_bogaz_night.jpg`
- `before_after_bogaz_night_low.jpg`

Cells over budget or missing: 2. Paste this file into GRAPHICS_BENCHMARK.md with the date and machine.

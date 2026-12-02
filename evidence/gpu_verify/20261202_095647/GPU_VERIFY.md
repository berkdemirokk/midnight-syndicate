# GPU verification 20261202_095647 (quick mode)

Commit: `a0362056c9cb1978e35e7a65f03cc17d07817a5d` (game/ has uncommitted changes).
Machine: NVIDIA GeForce RTX 5060 Ti (desktop GPU; NOT an iPhone number). Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`.
Car LOD logic gate: PASS.

Budgets: Low 230000 primitives / 230 draws, High 450000 / 500.

## Chase view 10 s after GO (tod_tracks)

| track | tod | preset | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|
| bogaz | day | low | 230886 | 242 | 2.683 | 4.657 | FAIL |
| bogaz | night | low | 243095 | 244 | 2.901 | 4.857 | FAIL |
| bogaz | day | high | 378749 | 320 | 2.669 | 3.91 | PASS |
| bogaz | night | high | 413685 | 366 | 2.934 | 3.998 | PASS |

## Prioritised defects (worst first)

1. bogaz night low: 243095 primitives / 244 draws (106 % of budget)
2. bogaz day low: 230886 primitives / 242 draws (105 % of budget)

Visual defects are not detected automatically: look at every contact sheet before scoring (CLAUDE.md, graphics first).

## Contact sheets (real captures of this run)

- `sheet_tracks_low.jpg`
- `sheet_tracks_high.jpg`
- `before_after_bogaz_day.jpg`
- `before_after_bogaz_day_low.jpg`
- `before_after_bogaz_night.jpg`
- `before_after_bogaz_night_low.jpg`

Cells over budget or missing: 2. Paste this file into GRAPHICS_BENCHMARK.md with the date and machine.

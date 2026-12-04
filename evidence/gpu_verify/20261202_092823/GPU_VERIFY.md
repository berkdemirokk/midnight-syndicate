# GPU verification 20261202_092823 (quick mode)

Commit: `a0362056c9cb1978e35e7a65f03cc17d07817a5d` (game/ has uncommitted changes).
Machine: NVIDIA GeForce RTX 5060 Ti (desktop GPU; NOT an iPhone number). Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`.
Car LOD logic gate: PASS.

Budgets: Low 230000 primitives / 230 draws, High 450000 / 500.

## Chase view 10 s after GO (tod_tracks)

| track | tod | preset | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|
| bogaz | day | low | 230814 | 246 | 4.297 | 7.862 | FAIL |
| bogaz | night | low | 243047 | 250 | 4.554 | 8.066 | FAIL |
| bogaz | day | high | 390017 | 326 | 5.617 | 8.076 | PASS |
| bogaz | night | high | 412718 | 370 | 3.22 | 4.829 | PASS |

## Prioritised defects (worst first)

1. bogaz night low: 243047 primitives / 250 draws (109 % of budget)
2. bogaz day low: 230814 primitives / 246 draws (107 % of budget)

Visual defects are not detected automatically: look at every contact sheet before scoring (CLAUDE.md, graphics first).

## Contact sheets (real captures of this run)

- `sheet_tracks_low.jpg`
- `sheet_tracks_high.jpg`
- `before_after_bogaz_day.jpg`
- `before_after_bogaz_day_low.jpg`
- `before_after_bogaz_night.jpg`
- `before_after_bogaz_night_low.jpg`

Cells over budget or missing: 2. Paste this file into GRAPHICS_BENCHMARK.md with the date and machine.

# GPU verification 20261202_051201 (quick mode)

Commit: `e467d438a81008682bfe9f64df8f83ef3fa29d68`.
Machine: NVIDIA GeForce RTX 5060 Ti (desktop GPU; NOT an iPhone number). Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`.
Car LOD logic gate: PASS.

Budgets: Low 230000 primitives / 230 draws, High 450000 / 500.

## Chase view 10 s after GO (tod_tracks)

| track | tod | preset | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|
| taksim | day | low | 152366 | 226 | 2.235 | 3.25 | PASS |
| taksim | night | low | 149504 | 223 | 2.211 | 3.082 | PASS |
| nisantasi | day | low | 150477 | 172 | 2.329 | 5.804 | PASS |
| nisantasi | night | low | 147237 | 171 | 2.73 | 6.089 | PASS |
| bogaz | day | low | 242695 | 242 | 3.759 | 32.067 | FAIL |
| bogaz | night | low | 243095 | 246 | 3.424 | 4.892 | FAIL |
| dolapdere | day | low | 154454 | 218 | 2.526 | 5.039 | PASS |
| dolapdere | night | low | 151024 | 217 | 3.625 | 5.487 | PASS |
| taksim | day | high | 291169 | 332 | 2.759 | 4.1 | PASS |
| taksim | night | high | 279742 | 373 | 3.208 | 5.148 | PASS |
| nisantasi | day | high | 334194 | 282 | 2.634 | 3.535 | PASS |
| nisantasi | night | high | 322592 | 354 | 2.91 | 3.865 | PASS |
| bogaz | day | high | 389969 | 320 | 2.743 | 3.826 | PASS |
| bogaz | night | high | 414119 | 365 | 2.955 | 4.033 | PASS |
| dolapdere | day | high | 302681 | 316 | 2.86 | 3.855 | PASS |
| dolapdere | night | high | 287633 | 377 | 3.056 | 4.103 | PASS |

## Prioritised defects (worst first)

1. bogaz night low: 243095 primitives / 246 draws (107 % of budget)
2. bogaz day low: 242695 primitives / 242 draws (106 % of budget)

Visual defects are not detected automatically: look at every contact sheet before scoring (CLAUDE.md, graphics first).

## Contact sheets (real captures of this run)

- `sheet_tracks_low.jpg`
- `sheet_garage_low.jpg`
- `sheet_tracks_high.jpg`
- `sheet_garage_high.jpg`
- `before_after_bogaz_day.jpg`
- `before_after_bogaz_day_low.jpg`
- `before_after_bogaz_night.jpg`
- `before_after_bogaz_night_low.jpg`
- `before_after_dolapdere_day.jpg`
- `before_after_dolapdere_day_low.jpg`
- `before_after_dolapdere_night.jpg`
- `before_after_dolapdere_night_low.jpg`
- `before_after_nisantasi_day.jpg`
- `before_after_nisantasi_day_low.jpg`
- `before_after_nisantasi_night.jpg`
- `before_after_nisantasi_night_low.jpg`
- `before_after_taksim_day.jpg`
- `before_after_taksim_day_low.jpg`
- `before_after_taksim_night.jpg`
- `before_after_taksim_night_low.jpg`

Cells over budget or missing: 2. Paste this file into GRAPHICS_BENCHMARK.md with the date and machine.

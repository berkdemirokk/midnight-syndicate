# GPU verification 20261204_051717 (quick mode)

Commit: `7879e90ee7aeb383cecda79da2c8e913e69d422a` (game/ has uncommitted changes).
Machine: NVIDIA GeForce RTX 5060 Ti (desktop GPU; NOT an iPhone number). Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`.
Car LOD logic gate: PASS.

Budgets: Low 230000 primitives / 230 draws, High 450000 / 500.
Profiles: the budget tables are measured on the phone detail profile (`-- --phone-profile`), the look pass on the desktop detail profile (what a desktop player sees). Each row names its profile and preset; "not confirmed" means the capture left no record of it.

## Chase view 10 s after GO (tod_tracks)

| track | tod | preset | profile | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|---|
| city | day | low | phone | 145717 | 189 | 3.37 | 4.294 | PASS |
| city | night | low | phone | 142923 | 189 | 3.479 | 4.824 | PASS |
| maslak | day | low | phone | 130411 | 164 | 3.319 | 4.242 | PASS |
| maslak | night | low | phone | 132388 | 172 | 3.497 | 6.375 | PASS |
| bogaz | day | low | phone | 188951 | 206 | 3.357 | 5.076 | PASS |
| bogaz | night | low | phone | 188677 | 211 | 3.82 | 5.194 | PASS |
| city | day | high | phone | 271618 | 328 | 4.911 | 8.235 | PASS |
| city | night | high | phone | 291624 | 389 | 3.869 | 5.087 | PASS |
| maslak | day | high | phone | 227484 | 233 | 3.583 | 4.465 | PASS |
| maslak | night | high | phone | 225850 | 277 | 4.427 | 8.302 | PASS |
| bogaz | day | high | phone | 367648 | 309 | 3.637 | 4.731 | PASS |
| bogaz | night | high | phone | 393304 | 370 | 3.819 | 4.821 | PASS |

## Race start peak, all passes (car_launch, night, 5 rivals)

| track | preset | profile | run | peak primitives | at s | peak draws | verdict |
|---|---|---|---|---|---|---|---|
| city | low | phone | 1 | 176576 | 2.01 | 242 | FAIL |
| maslak | low | phone | 1 | 158692 | 1.18 | 216 | PASS |
| bogaz | low | phone | 1 | 245385 | 3.13 | 228 | FAIL |
| city | high | phone | 1 | 335293 | 1.86 | 311 | PASS |
| maslak | high | phone | 1 | 291986 | 0.98 | 247 | PASS |
| bogaz | high | phone | 1 | 413251 | 0.91 | 253 | PASS |

## Prioritised defects (worst first)

1. bogaz launch run 1 low: 245385 primitives / 228 draws (107 % of budget)
2. city launch run 1 low: 176576 primitives / 242 draws (105 % of budget)

Visual defects are not detected automatically: look at every contact sheet before scoring (CLAUDE.md, graphics first).

## Contact sheets (real captures of this run)

- `sheet_tracks_low.jpg`
- `sheet_tracks_high.jpg`
- `before_after_bogaz_day.jpg`
- `before_after_bogaz_day_low.jpg`
- `before_after_bogaz_night.jpg`
- `before_after_bogaz_night_low.jpg`
- `before_after_city_day.jpg`
- `before_after_city_day_low.jpg`
- `before_after_city_night.jpg`
- `before_after_city_night_low.jpg`
- `before_after_maslak_day.jpg`
- `before_after_maslak_day_low.jpg`
- `before_after_maslak_night.jpg`
- `before_after_maslak_night_low.jpg`

Cells over budget, missing or on the wrong profile: 2 (of which look pass 0, golden comparison 0). Paste this file into GRAPHICS_BENCHMARK.md with the date and machine.

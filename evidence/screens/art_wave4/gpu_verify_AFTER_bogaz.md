NOTE: this file is the first gpu_verify run of this branch (20261204_191834). A second run on the final code (20261204_194456, folder not kept) gave: Low night 203,667 / 200 draws, Low day 207,417 / 195, High night 353,776 / 341, High day 313,351 / 284, car_launch Low 257,024 / 191, High 480,149 / 248; garage rows and golden table identical. The two runs differ only by the flake default (0.25 -> 0.0), a facade early-out and the Low garage plate.

# GPU verification 20261204_191834 (quick mode)

Commit: `ed3383d7d99011a62c3c2d23fe158a718a5e29f9` (game/ has uncommitted changes).
Machine: NVIDIA GeForce RTX 5060 Ti (desktop GPU; NOT an iPhone number). Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`.
Car LOD logic gate: PASS.

Budgets: Low 230000 primitives / 230 draws, High 450000 / 500.
Profiles: the budget tables are measured on the phone detail profile (`-- --phone-profile`), the look pass on the desktop detail profile (what a desktop player sees). Each row names its profile and preset; "not confirmed" means the capture left no record of it.

## Chase view 10 s after GO (tod_tracks)

| track | tod | preset | profile | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|---|
| bogaz | day | low | phone | 207417 | 194 | 4.494 | 7.26 | PASS |
| bogaz | night | low | phone | 204481 | 205 | 5.108 | 10.711 | PASS |
| bogaz | day | high | phone | 329515 | 287 | 5.648 | 8.043 | PASS |
| bogaz | night | high | phone | 353254 | 333 | 6.845 | 9.071 | PASS |

## Race start peak, all passes (car_launch, night, 5 rivals)

| track | preset | profile | run | peak primitives | at s | peak draws | verdict |
|---|---|---|---|---|---|---|---|
| bogaz | low | phone | 1 | 257060 | 6.07 | 191 | FAIL |
| bogaz | high | phone | 1 | 480115 | 6.03 | 247 | FAIL |

## Look pass: what a desktop player sees (desktop detail profile, no budget gate)

Numbers are for information; nothing here is held to the iPhone budgets. Look at the frames in `look_<preset>/` and at the golden side-by-sides.

| scenario | frame | preset | profile | 3D scale | MSAA | post AA | aniso | primitives | draws | ms avg | note |
|---|---|---|---|---|---|---|---|---|---|---|---|
| tod_tracks | bogaz_day | high | desktop | 1.0 | 2 | off | 16 | 423925 | 293 | 4.742 |  |
| tod_tracks | bogaz_night | high | desktop | 1.0 | 2 | off | 16 | 475379 | 350 | 5.281 |  |
| garage | closeup_wheel | high | desktop | 1.0 | 4 | off | 16 | 147441 | 214 | 2.081 |  |
| garage | front | high | desktop | 1.0 | 4 | off | 16 | 135560 | 232 | 1.45 |  |
| garage | overview | high | desktop | 1.0 | 4 | off | 16 | 135932 | 236 | 1.655 |  |
| garage | overview_2556x1179 | high | desktop | 1.0 | 4 | off | 16 | 149235 | 204 | 2.204 |  |
| garage | paint_tab | high | desktop | 1.0 | 4 | off | 16 | 135932 | 236 | 1.669 |  |
| garage | rear34 | high | desktop | 1.0 | 4 | off | 16 | 134984 | 220 | 1.438 |  |
| garage | rims_tab | high | desktop | 1.0 | 4 | off | 16 | 135156 | 231 | 1.588 |  |
| garage | upgrades_tab | high | desktop | 1.0 | 4 | off | 16 | 137978 | 253 | 1.645 |  |

## Golden frame comparison (tripwires; the picture decides)

Side-by-sides (golden left, this run right) and `golden_report.json` are in each folder. Rules: docs/quality/GOLDEN_FRAMES.md.

| preset | profile | ok | range broken | candidate missing | unlit | golden unavailable | folder | ranges |
|---|---|---|---|---|---|---|---|---|
| high | desktop | 0 | 7 | 4 | 0 | 0 | `golden_high/` | provisional |

While the manifest's ranges are provisional this table does not count as a failure; once re-baselined, a broken range, an unlit candidate, an unverifiable golden or a missing report does. "candidate missing" is a golden frame this run did not capture (quick mode has no sunset): look at the look table for captures that were asked for and are missing.

## Prioritised defects (worst first)

1. bogaz launch run 1 low: 257060 primitives / 191 draws (112 % of budget)
2. bogaz launch run 1 high: 480115 primitives / 247 draws (107 % of budget)

Visual defects are not detected automatically: look at every contact sheet before scoring (CLAUDE.md, graphics first).

## Contact sheets (real captures of this run)

- `sheet_tracks_low.jpg`
- `sheet_garage_low.jpg`
- `sheet_tracks_high.jpg`
- `sheet_garage_high.jpg`
- `sheet_look_tracks_high.jpg`
- `sheet_look_garage_high.jpg`

Cells over budget, missing or on the wrong profile: 2 (of which look pass 0, golden comparison 0). Paste this file into GRAPHICS_BENCHMARK.md with the date and machine.


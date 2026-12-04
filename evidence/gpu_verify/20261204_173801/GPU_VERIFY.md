# GPU verification 20261204_173801 (quick mode)

Commit: `218258892dba17387a3ec9b5c0bb5309e61d3c37` (game/ has uncommitted changes).
Machine: NVIDIA GeForce RTX 5060 Ti (desktop GPU; NOT an iPhone number). Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`.
Car LOD logic gate: PASS.

Budgets: Low 230000 primitives / 230 draws, High 450000 / 500.
Profiles: the budget tables are measured on the phone detail profile (`-- --phone-profile`), the look pass on the desktop detail profile (what a desktop player sees). Each row names its profile and preset; "not confirmed" means the capture left no record of it.

## Chase view 10 s after GO (tod_tracks)

| track | tod | preset | profile | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|---|
| bogaz | day | low | phone | 208890 | 207 | 3.275 | 4.863 | PASS |
| bogaz | night | low | phone | 208412 | 212 | 3.607 | 5.389 | PASS |
| bogaz | day | high | phone | 416756 | 296 | 3.753 | 6.276 | PASS |
| bogaz | night | high | phone | 442905 | 360 | 4.098 | 5.888 | PASS |

## Race start peak, all passes (car_launch, night, 5 rivals)

| track | preset | profile | run | peak primitives | at s | peak draws | verdict |
|---|---|---|---|---|---|---|---|
| bogaz | low | phone | 1 | 262703 | 5.99 | 202 | FAIL |
| bogaz | low | phone | 2 | 262703 | 6.07 | 202 | FAIL |
| bogaz | high | phone | 1 | 515897 | 6.17 | 260 | FAIL |
| bogaz | high | phone | 2 | 515897 | 6.16 | 260 | FAIL |

## Look pass: what a desktop player sees (desktop detail profile, no budget gate)

Numbers are for information; nothing here is held to the iPhone budgets. Look at the frames in `look_<preset>/` and at the golden side-by-sides.

| scenario | frame | preset | profile | 3D scale | MSAA | post AA | aniso | primitives | draws | ms avg | note |
|---|---|---|---|---|---|---|---|---|---|---|---|
| tod_tracks | bogaz_day | high | desktop | 1.0 | 2 | off | 16 | 475457 | 304 | 4.022 |  |
| tod_tracks | bogaz_night | high | desktop | 1.0 | 2 | off | 16 | 540249 | 370 | 4.494 |  |

## Golden frame comparison (tripwires; the picture decides)

Side-by-sides (golden left, this run right) and `golden_report.json` are in each folder. Rules: docs/quality/GOLDEN_FRAMES.md.

| preset | profile | ok | range broken | candidate missing | unlit | golden unavailable | folder | ranges |
|---|---|---|---|---|---|---|---|---|
| high | desktop | 0 | 2 | 9 | 0 | 0 | `golden_high/` | provisional |

While the manifest's ranges are provisional this table does not count as a failure; once re-baselined, a broken range, an unlit candidate, an unverifiable golden or a missing report does. "candidate missing" is a golden frame this run did not capture (quick mode has no sunset): look at the look table for captures that were asked for and are missing.

## Prioritised defects (worst first)

1. bogaz launch run 2 high: 515897 primitives / 260 draws (115 % of budget)
2. bogaz launch run 1 high: 515897 primitives / 260 draws (115 % of budget)
3. bogaz launch run 2 low: 262703 primitives / 202 draws (114 % of budget)
4. bogaz launch run 1 low: 262703 primitives / 202 draws (114 % of budget)

Visual defects are not detected automatically: look at every contact sheet before scoring (CLAUDE.md, graphics first).

## Contact sheets (real captures of this run)

- `sheet_tracks_low.jpg`
- `sheet_tracks_high.jpg`
- `sheet_look_tracks_high.jpg`

Cells over budget, missing or on the wrong profile: 4 (of which look pass 0, golden comparison 0). Paste this file into GRAPHICS_BENCHMARK.md with the date and machine.

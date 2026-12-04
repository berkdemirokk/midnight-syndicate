# GPU verification 20261204_021206 (quick mode)

Commit: `28d22d6e9a79f6377bb8083d2d1799272541dd35`.
Machine: NVIDIA GeForce RTX 5060 Ti (desktop GPU; NOT an iPhone number). Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`.
Car LOD logic gate: PASS.

Budgets: Low 230000 primitives / 230 draws, High 450000 / 500.
Profiles: the budget tables are measured on the phone detail profile (`-- --phone-profile`), the look pass on the desktop detail profile (what a desktop player sees). Each row names its profile and preset; "not confirmed" means the capture left no record of it.

## Chase view 10 s after GO (tod_tracks)

| track | tod | preset | profile | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|---|
| city | day | low | phone | 167945 | 184 | 3.564 | 4.859 | PASS |
| city | night | low | phone | 150871 | 182 | 3.473 | 4.4 | PASS |
| maslak | day | low | phone | 129749 | 159 | 3.489 | 4.655 | PASS |
| maslak | night | low | phone | 127731 | 159 | 3.719 | 5.839 | PASS |
| bogaz | day | low | phone | 191931 | 210 | 4.007 | 5.364 | PASS |
| bogaz | night | low | phone | 192371 | 214 | 4.142 | 6.303 | PASS |
| galata | day | low | phone | 185788 | 203 | 3.473 | 4.663 | PASS |
| galata | night | low | phone | 184504 | 203 | 3.706 | 4.991 | PASS |
| yildirim | day | low | phone | 143331 | 181 | 3.4 | 4.362 | PASS |
| yildirim | night | low | phone | 140992 | 180 | 3.789 | 6.064 | PASS |
| dolapdere | day | low | phone | 128722 | 197 | 3.56 | 5.13 | PASS |
| dolapdere | night | low | phone | 124816 | 194 | 3.485 | 4.535 | PASS |
| taksim | day | low | phone | 143507 | 189 | 4.446 | 6.238 | PASS |
| taksim | night | low | phone | 140877 | 188 | 3.973 | 5.112 | PASS |
| nisantasi | day | low | phone | 116892 | 140 | 3.236 | 4.175 | PASS |
| nisantasi | night | low | phone | 115393 | 139 | 3.275 | 4.082 | PASS |
| city | day | high | phone (not confirmed) | - | - | - | - | MISSING |
| city | night | high | phone (not confirmed) | - | - | - | - | MISSING |
| maslak | day | high | phone (not confirmed) | - | - | - | - | MISSING |
| maslak | night | high | phone (not confirmed) | - | - | - | - | MISSING |
| bogaz | day | high | phone (not confirmed) | - | - | - | - | MISSING |
| bogaz | night | high | phone (not confirmed) | - | - | - | - | MISSING |
| galata | day | high | phone (not confirmed) | - | - | - | - | MISSING |
| galata | night | high | phone (not confirmed) | - | - | - | - | MISSING |
| yildirim | day | high | phone (not confirmed) | - | - | - | - | MISSING |
| yildirim | night | high | phone (not confirmed) | - | - | - | - | MISSING |
| dolapdere | day | high | phone (not confirmed) | - | - | - | - | MISSING |
| dolapdere | night | high | phone (not confirmed) | - | - | - | - | MISSING |
| taksim | day | high | phone (not confirmed) | - | - | - | - | MISSING |
| taksim | night | high | phone (not confirmed) | - | - | - | - | MISSING |
| nisantasi | day | high | phone (not confirmed) | - | - | - | - | MISSING |
| nisantasi | night | high | phone (not confirmed) | - | - | - | - | MISSING |

## Prioritised defects (worst first)

1. yildirim night high: capture missing (see its log)
2. yildirim day high: capture missing (see its log)
3. taksim night high: capture missing (see its log)
4. taksim day high: capture missing (see its log)
5. nisantasi night high: capture missing (see its log)
6. nisantasi day high: capture missing (see its log)
7. maslak night high: capture missing (see its log)
8. maslak day high: capture missing (see its log)
9. galata night high: capture missing (see its log)
10. galata day high: capture missing (see its log)
11. dolapdere night high: capture missing (see its log)
12. dolapdere day high: capture missing (see its log)
13. city night high: capture missing (see its log)
14. city day high: capture missing (see its log)
15. bogaz night high: capture missing (see its log)
16. bogaz day high: capture missing (see its log)

Visual defects are not detected automatically: look at every contact sheet before scoring (CLAUDE.md, graphics first).

## Contact sheets (real captures of this run)

- `sheet_tracks_low.jpg`
- `sheet_tracks_high.jpg`
- `before_after_bogaz_day_low.jpg`
- `before_after_bogaz_night_low.jpg`
- `before_after_city_day_low.jpg`
- `before_after_city_night_low.jpg`
- `before_after_dolapdere_day_low.jpg`
- `before_after_dolapdere_night_low.jpg`
- `before_after_galata_day_low.jpg`
- `before_after_galata_night_low.jpg`
- `before_after_maslak_day_low.jpg`
- `before_after_maslak_night_low.jpg`
- `before_after_nisantasi_day_low.jpg`
- `before_after_nisantasi_night_low.jpg`
- `before_after_taksim_day_low.jpg`
- `before_after_taksim_night_low.jpg`
- `before_after_yildirim_day_low.jpg`
- `before_after_yildirim_night_low.jpg`

Cells over budget, missing or on the wrong profile: 16 (of which look pass 0, golden comparison 0). Paste this file into GRAPHICS_BENCHMARK.md with the date and machine.

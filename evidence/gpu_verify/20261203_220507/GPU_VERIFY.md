# GPU verification 20261203_220507 (quick mode)

Commit: `a285523ed52f8e170c741f4b6eb7e4b595729474`.
Machine: NVIDIA GeForce RTX 5060 Ti (desktop GPU; NOT an iPhone number). Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`.
Car LOD logic gate: PASS.

Budgets: Low 230000 primitives / 230 draws, High 450000 / 500.
Profiles: the budget tables are measured on the phone detail profile (`-- --phone-profile`), the look pass on the desktop detail profile (what a desktop player sees). Each row names its profile and preset; "not confirmed" means the capture left no record of it.

## Chase view 10 s after GO (tod_tracks)

| track | tod | preset | profile | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|---|
| city | day | low | phone | 173586 | 184 | 8.152 | 11.06 | PASS |
| city | night | low | phone | 171534 | 183 | 7.957 | 16.214 | PASS |
| maslak | day | low | phone | 141842 | 161 | 8.338 | 11.201 | PASS |
| maslak | night | low | phone | 140164 | 161 | 7.879 | 11.09 | PASS |
| bogaz | day | low | phone | 201833 | 213 | 8.187 | 11.305 | PASS |
| bogaz | night | low | phone | 197922 | 217 | 10.249 | 13.21 | PASS |
| galata | day | low | phone | 189113 | 203 | 7.603 | 10.165 | PASS |
| galata | night | low | phone | 187819 | 203 | 7.635 | 10.214 | PASS |
| yildirim | day | low | phone | 131213 | 178 | 7.967 | 26.829 | PASS |
| yildirim | night | low | phone | 128947 | 176 | 4.789 | 5.695 | PASS |
| dolapdere | day | low | phone | 129791 | 192 | 8.669 | 11.658 | PASS |
| dolapdere | night | low | phone | 125844 | 189 | 8.447 | 11.72 | PASS |
| taksim | day | low | phone | 153418 | 209 | 9.633 | 13.176 | PASS |
| taksim | night | low | phone | 145443 | 199 | 7.825 | 10.689 | PASS |
| nisantasi | day | low | phone | 120906 | 151 | 7.108 | 9.891 | PASS |
| nisantasi | night | low | phone | 118336 | 141 | 4.954 | 6.846 | PASS |

## Race start peak, all passes (car_launch, night, 5 rivals)

| track | preset | profile | run | peak primitives | at s | peak draws | verdict |
|---|---|---|---|---|---|---|---|
| city | low | phone | 1 | 176371 | 0.20 | 219 | PASS |
| maslak | low | phone | 1 | 166329 | 1.05 | 194 | PASS |
| bogaz | low | phone | 1 | 243063 | 1.56 | 198 | FAIL |
| galata | low | phone | 1 | 187017 | 8.45 | 175 | PASS |
| yildirim | low | phone | 1 | 166583 | 9.19 | 137 | PASS |
| dolapdere | low | phone | 1 | 141735 | 6.65 | 206 | PASS |
| taksim | low | phone | 1 | 171452 | 0.71 | 218 | PASS |
| nisantasi | low | phone | 1 | 141370 | 0.99 | 204 | PASS |

## Prioritised defects (worst first)

1. bogaz launch run 1 low: 243063 primitives / 198 draws (106 % of budget)

Visual defects are not detected automatically: look at every contact sheet before scoring (CLAUDE.md, graphics first).

## Contact sheets (real captures of this run)

- `sheet_tracks_low.jpg`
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

Cells over budget, missing or on the wrong profile: 1 (of which look pass 0, golden comparison 0). Paste this file into GRAPHICS_BENCHMARK.md with the date and machine.

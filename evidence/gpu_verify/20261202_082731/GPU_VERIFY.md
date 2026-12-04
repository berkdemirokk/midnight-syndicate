# GPU verification 20261202_082731 (quick mode)

Commit: `a0362056c9cb1978e35e7a65f03cc17d07817a5d` (game/ has uncommitted changes).
Machine: NVIDIA GeForce RTX 5060 Ti (desktop GPU; NOT an iPhone number). Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`.
Car LOD logic gate: PASS.

Budgets: Low 230000 primitives / 230 draws, High 450000 / 500.

## Chase view 10 s after GO (tod_tracks)

| track | tod | preset | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|
| city | day | low | 190904 | 209 | 3.763 | 5.703 | PASS |
| city | night | low | 171882 | 206 | 3.512 | 5.03 | PASS |
| maslak | day | low | 156045 | 183 | 4.412 | 6.827 | PASS |
| maslak | night | low | 154395 | 183 | 4.49 | 6.049 | PASS |
| bogaz | day | low | 230934 | 246 | 4.693 | 7.702 | FAIL |
| bogaz | night | low | 231352 | 250 | 4.755 | 7.799 | FAIL |
| galata | day | low | 197757 | 217 | 4.354 | 7.086 | PASS |
| galata | night | low | 196905 | 220 | 4.764 | 8.728 | PASS |
| yildirim | day | low | 157366 | 202 | 4.263 | 7.597 | PASS |
| yildirim | night | low | 137669 | 196 | 4.458 | 7.908 | PASS |
| dolapdere | day | low | 149833 | 208 | 4.919 | 7.754 | PASS |
| dolapdere | night | low | 146684 | 208 | 4.737 | 8.108 | PASS |
| taksim | day | low | 154752 | 234 | 4.35 | 8.343 | FAIL |
| taksim | night | low | 152130 | 236 | 4.66 | 7.98 | FAIL |
| nisantasi | day | low | 138438 | 163 | 4.422 | 7.446 | PASS |
| nisantasi | night | low | 136850 | 163 | 4.281 | 7.938 | PASS |
| city | day | high | 304244 | 363 | 3.381 | 6.038 | PASS |
| city | night | high | 330005 | 400 | 7.548 | 10.21 | PASS |
| maslak | day | high | 231391 | 277 | 3.362 | 5.762 | PASS |
| maslak | night | high | 256108 | 301 | 3.338 | 4.369 | PASS |
| bogaz | day | high | 390017 | 324 | 3.415 | 4.687 | PASS |
| bogaz | night | high | 412748 | 368 | 3.451 | 5.538 | PASS |
| galata | day | high | 339136 | 375 | 3.103 | 4.778 | PASS |
| galata | night | high | 408316 | 431 | 4.794 | 9.6 | PASS |
| yildirim | day | high | 367825 | 314 | 4.782 | 11.238 | PASS |
| yildirim | night | high | 337321 | 372 | 5.945 | 17.049 | PASS |
| dolapdere | day | high | 319057 | 317 | 4.178 | 7.568 | PASS |
| dolapdere | night | high | 294739 | 360 | 3.441 | 5.835 | PASS |
| taksim | day | high | 315154 | 377 | 3.455 | 4.818 | PASS |
| taksim | night | high | 297524 | 411 | 3.58 | 5.101 | PASS |
| nisantasi | day | high | 290346 | 267 | 3.187 | 5.063 | PASS |
| nisantasi | night | high | 300622 | 345 | 3.445 | 6.397 | PASS |

## Race start peak, all passes (car_launch, night, 5 rivals)

| track | preset | run | peak primitives | at s | peak draws | verdict |
|---|---|---|---|---|---|---|
| city | low | 1 | 190348 | 0.56 | 220 | PASS |
| maslak | low | 1 | 180631 | 1.03 | 194 | PASS |
| bogaz | low | 1 | 284358 | 3.00 | 288 | FAIL |
| galata | low | 1 | 200805 | 9.55 | 189 | PASS |
| yildirim | low | 1 | 176895 | 8.00 | 123 | PASS |
| dolapdere | low | 1 | 160414 | 5.56 | 199 | PASS |
| taksim | low | 1 | 180015 | 0.25 | 279 | FAIL |
| nisantasi | low | 1 | 159494 | 3.47 | 194 | PASS |
| city | high | 1 | 396540 | 2.23 | 305 | PASS |
| maslak | high | 1 | 365641 | 1.06 | 234 | PASS |
| bogaz | high | 1 | 525711 | 1.52 | 341 | FAIL |
| galata | high | 1 | 466757 | 5.59 | 252 | FAIL |
| yildirim | high | 1 | 469578 | 7.26 | 155 | FAIL |
| dolapdere | high | 1 | 349045 | 1.53 | 263 | PASS |
| taksim | high | 1 | 380823 | 0.76 | 341 | PASS |
| nisantasi | high | 1 | 365542 | 0.59 | 300 | PASS |

## Prioritised defects (worst first)

1. bogaz launch run 1 low: 284358 primitives / 288 draws (125 % of budget)
2. taksim launch run 1 low: 180015 primitives / 279 draws (121 % of budget)
3. bogaz launch run 1 high: 525711 primitives / 341 draws (117 % of budget)
4. bogaz night low: 231352 primitives / 250 draws (109 % of budget)
5. bogaz day low: 230934 primitives / 246 draws (107 % of budget)
6. yildirim launch run 1 high: 469578 primitives / 155 draws (104 % of budget)
7. galata launch run 1 high: 466757 primitives / 252 draws (104 % of budget)
8. taksim night low: 152130 primitives / 236 draws (103 % of budget)
9. taksim day low: 154752 primitives / 234 draws (102 % of budget)

Visual defects are not detected automatically: look at every contact sheet before scoring (CLAUDE.md, graphics first).

## Contact sheets (real captures of this run)

- `sheet_tracks_low.jpg`
- `sheet_tracks_high.jpg`

Cells over budget or missing: 9. Paste this file into GRAPHICS_BENCHMARK.md with the date and machine.

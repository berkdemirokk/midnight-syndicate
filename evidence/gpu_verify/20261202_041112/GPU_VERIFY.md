# GPU verification 20261202_041112 (quick mode)

Commit: `443dd9ca4de960afa39b548b23853303e84c2dad`.
Machine: NVIDIA GeForce RTX 5060 Ti (desktop GPU; NOT an iPhone number). Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`.
Car LOD logic gate: PASS.

Budgets: Low 230000 primitives / 230 draws, High 450000 / 500.

## Chase view 10 s after GO (tod_tracks)

| track | tod | preset | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|
| city | day | low | 186524 | 207 | 3.672 | 4.78 | PASS |
| city | night | low | 186398 | 210 | 2.269 | 3.222 | PASS |
| maslak | day | low | 153363 | 183 | 2.257 | 3.295 | PASS |
| maslak | night | low | 151695 | 183 | 2.257 | 3.166 | PASS |
| bogaz | day | low | 240143 | 240 | 2.714 | 5.078 | FAIL |
| bogaz | night | low | 240495 | 246 | 3.247 | 4.991 | FAIL |
| galata | day | low | 195275 | 217 | 3.262 | 4.843 | PASS |
| galata | night | low | 193933 | 217 | 2.9 | 4.738 | PASS |
| yildirim | day | low | 154790 | 202 | 2.134 | 3.262 | PASS |
| yildirim | night | low | 152570 | 201 | 2.136 | 3.323 | PASS |
| dolapdere | day | low | 150037 | 214 | 2.363 | 3.484 | PASS |
| dolapdere | night | low | 146563 | 213 | 2.352 | 3.323 | PASS |
| taksim | day | low | 148175 | 240 | 2.79 | 4.946 | FAIL |
| taksim | night | low | 145453 | 239 | 3.234 | 4.905 | FAIL |
| nisantasi | day | low | 140038 | 164 | 2.382 | 5.289 | PASS |
| nisantasi | night | low | 138436 | 165 | 3.199 | 5.187 | PASS |
| city | day | high | 300029 | 362 | 2.724 | 3.623 | PASS |
| city | night | high | 325476 | 401 | 2.924 | 3.92 | PASS |
| maslak | day | high | 226400 | 277 | 2.943 | 4.265 | PASS |
| maslak | night | high | 251551 | 301 | 2.826 | 3.999 | PASS |
| bogaz | day | high | 386207 | 321 | 2.732 | 3.915 | PASS |
| bogaz | night | high | 408191 | 365 | 2.971 | 4.219 | PASS |
| galata | day | high | 358553 | 375 | 2.761 | 6.916 | PASS |
| galata | night | high | 428889 | 434 | 2.954 | 3.841 | PASS |
| yildirim | day | high | 341372 | 313 | 2.833 | 4.128 | PASS |
| yildirim | night | high | 332237 | 376 | 2.904 | 3.964 | PASS |
| dolapdere | day | high | 327636 | 324 | 2.977 | 3.98 | PASS |
| dolapdere | night | high | 310361 | 381 | 3.281 | 4.755 | PASS |
| taksim | day | high | 316256 | 364 | 2.865 | 3.891 | PASS |
| taksim | night | high | 290382 | 387 | 3.209 | 4.49 | PASS |
| nisantasi | day | high | 329617 | 299 | 2.75 | 3.921 | PASS |
| nisantasi | night | high | 322904 | 352 | 2.986 | 4.224 | PASS |

## Prioritised defects (worst first)

1. bogaz night low: 240495 primitives / 246 draws (107 % of budget)
2. bogaz day low: 240143 primitives / 240 draws (104 % of budget)
3. taksim day low: 148175 primitives / 240 draws (104 % of budget)
4. taksim night low: 145453 primitives / 239 draws (104 % of budget)

Visual defects are not detected automatically: look at every contact sheet before scoring (CLAUDE.md, graphics first).

## Contact sheets (real captures of this run)

- `sheet_tracks_low.jpg`
- `sheet_tracks_high.jpg`

Cells over budget or missing: 4. Paste this file into GRAPHICS_BENCHMARK.md with the date and machine.

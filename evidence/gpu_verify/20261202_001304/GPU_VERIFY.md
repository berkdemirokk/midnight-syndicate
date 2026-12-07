# GPU verification 20261202_001304 (quick mode)

Commit: `f2bfbd97dbfee23d9078743ed6d47aa23e9f4097`.
Machine: NVIDIA GeForce RTX 5060 Ti (desktop GPU; NOT an iPhone number). Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`.
Car LOD logic gate: PASS.

Budgets: Low 230000 primitives / 230 draws, High 450000 / 500.

## Chase view 10 s after GO (tod_tracks)

| track | tod | preset | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|
| city | day | low | 221906 | 223 | 2.847 | 5.247 | PASS |
| city | night | low | 202825 | 223 | 2.367 | 3.212 | PASS |
| maslak | day | low | 193496 | 198 | 2.321 | 3.554 | PASS |
| maslak | night | low | 191828 | 198 | 3.038 | 4.447 | PASS |
| bogaz | day | low | 313231 | 260 | 3.799 | 5.539 | FAIL |
| bogaz | night | low | 309392 | 267 | 6.839 | 9.293 | FAIL |
| galata | day | low | 221231 | 230 | 2.942 | 5.559 | PASS |
| galata | night | low | 219897 | 229 | 3.666 | 5.501 | PASS |
| yildirim | day | low | 165557 | 209 | 2.189 | 3.224 | PASS |
| yildirim | night | low | 163062 | 205 | 2.217 | 3.081 | PASS |
| dolapdere | day | low | 170688 | 229 | 2.767 | 4.534 | PASS |
| dolapdere | night | low | 167214 | 228 | 2.65 | 3.684 | PASS |
| taksim | day | low | 175580 | 256 | 2.429 | 3.476 | FAIL |
| taksim | night | low | 172858 | 255 | 2.558 | 4.182 | FAIL |
| nisantasi | day | low | 160555 | 181 | 2.909 | 5.087 | PASS |
| nisantasi | night | low | 158953 | 180 | 3.267 | 5.014 | PASS |
| city | day | high | 367973 | 374 | 2.773 | 3.821 | PASS |
| city | night | high | 428443 | 422 | 3.057 | 4.068 | PASS |
| maslak | day | high | 292474 | 292 | 2.692 | 3.67 | PASS |
| maslak | night | high | 345379 | 322 | 6.605 | 10.108 | PASS |
| bogaz | day | high | 458565 | 340 | 3.493 | 5.361 | FAIL |
| bogaz | night | high | 599063 | 396 | 4.143 | 6.336 | FAIL |
| galata | day | high | 371442 | 383 | 3.564 | 4.793 | PASS |
| galata | night | high | 554174 | 438 | 7.232 | 10.48 | FAIL |
| yildirim | day | high | 420831 | 323 | 6.681 | 10.673 | PASS |
| yildirim | night | high | 382322 | 356 | 6.987 | 10.902 | PASS |
| dolapdere | day | high | 357676 | 336 | 6.624 | 9.744 | PASS |
| dolapdere | night | high | 351464 | 405 | 12.942 | 192.63 | PASS |
| taksim | day | high | 376402 | 378 | 8.994 | 11.636 | PASS |
| taksim | night | high | 353268 | 411 | 8.623 | 13.224 | PASS |
| nisantasi | day | high | 362132 | 318 | 7.214 | 10.565 | PASS |
| nisantasi | night | high | 367982 | 382 | 7.531 | 11.308 | PASS |

## Race start peak, all passes (car_launch, night, 5 rivals)

| track | preset | run | peak primitives | at s | peak draws | verdict |
|---|---|---|---|---|---|---|
| city | low | 1 | 222581 | 2.28 | 246 | FAIL |
| maslak | low | 1 | 217484 | 1.03 | 209 | PASS |
| bogaz | low | 1 | 353860 | 3.29 | 306 | FAIL |
| galata | low | 1 | 238959 | 5.20 | 171 | FAIL |
| yildirim | low | 1 | 181791 | 8.26 | 142 | PASS |
| dolapdere | low | 1 | 189927 | 2.04 | 285 | FAIL |
| taksim | low | 1 | 192762 | 1.10 | 271 | FAIL |
| nisantasi | low | 1 | 172003 | 0.90 | 218 | PASS |
| city | high | 1 | 509464 | 0.23 | 304 | FAIL |
| maslak | high | 1 | 476774 | 0.95 | 251 | FAIL |
| bogaz | high | 1 | 735129 | 0.79 | 353 | FAIL |
| galata | high | 1 | 601936 | 5.23 | 241 | FAIL |
| yildirim | high | 1 | 521943 | 8.09 | 200 | FAIL |
| dolapdere | high | 1 | 466536 | 0.90 | 359 | FAIL |
| taksim | high | 1 | 437100 | 0.56 | 332 | PASS |
| nisantasi | high | 1 | 444573 | 0.53 | 299 | PASS |

## Barcelona city pack (barcelona_tracks)

| frame | preset | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|
| bcn_eixample_night_gameplay | high | 342457 | 284 | 4.834 | 7.985 | PASS |
| bcn_eixample_night_gameplay_low | low | 192435 | 169 | 4.222 | 6.546 | PASS |
| bcn_eixample_night_grid | high | 1131258 | 582 | 6.563 | 9.967 | FAIL |
| bcn_eixample_night_grid_low | low | 775955 | 486 | 3.638 | 7.127 | FAIL |
| bcn_eixample_night_line25 | high | 107241 | 115 | 2.887 | 4.63 | PASS |
| bcn_eixample_night_line25_low | low | 83423 | 82 | 1.739 | 3.243 | PASS |
| bcn_eixample_night_line50 | high | 103142 | 102 | 2.402 | 4.635 | PASS |
| bcn_eixample_night_line50_low | low | 77138 | 59 | 1.616 | 3.053 | PASS |
| bcn_eixample_night_line75 | high | 124404 | 135 | 2.346 | 4.019 | PASS |
| bcn_eixample_night_line75_low | low | 98183 | 93 | 1.703 | 3.376 | PASS |
| bcn_eixample_night_street | high | 220714 | 181 | 14.397 | 31.457 | PASS |
| bcn_eixample_night_street_low | low | 164270 | 104 | 13.698 | 16.926 | PASS |
| bcn_garraf_night_gameplay | high | 378616 | 247 | 5.017 | 8.008 | PASS |
| bcn_garraf_night_gameplay_low | low | 203597 | 156 | 5.165 | 7.397 | PASS |
| bcn_garraf_night_grid | high | 1113873 | 575 | 6.367 | 9.77 | FAIL |
| bcn_garraf_night_grid_low | low | 752794 | 495 | 2.892 | 5.869 | FAIL |
| bcn_garraf_night_line25 | high | 122898 | 131 | 2.829 | 6.455 | PASS |
| bcn_garraf_night_line25_low | low | 98049 | 91 | 1.281 | 2.437 | PASS |
| bcn_garraf_night_line50 | high | 79500 | 121 | 2.201 | 3.721 | PASS |
| bcn_garraf_night_line50_low | low | 51275 | 59 | 1.343 | 2.732 | PASS |
| bcn_garraf_night_line75 | high | 82122 | 121 | 2.165 | 4.312 | PASS |
| bcn_garraf_night_line75_low | low | 54084 | 69 | 1.455 | 2.518 | PASS |
| bcn_garraf_night_street | high | 350372 | 198 | 5.16 | 21.394 | PASS |
| bcn_garraf_night_street_low | low | 208666 | 121 | 2.718 | 16.547 | PASS |
| bcn_montjuic_night_gameplay | high | 324400 | 252 | 5.44 | 8.791 | PASS |
| bcn_montjuic_night_gameplay_low | low | 154780 | 151 | 3.83 | 6.079 | PASS |
| bcn_montjuic_night_grid | high | 311639 | 205 | 4.863 | 9.285 | PASS |
| bcn_montjuic_night_grid_low | low | 142361 | 103 | 3.558 | 6.163 | PASS |
| bcn_montjuic_night_line25 | high | 74404 | 65 | 2.581 | 5.158 | PASS |
| bcn_montjuic_night_line25_low | low | 62348 | 44 | 1.615 | 3.661 | PASS |
| bcn_montjuic_night_line50 | high | 66711 | 96 | 7.291 | 283.778 | PASS |
| bcn_montjuic_night_line50_low | low | 53808 | 50 | 1.519 | 2.555 | PASS |
| bcn_montjuic_night_line75 | high | 97247 | 129 | 2.489 | 5.687 | PASS |
| bcn_montjuic_night_line75_low | low | 80295 | 78 | 1.863 | 3.558 | PASS |
| bcn_montjuic_night_street | high | 184570 | 146 | 3.236 | 19.766 | PASS |
| bcn_montjuic_night_street_low | low | 116276 | 67 | 2.424 | 20.768 | PASS |
| bcn_sitges_night_gameplay | high | 438138 | 257 | 7.389 | 12.016 | PASS |
| bcn_sitges_night_gameplay_low | low | 184450 | 147 | 4.694 | 6.674 | PASS |
| bcn_sitges_night_grid | high | 296602 | 183 | 4.764 | 8.471 | PASS |
| bcn_sitges_night_grid_low | low | 123983 | 88 | 3.546 | 6.646 | PASS |
| bcn_sitges_night_line25 | high | 99615 | 127 | 2.245 | 4.645 | PASS |
| bcn_sitges_night_line25_low | low | 62890 | 78 | 1.474 | 2.708 | PASS |
| bcn_sitges_night_line50 | high | 61194 | 76 | 1.992 | 3.358 | PASS |
| bcn_sitges_night_line50_low | low | 35800 | 36 | 1.271 | 2.21 | PASS |
| bcn_sitges_night_line75 | high | 142438 | 177 | 2.754 | 5.092 | PASS |
| bcn_sitges_night_line75_low | low | 100757 | 127 | 1.656 | 2.949 | PASS |
| bcn_sitges_night_street | high | 286660 | 158 | 3.603 | 16.774 | PASS |
| bcn_sitges_night_street_low | low | 149616 | 74 | 2.373 | 20.31 | PASS |

## Prioritised defects (worst first)

1. bcn_eixample_night_grid_low low: 775955 primitives / 486 draws (337 % of budget)
2. bcn_garraf_night_grid_low low: 752794 primitives / 495 draws (327 % of budget)
3. bcn_eixample_night_grid high: 1131258 primitives / 582 draws (251 % of budget)
4. bcn_garraf_night_grid high: 1113873 primitives / 575 draws (248 % of budget)
5. bogaz launch run 1 high: 735129 primitives / 353 draws (163 % of budget)
6. bogaz launch run 1 low: 353860 primitives / 306 draws (154 % of budget)
7. bogaz day low: 313231 primitives / 260 draws (136 % of budget)
8. bogaz night low: 309392 primitives / 267 draws (135 % of budget)
9. galata launch run 1 high: 601936 primitives / 241 draws (134 % of budget)
10. bogaz night high: 599063 primitives / 396 draws (133 % of budget)
11. dolapdere launch run 1 low: 189927 primitives / 285 draws (124 % of budget)
12. galata night high: 554174 primitives / 438 draws (123 % of budget)
13. taksim launch run 1 low: 192762 primitives / 271 draws (118 % of budget)
14. yildirim launch run 1 high: 521943 primitives / 200 draws (116 % of budget)
15. city launch run 1 high: 509464 primitives / 304 draws (113 % of budget)
16. taksim day low: 175580 primitives / 256 draws (111 % of budget)
17. taksim night low: 172858 primitives / 255 draws (111 % of budget)
18. city launch run 1 low: 222581 primitives / 246 draws (107 % of budget)
19. maslak launch run 1 high: 476774 primitives / 251 draws (106 % of budget)
20. galata launch run 1 low: 238959 primitives / 171 draws (104 % of budget)
21. dolapdere launch run 1 high: 466536 primitives / 359 draws (104 % of budget)
22. bogaz day high: 458565 primitives / 340 draws (102 % of budget)

Visual defects are not detected automatically: look at every contact sheet before scoring (CLAUDE.md, graphics first).

## Contact sheets (real captures of this run)

- `sheet_tracks_low.jpg`
- `sheet_garage_low.jpg`
- `sheet_tracks_high.jpg`
- `sheet_garage_high.jpg`

Cells over budget or missing: 22. Paste this file into GRAPHICS_BENCHMARK.md with the date and machine.

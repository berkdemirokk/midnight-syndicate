# GPU verification 20261202_075736 (quick mode)

Commit: `e222b457c35d0a4abbd07515050217da792ee9d5`.
Machine: NVIDIA GeForce RTX 5060 Ti (desktop GPU; NOT an iPhone number). Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`.
Car LOD logic gate: PASS.

Budgets: Low 230000 primitives / 230 draws, High 450000 / 500.

## Chase view 10 s after GO (tod_tracks)

| track | tod | preset | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|
| city | day | low | 221914 | 223 | 2.559 | 4.797 | PASS |
| city | night | low | 218132 | 224 | 3.189 | 4.816 | PASS |
| maslak | day | low | 193504 | 198 | 2.217 | 3.08 | PASS |
| maslak | night | low | 191836 | 198 | 2.22 | 3.517 | PASS |
| bogaz | day | low | 313287 | 260 | 3.713 | 5.228 | FAIL |
| bogaz | night | low | 307480 | 266 | 4.248 | 6.511 | FAIL |
| galata | day | low | 221149 | 229 | 3.846 | 6.881 | PASS |
| galata | night | low | 219825 | 229 | 4.153 | 6.097 | PASS |
| yildirim | day | low | 165837 | 211 | 5.555 | 7.699 | PASS |
| yildirim | night | low | 163617 | 210 | 3.407 | 5.546 | PASS |
| dolapdere | day | low | 170606 | 224 | 3.888 | 6.161 | PASS |
| dolapdere | night | low | 168327 | 226 | 2.478 | 3.597 | PASS |
| taksim | day | low | 179501 | 252 | 2.624 | 3.973 | FAIL |
| taksim | night | low | 176879 | 251 | 3.151 | 4.481 | FAIL |
| nisantasi | day | low | 158746 | 182 | 4.191 | 6.543 | PASS |
| nisantasi | night | low | 157035 | 180 | 3.758 | 6.577 | PASS |
| city | day | high | 368849 | 375 | 2.81 | 3.665 | PASS |
| city | night | high | 428263 | 421 | 3.268 | 4.236 | PASS |
| maslak | day | high | 292726 | 292 | 5.562 | 7.215 | PASS |
| maslak | night | high | 345353 | 322 | 5.112 | 6.734 | PASS |
| bogaz | day | high | 458525 | 340 | 3.139 | 4.219 | FAIL |
| bogaz | night | high | 607699 | 400 | 5.847 | 8.934 | FAIL |
| galata | day | high | 369184 | 378 | 2.775 | 3.744 | PASS |
| galata | night | high | 458823 | 439 | 3.603 | 9.343 | FAIL |
| yildirim | day | high | 400515 | 325 | 2.793 | 4.184 | PASS |
| yildirim | night | high | 397115 | 388 | 4.155 | 7.657 | PASS |
| dolapdere | day | high | 326573 | 324 | 8.245 | 11.391 | PASS |
| dolapdere | night | high | 327883 | 374 | 4.445 | 8.177 | PASS |
| taksim | day | high | 362983 | 392 | 3.736 | 5.365 | PASS |
| taksim | night | high | 357304 | 432 | 3.271 | 4.442 | PASS |
| nisantasi | day | high | 341905 | 279 | 3.139 | 4.456 | PASS |
| nisantasi | night | high | 368552 | 363 | 3.645 | 5.512 | PASS |

## Race start peak, all passes (car_launch, night, 5 rivals)

| track | preset | run | peak primitives | at s | peak draws | verdict |
|---|---|---|---|---|---|---|
| city | low | 1 | 222579 | 2.29 | 246 | FAIL |
| maslak | low | 1 | 217504 | 1.01 | 209 | PASS |
| bogaz | low | 1 | 351184 | 2.95 | 307 | FAIL |
| galata | low | 1 | 238985 | 5.21 | 171 | FAIL |
| yildirim | low | 1 | 181799 | 8.26 | 142 | PASS |
| dolapdere | low | 1 | 172418 | 8.70 | 201 | PASS |
| taksim | low | 1 | 198447 | 0.26 | 296 | FAIL |
| nisantasi | low | 1 | 176845 | 3.08 | 222 | PASS |
| city | high | 1 | 509484 | 0.23 | 304 | FAIL |
| maslak | high | 1 | 476794 | 0.76 | 251 | FAIL |
| bogaz | high | 1 | 735149 | 0.81 | 353 | FAIL |
| galata | high | 1 | 601423 | 5.21 | 239 | FAIL |
| yildirim | high | 1 | 517618 | 8.36 | 190 | FAIL |
| dolapdere | high | 1 | 417116 | 0.79 | 274 | PASS |
| taksim | high | 1 | 460758 | 0.76 | 352 | FAIL |
| nisantasi | high | 1 | 447098 | 0.56 | 313 | PASS |

## Barcelona city pack (barcelona_tracks)

| frame | preset | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|
| bcn_eixample_night_gameplay | high | 342465 | 283 | 2.774 | 5.234 | PASS |
| bcn_eixample_night_gameplay_low | low | 193161 | 172 | 2.004 | 3.289 | PASS |
| bcn_eixample_night_grid | high | 1135584 | 582 | 2.398 | 4.85 | FAIL |
| bcn_eixample_night_grid_low | low | 783412 | 486 | 1.475 | 1.956 | FAIL |
| bcn_eixample_night_line25 | high | 107241 | 115 | 1.502 | 2.283 | PASS |
| bcn_eixample_night_line25_low | low | 83423 | 82 | 1.048 | 1.399 | PASS |
| bcn_eixample_night_line50 | high | 103142 | 102 | 1.397 | 1.941 | PASS |
| bcn_eixample_night_line50_low | low | 77138 | 59 | 1.007 | 1.386 | PASS |
| bcn_eixample_night_line75 | high | 124404 | 135 | 1.501 | 2.281 | PASS |
| bcn_eixample_night_line75_low | low | 98183 | 93 | 1.03 | 1.36 | PASS |
| bcn_eixample_night_street | high | 219310 | 181 | 13.682 | 16.843 | PASS |
| bcn_eixample_night_street_low | low | 145739 | 91 | 13.48 | 16.902 | PASS |
| bcn_garraf_night_gameplay | high | 369221 | 245 | 2.72 | 3.905 | PASS |
| bcn_garraf_night_gameplay_low | low | 193351 | 155 | 2.448 | 3.809 | PASS |
| bcn_garraf_night_grid | high | 1113761 | 575 | 2.273 | 4.304 | FAIL |
| bcn_garraf_night_grid_low | low | 768476 | 495 | 1.43 | 1.849 | FAIL |
| bcn_garraf_night_line25 | high | 122898 | 131 | 1.322 | 2.872 | PASS |
| bcn_garraf_night_line25_low | low | 98049 | 91 | 1.012 | 1.467 | PASS |
| bcn_garraf_night_line50 | high | 79500 | 121 | 1.39 | 1.917 | PASS |
| bcn_garraf_night_line50_low | low | 51275 | 59 | 1.017 | 1.38 | PASS |
| bcn_garraf_night_line75 | high | 82122 | 121 | 1.4 | 1.929 | PASS |
| bcn_garraf_night_line75_low | low | 54084 | 69 | 1.043 | 1.448 | PASS |
| bcn_garraf_night_street | high | 349428 | 196 | 2.232 | 13.254 | PASS |
| bcn_garraf_night_street_low | low | 208666 | 120 | 1.427 | 11.091 | PASS |
| bcn_montjuic_night_gameplay | high | 322904 | 251 | 2.849 | 4.173 | PASS |
| bcn_montjuic_night_gameplay_low | low | 153298 | 151 | 2.005 | 2.814 | PASS |
| bcn_montjuic_night_grid | high | 311639 | 205 | 2.094 | 3.794 | PASS |
| bcn_montjuic_night_grid_low | low | 142361 | 103 | 1.407 | 1.894 | PASS |
| bcn_montjuic_night_line25 | high | 74404 | 65 | 1.232 | 1.892 | PASS |
| bcn_montjuic_night_line25_low | low | 62348 | 44 | 0.935 | 1.347 | PASS |
| bcn_montjuic_night_line50 | high | 66711 | 96 | 1.249 | 1.682 | PASS |
| bcn_montjuic_night_line50_low | low | 53808 | 50 | 0.929 | 1.453 | PASS |
| bcn_montjuic_night_line75 | high | 97247 | 129 | 1.386 | 1.941 | PASS |
| bcn_montjuic_night_line75_low | low | 80295 | 78 | 1.008 | 1.308 | PASS |
| bcn_montjuic_night_street | high | 184106 | 146 | 2.147 | 13.64 | PASS |
| bcn_montjuic_night_street_low | low | 116276 | 67 | 1.211 | 11.138 | PASS |
| bcn_sitges_night_gameplay | high | 438146 | 257 | 2.781 | 3.897 | PASS |
| bcn_sitges_night_gameplay_low | low | 185457 | 148 | 1.878 | 3.085 | PASS |
| bcn_sitges_night_grid | high | 296602 | 183 | 4.357 | 6.433 | PASS |
| bcn_sitges_night_grid_low | low | 123983 | 88 | 1.352 | 1.85 | PASS |
| bcn_sitges_night_line25 | high | 99615 | 127 | 2.197 | 3.365 | PASS |
| bcn_sitges_night_line25_low | low | 62890 | 78 | 1.044 | 1.473 | PASS |
| bcn_sitges_night_line50 | high | 61194 | 76 | 2.058 | 4.25 | PASS |
| bcn_sitges_night_line50_low | low | 35800 | 36 | 0.951 | 1.385 | PASS |
| bcn_sitges_night_line75 | high | 142438 | 177 | 1.574 | 2.519 | PASS |
| bcn_sitges_night_line75_low | low | 100757 | 127 | 0.961 | 1.368 | PASS |
| bcn_sitges_night_street | high | 286660 | 158 | 3.606 | 20.758 | PASS |
| bcn_sitges_night_street_low | low | 147923 | 73 | 1.274 | 11.046 | PASS |

## Prioritised defects (worst first)

1. bcn_eixample_night_grid_low low: 783412 primitives / 486 draws (341 % of budget)
2. bcn_garraf_night_grid_low low: 768476 primitives / 495 draws (334 % of budget)
3. bcn_eixample_night_grid high: 1135584 primitives / 582 draws (252 % of budget)
4. bcn_garraf_night_grid high: 1113761 primitives / 575 draws (248 % of budget)
5. bogaz launch run 1 high: 735149 primitives / 353 draws (163 % of budget)
6. bogaz launch run 1 low: 351184 primitives / 307 draws (153 % of budget)
7. bogaz day low: 313287 primitives / 260 draws (136 % of budget)
8. bogaz night high: 607699 primitives / 400 draws (135 % of budget)
9. bogaz night low: 307480 primitives / 266 draws (134 % of budget)
10. galata launch run 1 high: 601423 primitives / 239 draws (134 % of budget)
11. taksim launch run 1 low: 198447 primitives / 296 draws (129 % of budget)
12. yildirim launch run 1 high: 517618 primitives / 190 draws (115 % of budget)
13. city launch run 1 high: 509484 primitives / 304 draws (113 % of budget)
14. taksim day low: 179501 primitives / 252 draws (110 % of budget)
15. taksim night low: 176879 primitives / 251 draws (109 % of budget)
16. city launch run 1 low: 222579 primitives / 246 draws (107 % of budget)
17. maslak launch run 1 high: 476794 primitives / 251 draws (106 % of budget)
18. galata launch run 1 low: 238985 primitives / 171 draws (104 % of budget)
19. taksim launch run 1 high: 460758 primitives / 352 draws (102 % of budget)
20. galata night high: 458823 primitives / 439 draws (102 % of budget)
21. bogaz day high: 458525 primitives / 340 draws (102 % of budget)

Visual defects are not detected automatically: look at every contact sheet before scoring (CLAUDE.md, graphics first).

## Contact sheets (real captures of this run)

- `sheet_tracks_low.jpg`
- `sheet_garage_low.jpg`
- `sheet_tracks_high.jpg`
- `sheet_garage_high.jpg`

Cells over budget or missing: 21. Paste this file into GRAPHICS_BENCHMARK.md with the date and machine.

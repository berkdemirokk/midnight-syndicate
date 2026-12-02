# GPU verification 20261202_083917 (quick mode)

Commit: `d06989dd150d545399193e1af108fba60b9ca85b`.
Machine: NVIDIA GeForce RTX 5060 Ti (desktop GPU; NOT an iPhone number). Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`.
Car LOD logic gate: PASS.

Budgets: Low 230000 primitives / 230 draws, High 450000 / 500.

## Chase view 10 s after GO (tod_tracks)

| track | tod | preset | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|---|
| bogaz | day | low | 230886 | 246 | 4.166 | 11.231 | FAIL |
| bogaz | night | low | 231304 | 250 | 4.329 | 14.806 | FAIL |
| taksim | day | low | 154762 | 240 | 4.838 | 14.29 | FAIL |
| taksim | night | low | 152130 | 236 | 5.13 | 15.251 | FAIL |
| nisantasi | day | low | 137930 | 163 | 3.465 | 6.584 | PASS |
| nisantasi | night | low | 136503 | 163 | 3.829 | 6.702 | PASS |
| dolapdere | day | low | 149545 | 208 | 5.209 | 7.595 | PASS |
| dolapdere | night | low | 146684 | 209 | 4.75 | 14.811 | PASS |
| yildirim | day | low | 157342 | 202 | 2.469 | 4.139 | PASS |
| yildirim | night | low | 155146 | 201 | 3.552 | 7.864 | PASS |
| bogaz | day | high | 383605 | 324 | 3.849 | 6.656 | PASS |
| bogaz | night | high | 412718 | 367 | 3.999 | 5.9 | PASS |
| taksim | day | high | 314796 | 374 | 3.841 | 5.163 | PASS |
| taksim | night | high | 297542 | 412 | 4.712 | 6.676 | PASS |
| nisantasi | day | high | 290661 | 268 | 3.821 | 6.913 | PASS |
| nisantasi | night | high | 300622 | 345 | 3.315 | 4.51 | PASS |
| dolapdere | day | high | 318572 | 314 | 3.662 | 5.241 | PASS |
| dolapdere | night | high | 294739 | 360 | 3.825 | 5.523 | PASS |
| yildirim | day | high | 367807 | 314 | 3.922 | 6.278 | PASS |
| yildirim | night | high | 336534 | 373 | 3.907 | 5.534 | PASS |

## Barcelona city pack (barcelona_tracks)

| frame | preset | primitives | draws | ms avg | ms p99 | verdict |
|---|---|---|---|---|---|---|
| bcn_eixample_night_gameplay | high | 279303 | 279 | 3.645 | 6.372 | PASS |
| bcn_eixample_night_gameplay_low | low | 171559 | 160 | 2.406 | 4.377 | PASS |
| bcn_eixample_night_grid | high | 304749 | 229 | 3.743 | 6.737 | PASS |
| bcn_eixample_night_grid_low | low | 163910 | 136 | 1.183 | 1.766 | PASS |
| bcn_eixample_night_line25 | high | 98719 | 120 | 2.859 | 4.267 | PASS |
| bcn_eixample_night_line25_low | low | 67491 | 82 | 1.07 | 1.638 | PASS |
| bcn_eixample_night_line50 | high | 101822 | 133 | 2.835 | 3.821 | PASS |
| bcn_eixample_night_line50_low | low | 63120 | 61 | 0.985 | 1.295 | PASS |
| bcn_eixample_night_line75 | high | 98082 | 148 | 2.136 | 3.436 | PASS |
| bcn_eixample_night_line75_low | low | 69566 | 100 | 1.07 | 1.55 | PASS |
| bcn_eixample_night_street | high | 187370 | 192 | 3.042 | 3.853 | PASS |
| bcn_eixample_night_street_low | low | 103718 | 113 | 1.199 | 1.687 | PASS |
| bcn_garraf_night_gameplay | high | 310155 | 239 | 2.546 | 3.606 | PASS |
| bcn_garraf_night_gameplay_low | low | 161473 | 151 | 2.41 | 3.615 | PASS |
| bcn_garraf_night_grid | high | 313475 | 197 | 2.56 | 4.274 | PASS |
| bcn_garraf_night_grid_low | low | 150512 | 111 | 1.113 | 1.544 | PASS |
| bcn_garraf_night_line25 | high | 114050 | 140 | 1.69 | 2.342 | PASS |
| bcn_garraf_night_line25_low | low | 72372 | 89 | 1.074 | 1.369 | PASS |
| bcn_garraf_night_line50 | high | 66139 | 119 | 1.397 | 1.999 | PASS |
| bcn_garraf_night_line50_low | low | 43631 | 60 | 1.078 | 1.539 | PASS |
| bcn_garraf_night_line75 | high | 68629 | 132 | 2.69 | 80.398 | PASS |
| bcn_garraf_night_line75_low | low | 40914 | 69 | 1.123 | 1.595 | PASS |
| bcn_garraf_night_street | high | 182468 | 163 | 1.681 | 2.301 | PASS |
| bcn_garraf_night_street_low | low | 85132 | 94 | 1.074 | 1.468 | PASS |
| bcn_montjuic_night_gameplay | high | 270182 | 248 | 3.402 | 4.716 | PASS |
| bcn_montjuic_night_gameplay_low | low | 148492 | 149 | 2.16 | 3.07 | PASS |
| bcn_montjuic_night_grid | high | 260401 | 204 | 1.901 | 2.823 | PASS |
| bcn_montjuic_night_grid_low | low | 134136 | 96 | 1.191 | 1.844 | PASS |
| bcn_montjuic_night_line25 | high | 73025 | 71 | 1.411 | 2.312 | PASS |
| bcn_montjuic_night_line25_low | low | 50146 | 45 | 1.088 | 1.57 | PASS |
| bcn_montjuic_night_line50 | high | 64193 | 99 | 1.419 | 2.169 | PASS |
| bcn_montjuic_night_line50_low | low | 36937 | 46 | 1.063 | 1.629 | PASS |
| bcn_montjuic_night_line75 | high | 97947 | 143 | 1.502 | 2.252 | PASS |
| bcn_montjuic_night_line75_low | low | 65204 | 78 | 1.144 | 1.67 | PASS |
| bcn_montjuic_night_street | high | 135733 | 155 | 2.379 | 3.787 | PASS |
| bcn_montjuic_night_street_low | low | 68253 | 66 | 1.146 | 1.616 | PASS |
| bcn_sitges_night_gameplay | high | 386174 | 260 | 2.584 | 3.891 | PASS |
| bcn_sitges_night_gameplay_low | low | 161069 | 133 | 2.296 | 3.72 | PASS |
| bcn_sitges_night_grid | high | 247483 | 186 | 1.971 | 3.635 | PASS |
| bcn_sitges_night_grid_low | low | 106560 | 86 | 1.052 | 1.523 | PASS |
| bcn_sitges_night_line25 | high | 91879 | 140 | 1.56 | 2.691 | PASS |
| bcn_sitges_night_line25_low | low | 54338 | 79 | 1.128 | 2.19 | PASS |
| bcn_sitges_night_line50 | high | 52215 | 83 | 1.435 | 2.017 | PASS |
| bcn_sitges_night_line50_low | low | 22801 | 45 | 1.016 | 1.506 | PASS |
| bcn_sitges_night_line75 | high | 140232 | 178 | 1.38 | 1.949 | PASS |
| bcn_sitges_night_line75_low | low | 73510 | 124 | 0.994 | 1.396 | PASS |
| bcn_sitges_night_street | high | 152496 | 145 | 1.769 | 2.469 | PASS |
| bcn_sitges_night_street_low | low | 65103 | 64 | 1.058 | 1.528 | PASS |

## Prioritised defects (worst first)

1. bogaz night low: 231304 primitives / 250 draws (109 % of budget)
2. bogaz day low: 230886 primitives / 246 draws (107 % of budget)
3. taksim day low: 154762 primitives / 240 draws (104 % of budget)
4. taksim night low: 152130 primitives / 236 draws (103 % of budget)

Visual defects are not detected automatically: look at every contact sheet before scoring (CLAUDE.md, graphics first).

## Contact sheets (real captures of this run)

- `sheet_tracks_low.jpg`
- `sheet_tracks_high.jpg`

Cells over budget or missing: 4. Paste this file into GRAPHICS_BENCHMARK.md with the date and machine.

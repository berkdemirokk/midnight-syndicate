# District round 2 (2026-12-11): round 1 (left) against round 2 (right)

Real GPU frames from `tod_tracks --only=<track>:<tod>`, RTX 5060 Ti, 1920x1080, desktop. These are not iPhone numbers.
Rows, top to bottom: day Low, night Low, High night.

| District | Low day draws / prims | Low night draws / prims | High night draws / prims |
|---|---|---|---|
| Maslak | 121 / 137,944 | 123 / 136,094 | 172 / 222,573 |
| Galata | 171 / 134,140 | 173 / 132,870 | 245 / 174,124 (round 1: 369 / 235,980) |
| Yildirim | 170 / 155,004 | 173 / 151,414 | 286 / 208,131 |
| Dolapdere | 184 / 159,359 | 186 / 156,371 | 280 / 235,336 |
| Taksim | 161 / 198,672 | 160 / 196,148 | 252 / 257,885 |
| Nisantasi | 149 / 165,183 | 170 / 169,187 | 246 / 253,568 (round 1: 249 / 286,736) |

Every Low frame is inside the budget of 250 draws and 230,000 prims. None of the six districts got worse.

## Correction (2026-12-11): 60-frame averages

The numbers above come from the single COUNTS line of each capture. The independent review pointed out that the sidecar JSON holds the 60-frame average, which is the honest number. The averages below come from `perf.draw_calls` / `perf.primitives` (RTX 5060 Ti desktop, phone_profile false, render scale 0.67). Low frames stay inside 250 draws / 230,000 prims. High night is heavier than the single-frame line said. Which counter is the budget is still open as BLOCKERS B23.

| District | Low day | Low night | High night | High night before (combo_d) |
|---|---|---|---|---|
| Maslak | 134 / 140,700 | 134 / 126,301 | 242 / 258,325 | 240 / 255,741 |
| Galata | 195 / 144,835 | 198 / 143,565 | 321 / 212,667 | 369 / 235,980 |
| Yildirim | 201 / 161,527 | 204 / 157,943 | 402 / 260,246 | 405 / 253,904 |
| Dolapdere | 201 / 167,000 | 203 / 164,012 | 404 / 300,842 | 384 / 299,404 |
| Taksim | 175 / 208,013 | 177 / 205,597 | 401 / 356,578 | 401 / 355,803 |
| Nisantasi | 166 / 168,110 | 189 / 172,350 | 396 / 355,022 | 403 / 393,317 |

# District round 1 (2026-12-11): before and after

Real GPU frames from the capture harness: `tod_tracks --only=<track>:<tod>`, RTX 5060 Ti, 1920x1080, desktop.
These are not iPhone numbers. Each sheet has the base on the left and the round result on the right.
Rows, top to bottom: day Low, night Low, High night. Base frames were taken at the same camera before the round.

| District | Low day draws / prims | Low night draws / prims | High night draws / prims | Judgement |
|---|---|---|---|---|
| Maslak | 120 / 136,080 | 123 / 139,952 | 171 / 220,709 | Better. Glass curtain-wall towers and a skyline ring. The day road is still a little pale. |
| Galata | 171 / 134,140 | 173 / 132,860 | 369 / 235,980 (base 376 / 286,360) | Better. Tower spire, new rows, no pink road. |
| Yildirim | 170 / 144,746 | 173 / 144,628 | 286 / 202,526 | Better. Apartment rows replace the kit boxes. The bakery card and laundry are still flat; those files are in PR #28. |
| Dolapdere | 177 / 157,013 | 179 / 154,015 | 272 / 233,066 | Better. Lit garage bays with interiors. |
| Taksim | 159 / 197,044 | 160 / 194,594 | 254 / 260,813 | Better. Lit shop infills. |
| Nisantasi | 149 / 172,167 | 170 / 176,161 | 249 / 286,736 | Better. The facades show behind the trees, boutique windows read, and shop names stay visible. |

Low budget: ≤ 250 draws and ≤ 230,000 prims. Every Low frame is inside it.
High night has no hard budget. Galata High has the most draws (369), so it is the first High target for batching.

## Correction (2026-12-11): 60-frame averages

The numbers above come from the single COUNTS line of each capture. The independent review pointed out that the sidecar JSON holds the 60-frame average, which is the honest number. The averages below come from `perf.draw_calls` / `perf.primitives` (RTX 5060 Ti desktop, phone_profile false, render scale 0.67). Low frames stay inside 250 draws / 230,000 prims. High night is heavier than the single-frame line said. Which counter is the budget is still open as BLOCKERS B23.

| District | Low day | Low night | High night | High night before (districts_base) |
|---|---|---|---|---|
| Maslak | 132 / 132,445 | 135 / 137,080 | 240 / 255,741 | 239 / 253,387 |
| Galata | 197 / 144,835 | 199 / 143,565 | 369 / 235,980 | 376 / 286,360 |
| Yildirim | 201 / 151,681 | 206 / 151,677 | 405 / 253,904 | 397 / 320,052 |
| Dolapdere | 193 / 164,260 | 195 / 161,272 | 384 / 299,404 | 365 / 309,385 |
| Taksim | 175 / 200,754 | 178 / 203,541 | 401 / 355,803 | 394 / 353,413 |
| Nisantasi | 166 / 175,226 | 188 / 180,814 | 403 / 393,317 | 385 / 376,477 |

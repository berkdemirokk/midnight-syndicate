# AI wide line in long bends, 2026-12-11

The owner's item 5: rivals run 1-2 m wide of their own lane command in long bends.

The measurement is the deterministic headless probe (`race_start_boot.tscn --seconds=40 --edgelog`). Re-runs are bit-identical. All runs are on the dev PC, CPU headless, and serialised on cpu.lock.

## Root cause

The pure-pursuit steer in `AIDriver._drive` measures the look-ahead target in the car's body frame, from where the nose points. In a bend the car body slips, so the nose points inside the path. The target then reads as further outside than it is. The steer asks for less turn, and the car settles outside its lane.

Measured on rivals in bends (|curvature| > 0.004, > 30 km/h):
- They sit 0.6 m outside their command on average: -1.05 m on Bogaz and Maslak, -0.8 m on Galata.
- 34 % of samples are more than 1 m off.
- The error is the same at 60 and 200 km/h.
- The front-slip limiter never fired.
- The learned yaw gain is 0.36-0.46.

## Fix (in the code, off by default)

`pursuit_slip_comp` (0..1) turns the pursuit frame by a share of the car's body slip angle. The angle is smoothed over `pursuit_slip_tau_s` (0.6 s). New diagnostics in the probe's edge log: `yaw_gain` and `slip_cut`. There is also a probe flag `--ai=name=value,...` that sets AIDriver exports for A/B runs, plus `--ai-rivals`.

The first version used the raw velocity heading. It removed the offset, but the velocity heading lags the yaw. That made the lane loop weave ±2.4 m while accelerating: Dolapdere, Deniz, t = 10.7-11.9 s. The smoothed slip keeps the loop in the body frame and corrects only the steady part.

## Result: 7 tracks × 4 independent conditions = 28 races per variant

The conditions are night, skill 0.9, 4 opponents and 7 opponents. Day runs gave bit-identical results to night, so they were dropped as duplicates.

| Variant | Rival lane error, outward m | > 1 m off | Player place | Overtakes made / lost | Rival edge riding s | Rival wall | Car-car contacts (with player) | Stuck + resets |
|---|---|---|---|---|---|---|---|---|
| B: base 0a3a3b76 | -0.61 | 33 % | 2.36 | 68 / 22 | 103 | 54 | 20 (12) | 0 |
| F: comp 1.0, bend bias 0.75 | -0.05 | 14 % | 2.39 | 72 / 27 | 122 | 62 | 26 (16) | 0 |
| G: comp 1.0, bend bias 0.25 | +0.02 | 13 % | 2.54 | 69 / 28 | 100 | 54 | 29 (19) | 0 |
| H: G + side_clearance 1.0 | +0.02 | 13 % | 2.43 | 69 / 25 | 88 | 50 | 27 (14) | 3 |

Also measured, with rivals only and the player's autopilot unchanged (21 races):
- wall 50 against 30
- car-car contacts 15 against 8
- 3 stuck

The edge riding changed side. With comp on and bias 1.5, outside-of-bend edge rows fell from 168 to 34 and inside rows rose from 637 to 774. The inside bend bias of 1.5 m had been sized for a car that runs 1 m wide. A car that now holds its lane rides the inside kerb with it. Lowering the bias to 0.25 brings the inside edge time back to base.

## Verdict

The wide-line defect is fixed: outward error is down from 0.6 m to 0 m, and samples off by more than 1 m are down from 33 % to 13 %. Even so, no variant is accepted as the default. Every variant raises car-car contacts by 30-45 % over 28 races. H also adds 3 stuck events. The pack-spacing rules (`_clamp_lane`, passes, defence) were tuned on cars that drifted wide in bends, and that drift gave the pack an unplanned lateral gap.

`pursuit_slip_comp` therefore stays 0.0, so the shipped behaviour is unchanged.

Next step, a separate bounded task: with G switched on, find what makes the extra contacts. Use the `car_car_pairs` timestamps in `p/G*/*.json`. Bogaz goes from 0 to 2-3 contacts in every condition, so it is the clearest case. Then turn G on.

Evidence (JSON per run, logs) is in the session scratchpad `C:/Users/berk/AppData/Local/Temp/claude/s/172638298457/scratchpad/p/<variant><condition>/<track>.json`. The aggregator is `agg.py` beside it.

AI tests: test_ai_churn, test_ai_defence, test_ai_muscle, test_ai_race, test_ai_road_span, test_ai_squeeze, test_ai_traffic and test_day_race_start. 24 tests, 0 failed, headless.

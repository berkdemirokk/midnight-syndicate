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

## Round 2, 2026-12-11: tuning for the corrected line (branch fix/ai-line-tune)

G showed where the extra contacts come from. At 200 km/h on near-straight road (k ≈ 0.001) the slip compensation overshoots every lane change by 2-3 m:
- Bogaz: Deniz, Mert and Selim, t 7-8.5 s.

New exports `pursuit_slip_k0` / `pursuit_slip_k1` (0.002 / 0.005 1/m) fade the compensation in with the bend's curvature. On straights the compensation is 0, so lane changes keep their damping. Default `pursuit_slip_comp` is still 0.0, so the shipped behaviour is unchanged.

The gate (lead, 2026-12-11) is that on every one of the 7 tracks:
- car-car contacts and player contacts are at or below base;
- edge riding and wall contacts stay at base.

The numbers are totals over 4 conditions per track (night, skill 0.9, 4 opponents, 7 opponents). Each cell is base -> variant.

| Variant | Car-car | With player | Edge s | Wall | Stuck | Player place sum | Tracks failing the gate |
|---|---|---|---|---|---|---|---|
| K: comp 1.0, bias 0.25, curvature gate | 20 -> 26 | 12 -> 18 | 103 -> 101 | 54 -> 46 | 0 -> 0 | 66 -> 67 | 6 of 7 |
| L: K + side_clearance 0.95 | 20 -> 22 | 12 -> 11 | 103 -> 96 | 54 -> 32 | 0 -> 0 | 66 -> 68 | 6 of 7 |
| M: K + side_lead_s 1.1 | 20 -> 19 | 12 -> 16 | 103 -> 108 | 54 -> 48 | 0 -> 0 | 66 -> 73 | 6 of 7 |
| N: comp 0.7, bias 0.6, squeeze_yield_ms 4.5 | 20 -> 15 | 12 -> 10 | 103 -> 103 | 54 -> 44 | 0 -> 0 | 66 -> 71 | 6 of 7 |

Rival lane error in bends: base -0.61 m with 33% of samples off by more than 1 m. K, L and M: about -0.03 m, 13%. N: -0.22 m, 14%.

Verdict: no variant passes the per-track gate, so none is switched on.

The per-track gate compares integer counts of 0-8 over 4 chaotic races. Any change to the lane loop reshuffles those counts.

On totals, N is the strongest candidate: fewer contacts, fewer player contacts, fewer wall hits, the same edge time, no stuck. Its cost is that the autopilot player finishes 5 places lower in sum over 28 races (0.18 a race), because the rivals are quicker. L cuts wall contacts the most (54 to 32). Choosing either one against totals instead of per track is the lead's call.

Per-track tables come from `pertrack.py` in the session scratchpad: `py -3.10 pertrack.py <scratchpad> B N`.

## Round 3, 2026-12-11: variant P, and the stop

Two candidates were tried as defaults and both were rejected.

N (comp 0.7, bend_bias 0.6, squeeze_yield 4.5), tried as default by the lead:
- `test_ai_race::test_single_ai_two_laps` failed with "single AI car left the track: max lateral 7.04 m". A lone car needs the inside bias.
- The lead's 7-track day probe showed Dolapdere place 2 -> 3 and walls 1 -> 3, and Taksim place 1 -> 2.

P (comp 0.7, squeeze_yield 4.5, bend_bias kept at 1.5): 7 tracks x 5 conditions (night, day, skill 0.9, 4 opponents, 7 opponents), compared against a fresh base on 89bbd8d6.

| | Base | P |
|---|---|---|
| Car-car contacts | 25 | 24 |
| With player | 16 | 19 |
| Edge riding, s | 125 | 175 |
| Wall | 70 | 50 |
| Stuck | 0 | 0 |
| Player place sum | 76 | 82 |
| Rival outward error | -0.59 m | -0.35 m |
| Samples > 1 m off | 33 % | 22 % |

The blocker is Taksim: edge riding went from 7.7 s to 51.6 s. Maslak also got worse: car-car contacts 5 -> 8, player contacts 3 -> 6. test_ai_race was not run, because P had already failed the probe.

The bias fails both ways. A low bias lets a lone car run wide. A bias of 1.5 m, once the line is fixed, puts the rivals on the inside kerb. A working version would need a bias that scales with speed or curvature. That is a design change, and the lead decided not to start it on 2026-12-11.

The wide-line work stops here. `pursuit_slip_comp` stays 0, and the shipped rivals run 0.6 m wide in bends as before.

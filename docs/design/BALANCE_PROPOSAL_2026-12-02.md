# Balance proposal, 2026-12-02 (cloud sprint): district defence queue and Barcelona cash scale

Status: **implemented on `cloud/final-quality`, owner approval pending.** Both are small, isolated and reversible by one
constant each. Neither is a previously approved requirement; the targets below are proposals.

## 1. Shared district defence queue (BLOCKERS B34)

**Problem (measured).** `DEFENCE_AFTER_RACES = 12` ran per district. With all nine Istanbul districts owned, nine
defence races fell due every twelve races. Career bot runs: q85 run 2, 93 of 215 races were defences; final run
(`evidence/playthrough/career_bot_final.json`), 79 of 166 (48 %). After the Taksim duel most stretches had one ladder
race between seven or eight defences.

**Change.** `game/race/districts.gd`, `game/core/game_state.gd`:
- At most one district is challenged at a time: the one held longest (ties: lower id). `DistrictCatalog.attacker()`.
- After any defence race (won or lost) the next challenge waits `DEFENCE_COOLDOWN_RACES = 8` finished career races,
  however many districts are owned. Profile key `defence_clock` (stats.races at the last defence race).
- Unchanged: a district still needs 12 races since conquest or its last defence before it can be challenged; nothing is
  lost before the defence race is run; a won defence keeps it, any other finish loses it; conquest rewards pay once.
- Bug fixed on the way: the defence check ran after the race was counted, so a boss *replay* at the 11th race held was
  treated as a defence (a lost replay could lose the district). It now reads the state before the race is counted.
- Saves: no version bump. A save without `defence_clock` reads 0, so a challenge that was due stays due (one at a time).

**Effect.** Upper bound: one defence per `DEFENCE_COOLDOWN_RACES + 1` races = 11.1 % of a career, versus 48 % measured.
`test_defence_queue.test_defences_stay_below_a_fifth_of_a_long_run` plays 200 races with all nine districts owned and the
player always taking the challenge first (the bot's policy): below 20 %. City ownership and the progression ladder are
unchanged (`test_district_defence`, `test_district_galata` pass unmodified).

**Knobs for the owner.** `DEFENCE_COOLDOWN_RACES` (8 -> ~11 % cap; 5 -> ~17 %; 12 -> ~8 %). `DEFENCE_AFTER_RACES` (12).
**Measured with the patch** (GitHub `career-bot` run 46885656775 on 8a9c78b3, Linux runner, artifact
`career-bot-8a9c78b3...`): 98 races, **10 defences (10.2 %)** against 79 of 166 (48 %) before; 85/85 events covered,
0 blocked, 0 script errors; stuck 7 (drift_bogaz x3, dolapdere_drift, taksim_drift, galata_sprint x2), 6 m teleports 1
(galata_sprint). The career is 68 races shorter because the defence grind is gone. Human feel of the cadence: not tested.

## 2. Barcelona cash scale (BLOCKERS B32)

**Problem (measured).** The economy band (cost of every car and upgrade over a three-star career) is 1.50 for Istanbul.
Barcelona's twelve events add 28 % more career cash: Istanbul + Barcelona = 1.17, so a Barcelona owner could buy the
whole garage with far less play, and a paid pack that speeds up the shared garage reads as pay-to-win.

**Change.** Per-city manifest key `cash_scale` (0 < s <= 1, validated), read by `CityCatalog.cash_scale_of_event()` and
applied in `GameState.record_result` to **cash only**. Reputation and XP are paid in full, so unlocks, boss gates and the
ladder pace do not move: Barcelona is not a grind. `game/cities/barcelona/city.json`: `"cash_scale": 0.45`.

| metric (test_progression_gates) | before | after |
|---|---|---|
| ratio_istanbul | 1.50 | 1.50 (unchanged) |
| barcelona_share_of_career_cash | 0.28 | 0.13 |
| ratio_with_barcelona | 1.17 | 1.33 |

Proposed gate: Istanbul + Barcelona >= 1.33 (`test_progression_gates` now checks it). Istanbul is untouched (`test_economy`).

**Alternatives for the owner.** (a) More things to buy with Barcelona (e.g. the three built Fleet C cars, BLOCKERS B13) and
keep cash at 1.0; (b) a lower scale (0.0 would keep 1.50 but makes the pack pay no cash at all); (c) widen the band.
Barcelona stays `in_development` and unpurchasable (B27) until its release gates pass, so no player sees this yet.

# Career bot: final coverage run (2026-12-02, branch fq/career)

Fresh profile, headless, fixed 60 fps, `--skill=0.97 --max-races=400`, Windows 11 desktop (CPU only, no GPU used).
Code: fq/career at 2b75d0ab (career bot racecraft, open-event pass rule, drift car tie-break) on top of fq/integration a0362056
(MeshSplitter custom-channel fix 30a9f406 included). Raw data: `career_bot_final.json`, one line per race: `career_bot_final_log.txt`.

## Result

| | |
|---|---|
| Events covered | 85 / 85 (73 Istanbul + 12 Barcelona), unreached: none |
| Blocked events | 0 |
| Races | 166 (64 ladder, 13 city, 10 open, 79 district defences) |
| Engine/script errors | 0 (all districts, Taksim and Nisantasi included) |
| Stuck events | 6, in 5 races (4 player, 2 rival) |
| Resets (teleport onto the line) | 1 (rival Shinryu Tenko R, galata_sprint) |
| Bot exit code | 0 |

Barcelona ran through the city contract's debug-only dev path (`CityCatalog.dev_override`). It is still `in_development`, cannot be bought, and nothing was written to the IAP block.

## Per district

| District | Events | Covered | Races | Errors | Stuck | Resets | Blocked |
|---|---|---|---|---|---|---|---|
| d1 | 5 | 5 | 17 | 0 | 0 | 0 | none |
| d2 | 8 | 8 | 19 | 0 | 0 | 0 | none |
| d3 | 8 | 8 | 19 | 0 | 0 | 0 | none |
| d4 | 9 | 9 | 19 | 0 | 0 | 0 | none |
| d5 Galata | 4 | 4 | 13 | 0 | 2 (rival) | 1 (rival) | none |
| d6 Yildirim | 5 | 5 | 13 | 0 | 1 (player, traffic) | 0 | none |
| d7 Dolapdere | 5 | 5 | 12 | 0 | 0 | 0 | none |
| d8 Taksim | 5 | 5 | 11 | 0 | 0 | 0 | none |
| d9 Nisantasi | 5 | 5 | 10 | 0 | 0 | 0 | none |
| other (modes, pursuit, cups, drift) | 19 | 19 | 20 | 0 | 3 (player, drift) | 0 | none |
| Barcelona | 12 | 12 | 13 | 0 | 0 | 0 | none |

## The events that were problems before

| Event | Before | Now | What fixed it |
|---|---|---|---|
| Taksim and Nisantasi events | 220 to 285 errors per race (cloud run, before 30a9f406) | 0 errors in every race | the MeshSplitter fix, confirmed again here |
| bcn_montjuic_circuit | 4th in every try, every car (166.2 to 166.8 s), blocked | 2nd, 159.9 s, first try | bot racecraft (below) |
| nisantasi_reverse | 4th to 5th in six tries with four cars, blocked | 2nd, 89.4 s, first try | bot racecraft |
| yildirim_okul_drift | "not passed" (1 star) | passed (1 star, score 195.8) | bot pass rule (below) |
| drift_bogaz | 2 stuck, 1 reset (cloud run) | 2 stuck, 0 resets over two tries (try 1: 129 points, 1 star; try 2: 991.5 points, 2 stars) | not fixed; see below |

### Why Montjuic and Nisantasi reverse were 4th
Per-second traces (`--trace`) showed the bot stuck behind the third car for the whole race. Lane state was `held=true` most of the time, and `pass_ok=false` on almost every bend. The rivals' pass rule allows a pass only where the road is nearly straight (curvature under 0.008, radius over 125 m). It also freezes lane changes while braking into a bend. And a follower held to the speed of the car ahead never counts that car as slower, so it never pulls out. The car did not matter: four different cars all finished in 166.3 to 166.8 s. Slowing the rivals to skill 0.85, as a diagnosis only, made the bot 182.3 s and still 4th.

The rivals were not changed and the pass rule was not changed. The bot's own autopilot now drives with three settings, in `PLAYER_AI` (career_bot.gd):
- `pass_held` is a new AIDriver option, off by default, so rivals keep the old behaviour. With it on, a held car still counts the car ahead as slower when that car is below its own target speed.
- `shift_stop_curvature` 0.05: passes are allowed in bends down to a 20 m radius.
- `corner_hold_curvature` 1.0: lane changes are no longer frozen while braking into a bend.

Single runs with the same rivals:
- Montjuic: 2nd in 159.0 s with a maxed Ardore Vampa, 3rd in 163.8 s with a stock Revenant.
- Nisantasi reverse: 3rd in 92.5 s.

In this career run the bot finished 2nd in both. Its winner on Montjuic is still 158 s with skill 0.94, so the field was not made easier.

### yildirim_okul_drift
This is an open row ("open": true), and `is_event_unlocked` skips open rows entirely, so it gates nothing. The bot's `passed()` still asked for 2 stars, because `next_id()` names the Yildirim boss. Open rows that are not side qualifiers now pass on a finish. A covering test is in test_career_bot.

The drift score itself is honest and low: 195.8 points against a 1-star target of 220. The star comes from the rule that a finished drift session always earns one star. Across six techniques, the bot's best Yildirim scores were 264 (Kestrel Vanta) and 357 (maxed Vampa). Dolapdere and Taksim behave the same way. The bot never reaches the 2-star score on the three tight street drift tracks. This is the bot's technique limit; the star scores were not lowered.

### drift_bogaz stuck
Every stuck event is the maxed Ardore Vampa spinning about 90 degrees into the guard rail. The places differ from session to session (s = 221, 1867, ...), so this is not one geometry snag. The AI's reverse recovery frees the car each time without a teleport. Five drift events times six techniques:
- Kestrel Vanta: stuck in 5 of 30 sessions.
- maxed Vampa: stuck in 17 of 30 sessions.

The drift car choice now breaks a wheelbase tie with the lower drive force per kg. In this run the bot did not own the Vanta, so it drove the Vampa. Scaling the assist throttle down for strong cars was tried, did not remove the spins, and was reverted.

## Still open (honest)
- galata_sprint: a rival (Shinryu Tenko R) got stuck at the guard rail at s about 1416 and was reset once. This is AI behaviour, not the bot. Not fixed in this lane.
- yildirim_dolmus: the player was wedged once between the guard rail and a traffic car (TrafficCar3), then recovered without a reset.
- District defences: 79 of 166 races (B34, an owner design decision).
- This is one run on one machine. The GitHub career-bot run for the same commit is recorded in BLOCKERS B33.

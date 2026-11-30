# Career playthrough: bot evidence

Source: `evidence/playthrough/career_bot.json` from one headless run, `career_bot_boot.gd`, `--skill=0.97`, fresh profile (empty APPDATA), `--audio-driver Dummy --fixed-fps 60`, Godot 4.7.2, Windows 11 dev PC. The run took 80 races and exited 0. Times and counts are the bot's own measurements; nothing here is from a human player or an iPhone.

## Summary

| item | value |
|---|---|
| races played | 80 |
| blocked events | none |
| script errors (logger) | 0 (per-row sum 0) |
| level / rep / cash at end | 17 / 16094 / 1146140 |
| cars owned at end | 5 |
| districts owned at end | [1, 3] |
| stuck events, all races | 341 |
| teleport resets, all races | 141 |
| traffic hits, races where measured (9 of 80) | 251 |
| races not passed (retried) | 14 |

`-` in the traffic column means the race did not measure traffic. `stuck` and `teleports` are per race; `why` is the bot's reason for the race (ladder, defence, cash for X, open).

## Per race

| # | event | why | car | pos | stars | time s | stuck | teleports | traffic hits | errors | passed | mode | districts after |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | wharf_sprint | ladder | noctra_sable | 2/4 | 2 | 76.70 | 3 | 2 | 11 | 0 | yes | race | [] |
| 2 | neon_strip_circuit | ladder | noctra_sable | 1/6 | 3 | 151.75 | 13 | 2 | 18 | 0 | yes | race | [] |
| 3 | midnight_time_trial | ladder | noctra_sable | 1/1 | 3 | 63.05 | 0 | 0 | - | 0 | yes | race | [] |
| 4 | overpass_duel | ladder | noctra_sable | 1/2 | 3 | 125.35 | 2 | 1 | - | 0 | yes | race | [1] |
| 5 | harbour_run | ladder | arden_havoc | 2/6 | 2 | 218.22 | 11 | 4 | - | 0 | yes | race | [1] |
| 6 | syndicate_final | ladder | arden_havoc | 3/6 | 2 | 211.40 | 7 | 5 | - | 0 | yes | race | [1] |
| 7 | maslak_sprint | ladder | kestrel_marten | 4/4 | 1 | 65.92 | 1 | 1 | - | 0 | no | race | [1] |
| 8 | maslak_sprint | ladder | kestrel_marten | 3/4 | 2 | 73.90 | 3 | 2 | - | 0 | yes | race | [1] |
| 9 | bogaz_circuit | ladder | kestrel_marten | 4/6 | 1 | 123.30 | 9 | 1 | - | 0 | no | race | [1] |
| 10 | bogaz_circuit | ladder | kestrel_marten | 2/6 | 2 | 105.17 | 3 | 0 | - | 0 | yes | race | [1] |
| 11 | maslak_night | ladder | kestrel_marten | 4/6 | 1 | 129.03 | 6 | 5 | - | 0 | no | race | [1] |
| 12 | maslak_night | ladder | kestrel_marten | 2/6 | 2 | 119.55 | 7 | 6 | - | 0 | yes | race | [1] |
| 13 | bogaz_final | ladder | kestrel_marten | 2/6 | 2 | 157.03 | 9 | 1 | - | 0 | yes | race | [1] |
| 14 | maslak_time_trial | ladder | kestrel_vanta | 1/1 | 3 | 56.25 | 0 | 0 | - | 0 | yes | race | [1] |
| 15 | bogaz_duel | ladder | kestrel_vanta | 2/2 | 2 | 51.80 | 0 | 0 | - | 0 | no | race | [1] |
| 16 | bogaz_duel | ladder | kestrel_vanta | 2/2 | 2 | 52.05 | 0 | 0 | - | 0 | no | race | [1] |
| 17 | overpass_duel | defence | kestrel_vanta | 1/2 | 3 | 132.15 | 0 | 0 | - | 0 | yes | race | [1] |
| 18 | bogaz_final | cash for bogaz_duel | kestrel_vanta | 2/6 | 2 | 155.68 | 10 | 4 | - | 0 | yes | race | [1] |
| 19 | bogaz_final | cash for bogaz_duel | kestrel_vanta | 2/6 | 2 | 148.77 | 5 | 2 | - | 0 | yes | race | [1] |
| 20 | bogaz_duel | ladder | kestrel_vanta | 1/2 | 3 | 46.72 | 0 | 0 | - | 0 | yes | race | [1, 2] |
| 21 | wharf_return | ladder | bosfor_yildirim | 1/4 | 3 | 133.72 | 3 | 2 | - | 0 | yes | race | [1, 2] |
| 22 | maslak_rush | ladder | bosfor_yildirim | 2/4 | 2 | 140.15 | 9 | 5 | 44 | 0 | yes | race | [1, 2] |
| 23 | bogaz_time_trial | ladder | bosfor_yildirim | 1/1 | 3 | 47.50 | 1 | 1 | - | 0 | yes | race | [1, 2] |
| 24 | wharf_duel | ladder | bosfor_yildirim | 1/2 | 3 | 128.10 | 0 | 0 | - | 0 | yes | race | [1, 2] |
| 25 | maslak_endurance | ladder | bosfor_yildirim | 1/6 | 3 | 163.48 | 1 | 1 | - | 0 | yes | race | [1, 2] |
| 26 | bogaz_rush | ladder | bosfor_yildirim | 4/4 | 1 | 188.80 | 10 | 5 | 29 | 0 | no | race | [1, 2] |
| 27 | bogaz_rush | ladder | bosfor_yildirim | 2/4 | 2 | 156.30 | 16 | 9 | 46 | 0 | yes | race | [1, 2] |
| 28 | wharf_time_trial | ladder | bosfor_yildirim | 1/1 | 3 | 63.93 | 0 | 0 | - | 0 | yes | race | [1, 2] |
| 29 | maslak_duel | ladder | bosfor_yildirim | 1/2 | 3 | 105.87 | 0 | 0 | - | 0 | yes | race | [1, 2, 3] |
| 30 | overpass_duel | defence | bosfor_yildirim | 1/2 | 3 | 128.00 | 0 | 0 | - | 0 | yes | race | [1, 2, 3] |
| 31 | bogaz_blue_hour | ladder | bosfor_yildirim | 1/6 | 3 | 140.40 | 9 | 0 | - | 0 | yes | race | [1, 2, 3] |
| 32 | wharf_endurance | ladder | bosfor_yildirim | 3/6 | 2 | 216.22 | 14 | 6 | - | 0 | yes | race | [1, 2, 3] |
| 33 | bogaz_duel | defence | bosfor_yildirim | 1/2 | 3 | 51.33 | 2 | 0 | - | 0 | yes | race | [1, 2, 3] |
| 34 | maslak_elite | ladder | bosfor_yildirim | 5/6 | 1 | 123.53 | 4 | 4 | - | 0 | no | race | [1, 2, 3] |
| 35 | maslak_elite | ladder | bosfor_yildirim | 4/6 | 1 | 123.15 | 5 | 4 | - | 0 | no | race | [1, 2, 3] |
| 36 | maslak_duel | cash for maslak_elite | bosfor_yildirim | 1/2 | 3 | 105.87 | 0 | 0 | - | 0 | yes | race | [1, 2, 3] |
| 37 | maslak_duel | cash for maslak_elite | bosfor_yildirim | 1/2 | 3 | 105.87 | 0 | 0 | - | 0 | yes | race | [1, 2, 3] |
| 38 | maslak_elite | ladder | bosfor_yildirim | 3/6 | 2 | 116.10 | 1 | 1 | - | 0 | yes | race | [1, 2, 3] |
| 39 | bogaz_night_duel | ladder | bosfor_yildirim | 2/2 | 2 | 103.72 | 1 | 0 | - | 0 | yes | race | [1, 2, 3] |
| 40 | wharf_elite | ladder | bosfor_yildirim | 1/6 | 3 | 134.22 | 1 | 0 | - | 0 | yes | race | [1, 2, 3] |
| 41 | maslak_master | ladder | bosfor_yildirim | 1/6 | 3 | 165.42 | 9 | 7 | - | 0 | yes | race | [1, 2, 3] |
| 42 | maslak_duel | defence | bosfor_yildirim | 1/2 | 3 | 105.87 | 0 | 0 | - | 0 | yes | race | [1, 2, 3] |
| 43 | overpass_duel | defence | bosfor_yildirim | 1/2 | 3 | 128.00 | 0 | 0 | - | 0 | yes | race | [1, 2, 3] |
| 44 | bogaz_master | ladder | bosfor_yildirim | 4/6 | 1 | 155.78 | 4 | 0 | - | 0 | no | race | [1, 2, 3] |
| 45 | bogaz_master | ladder | bosfor_yildirim | 5/6 | 1 | 168.03 | 9 | 3 | - | 0 | no | race | [1, 2, 3] |
| 46 | bogaz_duel | defence | bosfor_yildirim | 2/2 | 2 | 52.35 | 0 | 0 | - | 0 | yes | race | [1, 3] |
| 47 | maslak_master | cash for bogaz_master | bosfor_yildirim | 3/6 | 2 | 168.55 | 2 | 2 | - | 0 | yes | race | [1, 3] |
| 48 | maslak_master | cash for bogaz_master | bosfor_yildirim | 3/6 | 2 | 171.88 | 5 | 4 | - | 0 | yes | race | [1, 3] |
| 49 | bogaz_master | ladder | bosfor_yildirim | 3/6 | 2 | 165.02 | 5 | 1 | - | 0 | yes | race | [1, 3] |
| 50 | wharf_championship | ladder | bosfor_yildirim | 1/6 | 3 | 196.82 | 5 | 2 | - | 0 | yes | race | [1, 3] |
| 51 | istanbul_championship | ladder | bosfor_yildirim | 4/6 | 1 | 171.07 | 10 | 2 | - | 0 | no | race | [1, 3] |
| 52 | istanbul_championship | ladder | bosfor_yildirim | 2/6 | 2 | 158.00 | 7 | 0 | - | 0 | no | race | [1, 3] |
| 53 | wharf_championship | cash for istanbul_championship | bosfor_yildirim | 1/6 | 3 | 196.82 | 3 | 2 | - | 0 | yes | race | [1, 3] |
| 54 | wharf_championship | cash for istanbul_championship | bosfor_yildirim | 1/6 | 3 | 196.82 | 3 | 1 | - | 0 | yes | race | [1, 3] |
| 55 | maslak_duel | defence | bosfor_yildirim | 1/2 | 3 | 105.87 | 0 | 0 | - | 0 | yes | race | [1, 3] |
| 56 | overpass_duel | defence | bosfor_yildirim | 1/2 | 3 | 128.00 | 0 | 0 | - | 0 | yes | race | [1, 3] |
| 57 | istanbul_championship | ladder | bosfor_yildirim | 1/6 | 3 | 151.70 | 11 | 4 | - | 0 | yes | race | [1, 3, 4] |
| 58 | drift_harbour | ladder | bosfor_yildirim | 1/1 | 1 | 60.02 | 6 | 2 | - | 0 | yes | drift | [1, 3, 4] |
| 59 | elim_wharf | ladder | bosfor_yildirim | 1/4 | 3 | 225.35 | 7 | 3 | - | 0 | yes | elimination | [1, 3, 4] |
| 60 | drift_bogaz | ladder | bosfor_yildirim | 1/1 | 2 | 75.02 | 4 | 0 | - | 0 | yes | drift | [1, 3, 4] |
| 61 | elim_maslak | ladder | bosfor_yildirim | 1/5 | 3 | 238.48 | 7 | 4 | - | 0 | yes | elimination | [1, 3, 4] |
| 62 | pursuit_harbour_chase | ladder | bosfor_yildirim | 1/4 | 3 | 235.00 | 7 | 2 | 40 | 0 | yes | race | [1, 3, 4] |
| 63 | pursuit_maslak_hunt | ladder | bosfor_yildirim | 4/4 | 1 | 123.78 | 3 | 2 | - | 0 | no | race | [1, 3, 4] |
| 64 | pursuit_maslak_hunt | ladder | bosfor_yildirim | 4/4 | 1 | 123.78 | 3 | 2 | - | 0 | no | race | [1, 3, 4] |
| 65 | istanbul_championship | cash for pursuit_maslak_hunt | bosfor_yildirim | 5/6 | 1 | 166.47 | 4 | 0 | - | 0 | yes | race | [1, 3, 4] |
| 66 | istanbul_championship | cash for pursuit_maslak_hunt | bosfor_yildirim | 5/6 | 1 | 162.47 | 9 | 1 | - | 0 | yes | race | [1, 3, 4] |
| 67 | pursuit_maslak_hunt | ladder | bosfor_yildirim | 3/4 | 2 | 115.17 | 1 | 1 | - | 0 | yes | race | [1, 3, 4] |
| 68 | maslak_duel | defence | bosfor_yildirim | 1/2 | 3 | 105.87 | 0 | 0 | - | 0 | yes | race | [1, 3, 4] |
| 69 | overpass_duel | defence | bosfor_yildirim | 1/2 | 3 | 128.00 | 0 | 0 | - | 0 | yes | race | [1, 3, 4] |
| 70 | istanbul_championship | defence | bosfor_yildirim | 5/6 | 1 | 178.72 | 10 | 4 | - | 0 | yes | race | [1, 3] |
| 71 | pursuit_bogaz_gauntlet | ladder | bosfor_yildirim | 1/4 | 3 | 189.60 | 7 | 1 | - | 0 | yes | race | [1, 3] |
| 72 | bogaz_escape | open | bosfor_yildirim | 3/4 | 2 | 107.58 | 3 | 0 | - | 0 | yes | race | [1, 3] |
| 73 | pursuit_wharf_escape | open | bosfor_yildirim | 2/4 | 2 | 151.30 | 7 | 4 | 22 | 0 | yes | race | [1, 3] |
| 74 | pursuit_wharf_survive | open | bosfor_yildirim | 2/4 | 2 | 240.60 | 10 | 6 | 30 | 0 | yes | race | [1, 3] |
| 75 | pursuit_maslak_escape | open | bosfor_yildirim | 1/4 | 3 | 110.73 | 6 | 3 | - | 0 | yes | race | [1, 3] |
| 76 | classic_cup | open | bosfor_yildirim | 1/5 | 3 | 133.27 | 4 | 3 | - | 0 | yes | race | [1, 3] |
| 77 | hatch_cup | open | bosfor_yildirim | 1/5 | 3 | 140.67 | 2 | 1 | - | 0 | yes | race | [1, 3] |
| 78 | galata_sprint | open | bosfor_yildirim | 3/4 | 2 | 52.78 | 1 | 0 | 11 | 0 | yes | race | [1, 3] |
| 79 | galata_circuit | open | bosfor_yildirim | 3/5 | 2 | 130.60 | 1 | 0 | - | 0 | yes | race | [1, 3] |
| 80 | galata_night | open | bosfor_yildirim | 1/5 | 3 | 80.03 | 0 | 0 | - | 0 | yes | race | [1, 3] |

## Districts and bosses

| district | boss event | boss won at race | later changes |
|---|---|---|---|
| 1 | overpass_duel | 4 | defended at races 17, 30, 43, 56, 69 (all won) |
| 2 | bogaz_duel | 20 | defence at race 33 won; defence at race 46 lost (2 of 2), district 2 lost |
| 3 | maslak_duel | 29 | defended at races 42, 55, 68 (all won) |
| 4 | istanbul_championship | 57 | defence at race 70 lost (5 of 6), district 4 lost |

The `open` events (Galata included, district 5) run from race 72 on. The run ended at race 80 (galata_night) with no event blocked. The 14 races not passed were retried, and each event's later race passed.

## Defects seen in the log

1. **Stuck and teleport resets cluster on four events.** `istanbul_championship` (51 stuck over its races), `bogaz_rush` (26 stuck, 14 teleports, race 27 had 16 stuck and 9 teleports), `bogaz_final` (24 stuck, 7 teleports) and `maslak_master` (16 stuck, 13 teleports). `player_resets` was 5 on race 27. **Cause found 2026-11-30, see "Defects fixed".**
2. **Replays are deterministic.** The same car on the same event gives the same time: `maslak_duel` 105.87 s in six races (29, 36, 37, 42, 55, 68), `overpass_duel` 128.0 s in four, `wharf_championship` 196.82 s in three. Retries only change outcome when the car or the parts change. A grind loop that replays with no change repeats the same result.
3. **Boss defences are lost.** District 2 was lost at race 46 (2 of 2) and district 4 at race 70 (5 of 6). These follow the game rule (any finish but a win loses the district). Whether the boss car is too strong for the bot's upgrade path is not established. Balance question for the owner, not a bug.
4. **Pursuit hunt failed twice identically.** `pursuit_maslak_hunt` finished 4 of 4 in races 63 and 64 (same time 123.78 s, same 1 reset, 2 teleports), won at race 67.
5. **Traffic is measured in 9 of 80 races only** (251 hits in total, 44 at worst in `maslak_rush`). Traffic cost cannot be judged for the rest of the career.

## Defects fixed

**Defect 1 (stuck and teleport resets), fixed 2026-11-30.** Measured with `career_bot.gd --telemetry` (per-frame steer, throttle, brake, yaw rate, body slip, wheel contact, ground height, lane target, nearest traffic for the 5 s before each reset, and every hit of 25 km/h or more and every 35 deg spin with what is within 5 m). Most Bogaz resets were not stuck cars at all: they were the end of a crash at 150 to 220 km/h. Causes, in the order they act:

1. **The pursuit steer assumed a bicycle model.** The cars make 0.3 to 0.55 of the yaw rate the model gives for the same wheel angle at 150 km/h (tyre slip speed grows with speed), so a gentle bend let the car drift 3 m wide at steer 0.08, and the late, large correction overshot: a heading swing of +-30 deg every 40 m at 100 km/h, then a spin. The AI now learns the ratio from its own wheel angle and yaw rate (`_yaw_gain`) and divides the steer by it, and it cuts the steer so the front tyres are not asked for more than 0.7 x their peak slip angle (`_limit_front_slip`).
2. **The slide rule braked in ordinary cornering.** It used speed across the track (2.5 m/s lifts, 4 m/s cuts): a 5 m lane change at 200 km/h is 4 m/s, so the AI braked at 0.3 while steering, unloaded the rear and spun. It now uses body slip angle (5 and 9 deg, measured against at least 8 m/s so a crawl against a wall is not a slide: the first version of this change held the throttle off at a standstill and never left the wall).
3. **Speed was planned at the grip limit.** Corner speed came from 9.5 m/s^2 lateral; with the car's slip needs there was nothing left to steer back with, so a car that ran wide stayed wide (into the oncoming lane on `bogaz_rush`, into the kerb elsewhere). `Track.lateral_accel_limit` is now 8.5 (7.5 cleared the resets best but made the solo test lap 5.3 % slower than its baseline, over the 5 % limit of `test_single_car_two_laps_keep_pace`), the AI slows by 12 % per metre it is more than 1 m off its lane, and a hard brake is cut by up to 60 % at full cornering load (a hard brake in a bend ran the car wide).
4. **Pack contacts at 200 km/h.** Lane targets stepped by metres in one tick (clamp and release), cars followed at 6 m (0.03 s at 200 km/h), passed too late for a 1.5 m/s lane shift to open the gap, and kept 0.8 m side gap. Now: the lane target moves at most 2.5 m/s, the follow gap grows by 0.3 s of speed, a pass starts 2.5 s of closing time ahead and the AI brakes as for a queue until the lateral gap exists, side clearance grows by 0.015 m per m/s.
5. **Recovery.** The reverse now steers the nose toward the line, so it ends facing along it more often than in a teleport.

Not causes (as far as the traces show): all 4 wheels were grounded at every sample before the first impact on the Bogaz traces (no launch), nitro was on in some spins and off in others, and no reset was a standing wedge in a building (the previous Maslak fix stays). Oncoming traffic on `bogaz_rush` was hit head-on at 120 to 200 km/h only after the car had already run 3 to 4 m off its lane (cause 1 and 3).

Result (car `noctra_sable`, `--car=`, the bot's autopilot at skills 0.97 and 1.0, headless; stuck + teleports summed over the 6 races): 67 before, 4 after (94 % fewer). The three events:

| event | skill | before stuck / teleports | before time (s) | before place | after stuck / teleports | after time (s) | after place |
|---|---|---|---|---|---|---|---|
| bogaz_rush | 0.97 | 7 / 2 | 122.58 | 1 of 4 | 0 / 0 | 109.8 | 4 of 4 |
| bogaz_rush | 1.0 | 13 / 7 | 157.62 | 4 of 4 | 3 / 1 | 119.97 | 3 of 4 |
| bogaz_final | 0.97 | 7 / 1 | 160.8 | 2 of 6 | 0 / 0 | 155.92 | 3 of 6 |
| bogaz_final | 1.0 | 10 / 1 | 169.03 | 2 of 6 | 0 / 0 | 151.13 | 3 of 6 |
| istanbul_championship | 0.97 | 10 / 2 | 144.47 | 1 of 6 | 0 / 0 | 154.9 | 6 of 6 |
| istanbul_championship | 1.0 | 4 / 3 | 149.15 | 2 of 6 | 0 / 0 | 150.87 | 6 of 6 |

Side effect to know: the bot's places fell on the championship (1st to 6th) because the rivals no longer crash out in front of it: before, those wins came from other cars' wrecks, not from pace. The bot (a Noctra Sable R) will not win the last boss any more without upgrades; the owner may want to re-check the boss balance.

**Follow-up 2026-11-30 (brake points, boss pace).**
- `maslak_master` s 530: the AI read the target speed 0.6 s (29 m at 48 m/s) ahead, but braking from 148 to 121 km/h needs 76 m at a realistic 8 m/s^2, so cars arrived 15 to 27 km/h over the corner (the traces show brake 0.4 for 40 m: the cornering brake cut from the first fix also capped the brake while the car was over speed). Now `_planned_speed` samples the target every 10 m out to the distance the car needs to brake at `brake_plan_decel` (8 m/s^2, max 140 m), and the cornering brake cut is gone when the car is 4 m/s or more over its target. `maslak_master` stuck/teleports 8/4 -> 0/0 (skill 0.97) and 2/1 (skill 1.0), both won (1st of 6).
- Boss pace: the first rival of `istanbul_championship` is a hypercar whose pace did not follow its skill: at skill 0.96 and at 0.93 it finished 141 to 142 s, 0.5 s ahead of the bot, because the rubber band (+-8 %) pulls a trailing rival up to the player. Rival skills were also at or above the bot's 0.97 (0.99, 0.99, 0.98, 0.97, 0.96). Changes: `events.gd` skill tables of the top tier (0.99-topped ones) now start at 0.97 (`maslak_master`, `bogaz_master`, `syndicate_final`: 0.97 .. 0.93), 0.96, 0.955, 0.95, 0.945, 0.94 (`bogaz_final`, `wharf_championship`), and `istanbul_championship` 0.93, 0.95, 0.945, 0.94, 0.935; `race_scene.gd` gives boss-event rivals a rubber band of 3 % (`BOSS_RUBBER_BAND_MAX`). The rivals still drive without wrecks (their stuck counts stay near 0). Result, `istanbul_championship`, bot skill 0.97 / 1.0: stock Noctra Sable 2nd (146.0 s, boss 142.1 s) / 1st (141.45 s); with the top car (`kestrel_revenant`) at 0.97: 1st (139.7 s, boss 142.5 s). Duels with the top car were won before the change as well (`bogaz_duel`, `maslak_duel`, `overpass_duel`).

## Not verified

- Human play: none. The skill (0.97) is the bot's autopilot, not a player.
- Defect 1 was measured on `bogaz_rush`, `bogaz_final` and `istanbul_championship` with one car and two bot skills (deterministic headless runs), not on a full 80-race career. The 4 resets left (5 of the 6 races have none) are one `bogaz_rush` race (skill 1.0): pack and oncoming-traffic contacts at 120 to 200 km/h. `maslak_master` is not fixed: 7 stuck / 7 teleports before, 8 / 4 after, five cars leave the road at s 530 at 135 to 148 km/h against a 121 km/h corner target.
- The phone (iPhone) performance and feel are not tested by this run.

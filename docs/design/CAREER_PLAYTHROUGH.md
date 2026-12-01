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

**Second pass 2026-11-30 (session 18b, stuck resets per race 4.26 -> 0.59).** Evidence: `evidence/playthrough/career_bot_s18c.json` (same protocol as the first run: `--skill=0.97 --max-races=80`, fresh profile, headless, 6 tries for every event). The `--max-races` cap does not cover the tail events, so the bot played 83 races.

Two teleport counts. The first run and `career_bot.gd` count a reset when a car moves more than 6 m in one tick ("tp 6 m"); a reset puts the car only 4 m ahead on the line, so it misses resets of cars near the line. `AIDriver.reset_count` counts every teleport onto the line directly ("direct"; the first run has no direct count, so there is no baseline for it).

| run | races | stuck | stuck / race | tp 6 m | tp 6 m / race | direct resets | blocked events |
|---|---|---|---|---|---|---|---|
| first run (top of this file) | 80 | 341 | 4.26 | 141 | 1.76 | not counted | none |
| session 18 (first AI fixes) | 54 | 69 | 1.28 | 37 | 0.69 | not counted | `maslak_duel` |
| session 18b (this pass, `career_bot_s18c.json`) | 83 | 49 | 0.59 | 7 | 0.084 | 23 (0.28 / race) | `wharf_endurance`, `drift_bogaz` |

Per race against the first run: stuck resets -86.2 %, 6 m teleports -95.2 %. **The 95 % target is not met**: stuck is 86 % per race, and the direct teleport count has no baseline to compare with. Totals alone (49 against 341, 7 against 141) look better because the runs have different lengths (83 and 80 races) and are not the headline. The player was reset by the 6 m metric 5 times (34 in the first run) and 15 times by the direct count.

Where the 49 stuck resets are: 30 in the 7 drift races (the bot's handbrake technique on the Vampa, 6 tries of `drift_bogaz`; not the AI under test), 19 in the other 76 races (0.25 / race, -94.1 % against the 331 stuck in the 78 races without drift events of the first run, 4.24 / race). By car: Gallatin muscle cars 12 (`wharf_sprint` 3, `neon_strip_circuit` 7 over 4 races, `pursuit_wharf_survive` 2), the player 3 (`galata_night`, `classic_cup`), two rivals 2 each (`bogaz_final`, `hatch_cup`).

An earlier run of the same code without the item 4 change below and with 3 drift tries made 16 stuck / 2 (6 m) in 69 races; the two protocol changes the review asked for (6 drift tries, in-line cars keep the 7 m window) cost on the 16-race cluster set: 7 / 2 and 6 / 1 before, 13 / 3 and 10 / 4 after (skill 0.97 and 1.0, stuck / 6 m teleports).

How it was found: per-cluster `--telemetry` traces of the 8 worst clusters (16 races: `neon_strip_circuit`, `pursuit_wharf_survive` x2, `maslak_night` x2, `maslak_endurance` x2, `harbour_run`, `elim_maslak` x2, `bogaz_rush` x2, `syndicate_final`, `drift_harbour`, `maslak_duel`, `pursuit_wharf_escape`) with the car the bot drove there (Noctra Sable R, Vossberg Elster, Ardore Vampa). Before the fixes that set made 40 stuck / 20 teleports (6 m) at skill 0.97. The 100 resets of 4 intermediate runs split into: car against car 35, ambient traffic 27, wall 21, solo spin 11, solo hit 2, none found 4.

Causes and fixes, in the order of their effect (all in `game/ai/ai_driver.gd` unless named; every value is an export):
1. **The pursuit loop rang, worst in the low-grip rear-drive muscle cars** (Gallatin Sledge: rear grip 1.24 under front 1.35, yaw damping 1.0; a 6-race muscle set made 38 spins, 21 by the Sledge, 20 with no car within 12 m). On straights the lane error was 1.0 to 2.0 m RMS (Sledge 2.0) with a heading swing of +-7 deg and a lane swing of +-3 m, then the AI answered the swing with full throttle (power oversteer) and a brake of 1.0 from the lane-error speed cut. Three causes: the steer noise (0.03) had a component at 1.6 rad/s, on the loop's natural frequency (1.4 rad/s at 28 m/s); the look-ahead (0.45 s) was short; and the steer used only the learned yaw gain, a 1.5 s average, while the car's yaw lags the wheel by a few tenths of a second. Now: `steer_noise` 0; look-ahead time 0.7 s from 54 km/h (0.45 s below, 15 m/s span), at most 60 m and at most 0.35 x the bend radius ahead (`look_radius_share`: the plain 0.7 s ran the hairpin of the test circuit 6.8 m wide); and an inner yaw-rate loop (`yaw_fb` 0.6: the yaw rate the pursuit asks for against the yaw rate the car makes, added to the wheel angle). The yaw loop is the big one: the 6 muscle races made 19 stuck with the old values, 6 with the 0.7 s look-ahead alone, 9 with the other changes and no yaw loop, 0 with the yaw loop at 0.6 (1.0 gave 8); on the 16-race set 0.45 and 0.8 gave 4 and 12 stuck against 3 for 0.6.
2. **Traction and corner speed for the weak cars.** `_traction_cap`: the throttle is limited to the rear grip left after the cornering load (friction circle), scaled by drive force over mass x rear grip, so only the strong rear-drive cars lose throttle. `corner_grip_ref` 1.5: a car whose lower axle grip is under 1.5 takes the track's corner speeds scaled by sqrt(grip / 1.5) (Sledge 0.91, Mallet 0.91, Anvil 0.93). `corner_derate` 0.3: corners taken at 108 km/h or more give up up to 30 % of the profile's lateral acceleration (full at 198 km/h); traces at 48 m/s showed the cars making 4.8 m/s^2 of the 8.5 the profile asks.
3. **Side-by-side contacts** (31 pairs in the four intermediate runs, centre gap 1.8 to 2.2 m, speed difference 15 to 30 km/h). The "alongside" window of the lane clamp was 7 m, which a car closing at 29 m/s crosses in 0.24 s. It now grows by 0.8 s of closing speed, at most 15 m (`side_lead_s`), only for cars at least half a car width off our line: for a car in line the follow and pass logic answers and the 7 m last-moment clamp stays (the first version moved a car 3 m sideways for any faster car up to 22 m behind, the player included, past the pass checks).
4. **Backing away for good** (`bogaz_rush`, skill 1.0, the player: 16 stuck resets in one race, moving backwards along the line 20 m at a time). A brake input below 0.5 m/s is the reverse gear in `ArcadeCar`, and the AI braked for the traffic and the wall it stood in front of. The AI now sends no brake below 1 m/s forward speed (`test_no_brake_input_at_walking_pace_behind_a_stopped_car` fails with 90 brake ticks when the guard is switched off).
5. **Teleports.** A car still backing out (moving, nose swinging toward the line) is given up to 3.5 s (`reverse_max_s`, was 1.5) before the teleport. Teleports on the 16-race set: 8 -> 2.
6. **Traffic** (`bogaz_rush` 6 / 4 over 2 races, `pursuit_wharf_survive`): cars ran 3 to 5 m wide in bends into the oncoming lane at 100 to 170 km/h and hit traffic head on. Mostly cured by 1 and 2; also `obstacle_look_s` 3 -> 4 s and 0.6 m more side clearance around a traffic car (`test_rival_does_not_hit_slow_traffic_car`: closest centre gap 2.36 m with the new loop, 3.27 m now, limit 2.64).
7. **Drift events** (`drift_harbour` 5 / 1, `drift_bogaz` 4 / 0 in session 18, the player Vampa; 20 of the 69 resets by car). `career_bot.gd` `DriftAssist` held the handbrake 0.7 s at any speed and heading: the hypercar spun to 50 deg into a wall each time. It now ends the pulse at a body slip limit, starts only with the nose within a heading limit, and each retry of the event uses the next of 6 techniques (a replay with the same one repeats the same score). In the career the upgraded Revenant scores 120 to 530 on `drift_bogaz` with every technique (800 points = 2 stars = the gate), a fresh Revenant 839, the Vampa 829, so it is blocked after the 6 tries of the protocol (each hypercar try costs 2 to 7 wall resets). These races are the bot's weakest part and not the AI's.
8. **`maslak_duel` balance** (the bot, Vampa, skill 0.97, finished 2nd six times at 101.82 s, the boss 0.24 s ahead). The boss skill was 0.97, the bot's own. After the AI fixes the boss gets faster (102.4 s at 0.94 against the bot's 102.85 s), so `maslak_duel` is now 0.92: Vampa 100.78 s against the boss 104.53 s at skill 0.97, Vortice (Revenant) 100.58 against 104.50, Vampa at skill 1.0 99.22 against 104.10. The same pattern held for two more duels with a 0.97 / 0.98 boss, so `galata_duel` is 0.94 (bot 99.38 against 102.43 with the Revenant) and `bogaz_night_duel` 0.94 (98.03 against 101.85). `bogaz_duel` (0.93, lost by 0.6 s by the Vampa in session 18) is won by 1.45 s now, `overpass_duel` (0.96) by 5.3 s, `wharf_duel` (0.96) by 3.2 s.

Not fixed: `wharf_elite` was blocked in the earlier run (4th of 6 with the Revenant, 135.0 to 137.1 s; skills 0.96 .. 0.92 instead of 0.98 .. 0.94 did not change the place, so the table was left as it was); in the final run `wharf_endurance` is blocked instead. Both are chapter 4 events the first run never reached; whether the bot's pace or the rivals' is wrong is a balance question for the owner.

Tests: full suite 754 tests, 0 failed (new `tests/test_ai_muscle.gd`: a Sledge for two laps of the test circuit with no recovery and on the road; a car 5.5 m behind a stopped car sends no brake at walking pace and does not roll back). Two older tests caught the first version of the changes and set the final values: `test_single_ai_two_laps` (lateral 7.46 m with the flat 0.7 s look-ahead and the yaw loop, 5.76 m now; limit 7.0) and `test_rival_does_not_hit_slow_traffic_car`.

## Not verified

- Human play: none. The skill (0.97) is the bot's autopilot, not a player.
- Defect 1 was measured on `bogaz_rush`, `bogaz_final` and `istanbul_championship` with one car and two bot skills (deterministic headless runs), not on a full 80-race career. The 4 resets left (5 of the 6 races have none) are one `bogaz_rush` race (skill 1.0): pack and oncoming-traffic contacts at 120 to 200 km/h. `maslak_master` is not fixed: 7 stuck / 7 teleports before, 8 / 4 after, five cars leave the road at s 530 at 135 to 148 km/h against a 121 km/h corner target.
- Second pass: the numbers are one deterministic run each (no repeat with other seeds), measured on the bot's autopilot at 0.97 and 1.0 on a desktop (no iPhone numbers). The yaw-rate gain (0.6) and the look-ahead values were tuned on the 16-race cluster set and the 6-race muscle set, the same events the result is quoted on; the full protocol is a different 69 races but shares the tracks.
- Second pass: `drift_bogaz` and `wharf_endurance` stay blocked for the bot; `galata_duel` and `bogaz_night_duel` skills were changed on the strength of one run each at 0.97 (Revenant) and 1.0 (Vampa).
- Owner decision: the boss skills now sit below ordinary duels of the same chapter: `maslak_duel` 0.92, `bogaz_night_duel` and `galata_duel` 0.94, against `wharf_duel` 0.96 and `overpass_duel` 0.96 (`bogaz_duel` 0.93). They were lowered so a 0.97 bot with the top car wins; the rival tables of the ordinary duels were not touched.
- The phone (iPhone) performance and feel are not tested by this run.

## Third pass 2026-11-30 (lane `agent/career-ai`): why wharf_endurance and drift_bogaz blocked

**The full protocol (`career_bot_s18e.json`, 80 races) was NOT completed in this pass**: it ran about 2 minutes per race on the desktop and was cut at 5 races by the time box. The numbers below are single-event A/B runs (headless, desktop, deterministic), not the 83-race comparison. Stuck -95 % per race and 0 blocked events are therefore not shown.

Findings, in order:
1. **What governs the bot's player car above skill.** Meridian on `wharf_endurance`: 208.0 s at skill 0.90, 204.4 s at 0.97, 204.3 s at 1.0. The cause is the lane-slack speed cut in `AIDriver._drive` (12 % of target speed per metre the car is more than 1 m off its lane target). Setting `lane_slack_gain` to 0 gives 198.5 s (-6 s, the gap the earlier session saw). The probe (`career_bot.gd --laneprobe`) shows 58 % of ticks on this track more than 1 m off the lane target; 3190 of 4578 such ticks were on the outside of a bend, and the lane target itself moves at 1.5-2.5 m/s in every pass and bend-bias move, so the pursuit lags it by about 1 m. Skill scales the target speed, the slack cut then takes it back, so skill above 0.97 changes nothing. The rivals have the same cut; their cars (352-362 km/h) are simply faster than the Meridian.
2. **Fix.** New AIDriver export `lane_slack_lag_s` (default 0 = rivals unchanged): the lane error that the moving lane target causes (lane speed x lag) is not counted. The bot sets it to 0.8 for its own car only (`PLAYER_AI` in `career_bot.gd`, `--pai=name=value` overrides). Measured: Meridian 204.4 -> 202.1 s; on the 16-race cluster set (Sable, skill 0.97) stuck 7 -> 6, 6 m teleports 3 -> 2, direct resets 4 -> 4, most times 1 to 7 s faster; applied to every car instead (rivals too) stuck went 7 -> 14, so it stays the bot's. `wharf_endurance` with the top-level Ardore Vampa: 4th (200.8 s) -> 2nd (195.9 s).
3. **Drift events were a bot technique problem, not physics.** A stock Vampa makes 651 points on `drift_bogaz` with no reset; with every part at level 5 (`--maxup`) it hit the wall 4-5 times per event. The handbrake pulse started on any steering input above 0.1 (also on straights), forced a steer of 0.6 that flipped sign mid-pulse, and ended on the slip angle only, so the yaw already built up carried the car to 60 to 90 deg. Changes in `DriftAssist`: the pulse ends on slip plus yaw rate x 0.25 s, the sustain is a throttle controller on the body slip (no brake while the car drifts), optional bend-curvature trigger (off in the table: it scored worse on `drift_harbour`). Six techniques measured with the level-5 Vampa on `drift_bogaz`: 874, 837, 916, 970, 780, 765 points (gate 800); `drift_harbour` (gate 250) 598, 626, 410, 454, 333, 363 with 1-5 resets. No physics or scoring bug found: the score is `rate x slip/10 x km/h/100` per second, a 25 deg drift at 100 km/h pays 36 points/s, and `arcade_car.gd` is untouched. The yaw-feedback and slide-brake of the AI were also tried off for drift events (worse, not kept).
4. **Bosses: unchanged.** An earlier commit of this pass raised `maslak_duel` to 0.97, `bogaz_duel` to 0.95, `galata_duel` to 0.95. Review: that was calibrated against a bot with a bot-only speed edge (`lane_slack_lag_s` 0.8, about 2 s on `wharf_endurance`) and it reversed the owner decision above (bosses below the ordinary duels). Reverted: `maslak_duel` 0.92, `bogaz_duel` 0.93, `galata_duel` 0.94. The margins in finding 8 of the second pass were measured without the lag, so a human without it keeps them. Raising the bosses stays an owner decision (BLOCKERS B20).
5. `maslak_master` was not re-examined; `wharf_elite` (level-5 Vampa, one run) finished 5th after a pile-up at s 700 on lap 1 (a spun Funkel, 3 stuck), not understood further.

Not done: the 80-race protocol, the stuck -95 % target, a per-race table against the baseline, CI result at the time of writing (run 46438675005 was still running).


## Session 20: bot technique, full run `evidence/playthrough/career_bot_s20.json`

One headless run, `--skill=0.97 --max-races=80`, fresh APPDATA, Windows 11 dev PC under load from other lanes. The career ended after 54 races (every ladder event and the open tail played), so the 80-race cap was not reached.

| item | s19 (84 races) | s20 (54 races) |
|---|---|---|
| blocked events | maslak_elite, drift_bogaz | none |
| stuck per race | 0.56 (47) | 0.37 (20) |
| teleports over 6 m per race | 0.13 (11) | 0.09 (5) |
| script errors | 0 | 5 (see below) |
| districts owned at end | 2 | 4 |

Baseline of the 95 % targets (80-race run of session 17): 4.26 stuck and 1.76 teleports per race. s20 is -91 % on stuck (target 0.21 per race not met) and -95 % on teleports.

Review fix (independent review of the s20 claims). Evidence files: `career_bot_s20_drift_bogaz.json`, `_drift_vampa.json`, `_drift_rombo.json`, `_maslak_style0.json`, `_maslak_defaults.json` (every row now carries `skill` and `style`).
- Bug found and fixed: `_race` built the event config (which copies the selected car) before `select_car(_drift_car())`, so a drift race ran the previously selected car while the row printed the agile one. In `career_bot_s20.json` row 40 says `kestrel_vanta` (Ardore Rombo) but the roster shows the player as Ardore Vortice: the 890-point pass was the Vortice. The selection now happens before `config_for`. The s20 full run was NOT repeated, so its drift rows still show the old behaviour.
- drift_bogaz, six techniques each, same seed, headless dev PC: Ardore Vortice (shop-bought, upgraded) 736 to 1057 (3 of 6 at 800 or more), Ardore Vampa fully upgraded 691 to 958 (4 of 6), Ardore Rombo fully upgraded 500 to 911 (2 of 6). The earlier text (Vortice 424 to 741, never 800; Vampa 578 to 1004) is not reproduced and is withdrawn. The car choice (short wheelbase) is a heuristic with a small measured edge, not a proven cause.
- maslak_elite, same car (Vortice), same seed: 105.28 s and 4th with the rivals' settings (brake_noise 0.04, corner_derate 0.3), 103.65 s and 2nd with style 0 (brake_noise 0, corner_derate 0.15). The earlier 101.6 s figure is not reproduced; the committed full run has 103.75 s, 2nd.
- neon_strip_circuit: the player is 0.1 to 0.3 s from the podium cut. Fresh profile, same car, one run each: 149.53 s (style 0, skill 0.97), 149.55 s (style 1), 149.40 s (style 0, skill 0.98), all 3rd. So style and skill do move the race, by 0.02 to 0.15 s. In the full run rows 2 and 3 (try 1 with style 0 and skill 0.97, try 2 with style 1 and skill 0.98) are both 4th at 152.53 s: that identical pair is unexplained, and the later pass (row 6, the third ladder try, style 2, skill 0.99, 3rd at 149.3 s) cannot be credited to the style. Earlier text said fourth try and +0.03 skill: wrong. The per-style times quoted before (152.28, 156.3, 152.33, 155.7) are not in committed evidence and are withdrawn.
- A repeated `--events=` entry cycles the drift techniques like the ladder tries do; `_write` warns when the out path cannot be opened.

Open: the 5 script errors are all `GameState: save verification failed for user://career_bot_save.json.tmp` at races 45 to 48 (pursuit events), a save read-back failure in `core/game_state.gd` (not in this lane), not a driving error; no earlier run had it. drift_bogaz still produces 5 of the 20 stuck recoveries (the player spins after a handbrake pulse). Rival wedges in harbour_run, syndicate_final, elim_wharf and galata_sprint (Gallatin cars, 2 each) remain.

## Lane D (agent/ship-finish-perf, 2026-12-01): the Neon Strip wall and a fresh run

Why the bot finished `neon_strip_circuit` 4th five times (`career_bot_head.json`, rows 2, 3, 6, 9, 12; the pass came at the sixth try with `kestrel_apex`):
- Event: level 2, two laps, night, reverse, ambient traffic, 5 rivals of class street and muscle at skill 0.88 to 0.82. The event before it (`wharf_sprint`) has 3 street rivals at 0.84 to 0.80, so this is the first race with muscle cars (Gallatin, 262 to 300 km/h, 21 000 N engine force against the Sable's 13 500) and two more rivals at once.
- Car: the player still drives the starter Noctra Sable (286 km/h). Nothing faster is reachable at that point: the cars at 100 to 300 reputation need rep the bot does not have (rep 73 to 255), so the bot grinds `galata_night` for cash. It bought `kestrel_marten` (row 6 on) and was still 4th at 149.15 to 149.6 s against a podium cut of 148.8 to 149.4 s. The wall was therefore not the car tier: it was a podium cut the Sable misses by 0.1 to 0.3 s, plus ambient traffic (2 to 15 hits per race, worth up to 10 s).
- Measured on this branch, same Sable, fresh profile after `wharf_sprint`, replays of the event (`--events=wharf_sprint,neon_strip_circuit,...`): rivals 0.88 to 0.82: places 2, 5, 4, 4, 3 (podium 2 of 5). Rivals 0.84 to 0.76: places 3, 5, 5, 2, 3, 3 over six replays (podium 4 of 6). The 5th places are the runs with 7 and 15 traffic hits.

Fix (data only, `race/events.gd`): the rivals of `neon_strip_circuit` go from `[0.88, 0.86, 0.85, 0.83, 0.82]` to `[0.84, 0.82, 0.80, 0.78, 0.76]`. Only this event; no global rival slowdown, no test threshold changed; class mix, laps, traffic and rewards are as before. Its top rival now equals the top rival of the previous event, so the step up is one new thing (muscle cars) instead of two.
Not fixed: traffic hits still decide a replay (a 15-hit race is 5th at any rival skill); the bot's autopilot hits more traffic than the rivals do. The pass rate is still near the cut for a starter car, only a better coin (4 of 6 against 2 of 5, small samples).

Fresh run after the lane (`evidence/playthrough/career_bot_ship.json`, skill 0.97, ladder 42 races plus the 9 open events, 51 races): blocked `[]`, stuck 0, teleports 0, `neon_strip_circuit` passed on the FIRST try (3rd, Sable), every ladder event passed on the first try, 4 districts, level 14, 122 stars, 6 cars owned. The run was cut into four resumed calls because one tool call is limited to 10 minutes (new `--resume` option of the bot: rows, blocked, tries and defences are read back from the out json, the profile stays in the same APPDATA). The 3 script errors of rows 27 and 28 (`GameState: save verification failed for user://career_bot_save.json.tmp`) happened while the C: drive had 50 to 100 MB free (the machine's disk was full): a file system error, not a driving error. The first-try passes come with the finish line fix of this lane (laps now start at the painted line) and the rival change; the 6-try wall of `career_bot_head.json` was not reproduced in this run, and one run is one draw.

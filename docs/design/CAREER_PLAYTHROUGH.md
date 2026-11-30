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

1. **Stuck and teleport resets cluster on four events.** `istanbul_championship` (51 stuck over its races), `bogaz_rush` (26 stuck, 14 teleports, race 27 had 16 stuck and 9 teleports), `bogaz_final` (24 stuck, 7 teleports) and `maslak_master` (16 stuck, 13 teleports). `player_resets` was 5 on race 27. The cause is not established: the bot records the reset, not the place. Next step: log the position at each reset.
2. **Replays are deterministic.** The same car on the same event gives the same time: `maslak_duel` 105.87 s in six races (29, 36, 37, 42, 55, 68), `overpass_duel` 128.0 s in four, `wharf_championship` 196.82 s in three. Retries only change outcome when the car or the parts change. A grind loop that replays with no change repeats the same result.
3. **Boss defences are lost.** District 2 was lost at race 46 (2 of 2) and district 4 at race 70 (5 of 6). These follow the game rule (any finish but a win loses the district). Whether the boss car is too strong for the bot's upgrade path is not established. Balance question for the owner, not a bug.
4. **Pursuit hunt failed twice identically.** `pursuit_maslak_hunt` finished 4 of 4 in races 63 and 64 (same time 123.78 s, same 1 reset, 2 teleports), won at race 67.
5. **Traffic is measured in 9 of 80 races only** (251 hits in total, 44 at worst in `maslak_rush`). Traffic cost cannot be judged for the rest of the career.

## Defects fixed

None in this pass. The bot ran clean: 0 script errors, 0 blocked events, exit 0.

## Not verified

- Human play: none. The skill (0.97) is the bot's autopilot, not a player.
- The log does not give the place of each teleport, so defect 1 is not explained.
- The phone (iPhone) performance and feel are not tested by this run.

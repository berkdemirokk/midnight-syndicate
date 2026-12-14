# Pursuit events on the Bosphorus street: repetitions before and after the fix

Events: `pursuit_harbour_chase` and `pursuit_wharf_survive` (track Bogaz, 3 laps, traffic and police on).
Unfixed code: commit `de0cae954` plus the bot instrumentation only (the `stuck_police` / `boxed_by_police` columns). Fixed code: branch `final/pursuit`.
Machine: the owner's Windows 11 desktop, Godot 4.7.2 stable (console build), headless, `--fixed-fps 60`. Desktop numbers, not phone numbers. Date: 2026-12-14.
Cause and fix: see `ROOT_CAUSE.md` in this folder.

## How each run was made

One Godot process per run, each with its own empty profile folder (`APPDATA` override), at most three at a time:

```
APPDATA=<empty folder> "$GODOT" --headless --audio-driver Dummy --fixed-fps 60 --path game \
  -s res://devtools/career_bot_boot.gd -- --out=<run>.json <bot arguments>
```

Bot arguments by kind of run:

| kind | bot arguments |
|---|---|
| career | `--skill=0.97 --car=bosfor_yildirim --maxup --events=[<warm-up race>,]<event>` |
| career, skill +0.000k | the same with `--skill=0.9701` to `0.9704` |
| varied | `--skill=<0.90 to 0.99> --car=<car> [--maxup] --events=<event>` |

The career condition is what the CI career bot drives in these two events: skill 0.97, the car `bosfor_yildirim`, fully upgraded (372 km/h).
The bot is close to deterministic: a fresh process with the same arguments repeats the same race. To get different career-condition races the
event is run after one other race in the same process (the warm-up race), which changes the state the pursuit race starts from. On the unfixed
code eight warm-ups gave only three different races per event (the result depends on the kind of track loaded before), so the fresh run and four
runs with the skill moved in the fourth decimal are added. The column "same result as" marks a run whose time, position and hit count repeat an
earlier run of the table: it is the same race again, not an independent sample. The varied runs change the car (7 cars), the upgrades and the skill.

Columns: `stuck` = stuck-rule resets of any car in the race, `teleports` = a car moved more than 6 m in one frame, `resets` = stuck resets that
moved the car, `traffic hits` = contacts counted by the traffic system, `boxed_by_police` = stuck events of the player classified as a police
stop (bust clock running and a police car in the way, see `ROOT_CAUSE.md`); it is counted inside `stuck`, never instead of it.
Every run is in the tables, in the order of its file name. No run was left out.

Each run file under `reps/` (fixed code) and `reps_before/` (unfixed code) is the bot's own JSON without its `report` key (the career coverage
summary of all 85 events, 20 KB, the same boilerplate in every run) and without whitespace. Nothing else was changed. These runs were made
without `--telemetry` (a telemetry run writes 0.6 to 1 MB).

## Fixed code: pursuit_harbour_chase

| # | run | car | upgrades | top km/h | skill | kind | warm-up race | pos | time s | finished | stuck | teleports | resets | traffic hits | boxed_by_police | stuck cars | same result as |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | h_c0_fresh | bosfor_yildirim | max | 372 | 0.97 | career | - | 1/4 | 152.83 | yes | 0 | 0 | 0 | 11 | 0 | - | - |
| 2 | h_c1 | bosfor_yildirim | max | 372 | 0.97 | career | midnight_time_trial | 1/4 | 165.32 | yes | 0 | 0 | 0 | 7 | 0 | - | - |
| 3 | h_c2 | bosfor_yildirim | max | 372 | 0.97 | career | maslak_time_trial | 1/4 | 152.97 | yes | 0 | 0 | 0 | 9 | 0 | - | - |
| 4 | h_c3 | bosfor_yildirim | max | 372 | 0.97 | career | yildirim_cumba_sprint | 1/4 | 166.37 | yes | 0 | 0 | 0 | 21 | 0 | - | - |
| 5 | h_c4 | bosfor_yildirim | max | 372 | 0.97 | career | galata_sprint | 1/4 | 152.97 | yes | 0 | 0 | 0 | 9 | 0 | - | h_c2 |
| 6 | h_c5 | bosfor_yildirim | max | 372 | 0.97 | career | yildirim_isinma | 1/4 | 166.37 | yes | 0 | 0 | 0 | 21 | 0 | - | h_c3 |
| 7 | h_c6 | bosfor_yildirim | max | 372 | 0.97 | career | drift_harbour | 1/4 | 165.32 | yes | 0 | 0 | 0 | 7 | 0 | - | h_c1 |
| 8 | h_c7 | bosfor_yildirim | max | 372 | 0.97 | career | drift_bogaz | 1/4 | 165.32 | yes | 0 | 0 | 0 | 7 | 0 | - | h_c1 |
| 9 | h_c8 | bosfor_yildirim | max | 372 | 0.97 | career | yildirim_okul_drift | 1/4 | 166.37 | yes | 0 | 0 | 0 | 21 | 0 | - | h_c3 |
| 10 | h_s1_skill_0.9701 | bosfor_yildirim | max | 372 | 0.9701 | career, skill +0.0001 | - | 1/4 | 152.65 | yes | 0 | 0 | 0 | 6 | 0 | - | - |
| 11 | h_s2_skill_0.9702 | bosfor_yildirim | max | 372 | 0.9702 | career, skill +0.0002 | - | 1/4 | 152.63 | yes | 0 | 0 | 0 | 9 | 0 | - | - |
| 12 | h_s3_skill_0.9703 | bosfor_yildirim | max | 372 | 0.9703 | career, skill +0.0003 | - | 1/4 | 153.10 | yes | 0 | 0 | 0 | 12 | 0 | - | - |
| 13 | h_s4_skill_0.9704 | bosfor_yildirim | max | 372 | 0.9704 | career, skill +0.0004 | - | 1/4 | 152.52 | yes | 0 | 0 | 0 | 9 | 0 | - | - |
| 14 | h_v01_bosfor_yildirim_max_90 | bosfor_yildirim | max | 372 | 0.90 | varied | - | 3/4 | 169.18 | yes | 0 | 0 | 0 | 13 | 0 | - | - |
| 15 | h_v02_bosfor_yildirim_max_93 | bosfor_yildirim | max | 372 | 0.93 | varied | - | 2/4 | 165.67 | yes | 0 | 0 | 0 | 8 | 0 | - | - |
| 16 | h_v03_bosfor_yildirim_max_95 | bosfor_yildirim | max | 372 | 0.95 | varied | - | 1/4 | 154.52 | yes | 0 | 0 | 0 | 9 | 0 | - | - |
| 17 | h_v04_bosfor_yildirim_max_99 | bosfor_yildirim | max | 372 | 0.99 | varied | - | 1/4 | 164.45 | yes | 0 | 0 | 0 | 17 | 0 | - | - |
| 18 | h_v05_bosfor_yildirim_stock_97 | bosfor_yildirim | stock | 352 | 0.97 | varied | - | 1/4 | 161.38 | yes | 0 | 0 | 0 | 14 | 0 | - | - |
| 19 | h_v06_kestrel_revenant_max_96 | kestrel_revenant | max | 382 | 0.96 | varied | - | 2/4 | 167.88 | yes | 0 | 0 | 0 | 8 | 0 | - | - |
| 20 | h_v07_kestrel_revenant_stock_92 | kestrel_revenant | stock | 362 | 0.92 | varied | - | 2/4 | 165.37 | yes | 0 | 0 | 0 | 8 | 0 | - | - |
| 21 | h_v08_kestrel_apex_max_98 | kestrel_apex | max | 358 | 0.98 | varied | - | 1/4 | 161.67 | yes | 0 | 0 | 0 | 6 | 0 | - | - |
| 22 | h_v09_kestrel_strike_max_94 | kestrel_strike | max | 346 | 0.94 | varied | - | 1/4 | 154.92 | yes | 0 | 0 | 0 | 10 | 0 | - | - |
| 23 | h_v10_noctra_titan_stock_91 | noctra_titan | stock | 262 | 0.91 | varied | - | 1/4 | 166.02 | yes | 0 | 0 | 0 | 13 | 0 | - | - |
| 24 | h_v11_kestrel_gtr_max_97 | kestrel_gtr | max | 332 | 0.97 | varied | - | 2/4 | 165.12 | yes | 0 | 0 | 0 | 78 | 0 | - | - |
| 25 | h_v12_arden_bruiser_max_99 | arden_bruiser | max | 288 | 0.99 | varied | - | 2/4 | 178.02 | yes | 0 | 0 | 0 | 27 | 0 | - | - |

**pursuit_harbour_chase**: 25 runs, 0 with a stuck event, teleport or reset (0 %), 20 distinct results; stuck events 0, teleports 0, stuck resets 0, boxed_by_police 0, not finished 0, CAREER_BOT_STALL 0, script errors 0; traffic hits mean 14.4, race time mean 161.6 s

## Fixed code: pursuit_wharf_survive

| # | run | car | upgrades | top km/h | skill | kind | warm-up race | pos | time s | finished | stuck | teleports | resets | traffic hits | boxed_by_police | stuck cars | same result as |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | w_c0_fresh | bosfor_yildirim | max | 372 | 0.97 | career | - | 1/4 | 147.38 | yes | 0 | 0 | 0 | 5 | 0 | - | - |
| 2 | w_c1 | bosfor_yildirim | max | 372 | 0.97 | career | midnight_time_trial | 1/4 | 151.70 | yes | 0 | 0 | 0 | 3 | 0 | - | - |
| 3 | w_c2 | bosfor_yildirim | max | 372 | 0.97 | career | maslak_time_trial | 1/4 | 151.77 | yes | 0 | 0 | 0 | 3 | 0 | - | - |
| 4 | w_c3 | bosfor_yildirim | max | 372 | 0.97 | career | yildirim_cumba_sprint | 1/4 | 147.40 | yes | 0 | 0 | 0 | 7 | 0 | - | - |
| 5 | w_c4 | bosfor_yildirim | max | 372 | 0.97 | career | galata_sprint | 1/4 | 151.77 | yes | 0 | 0 | 0 | 3 | 0 | - | w_c2 |
| 6 | w_c5 | bosfor_yildirim | max | 372 | 0.97 | career | yildirim_isinma | 1/4 | 147.40 | yes | 0 | 0 | 0 | 7 | 0 | - | w_c3 |
| 7 | w_c6 | bosfor_yildirim | max | 372 | 0.97 | career | drift_harbour | 1/4 | 151.70 | yes | 0 | 0 | 0 | 3 | 0 | - | w_c1 |
| 8 | w_c7 | bosfor_yildirim | max | 372 | 0.97 | career | drift_bogaz | 1/4 | 151.70 | yes | 0 | 0 | 0 | 3 | 0 | - | w_c1 |
| 9 | w_c8 | bosfor_yildirim | max | 372 | 0.97 | career | yildirim_okul_drift | 1/4 | 147.40 | yes | 0 | 0 | 0 | 7 | 0 | - | w_c3 |
| 10 | w_s1_skill_0.9701 | bosfor_yildirim | max | 372 | 0.9701 | career, skill +0.0001 | - | 1/4 | 147.43 | yes | 0 | 0 | 0 | 7 | 0 | - | - |
| 11 | w_s2_skill_0.9702 | bosfor_yildirim | max | 372 | 0.9702 | career, skill +0.0002 | - | 1/4 | 147.43 | yes | 0 | 0 | 0 | 7 | 0 | - | w_s1 |
| 12 | w_s3_skill_0.9703 | bosfor_yildirim | max | 372 | 0.9703 | career, skill +0.0003 | - | 1/4 | 147.47 | yes | 0 | 0 | 0 | 6 | 0 | - | - |
| 13 | w_s4_skill_0.9704 | bosfor_yildirim | max | 372 | 0.9704 | career, skill +0.0004 | - | 1/4 | 147.37 | yes | 0 | 0 | 0 | 5 | 0 | - | - |
| 14 | w_v01_bosfor_yildirim_max_90 | bosfor_yildirim | max | 372 | 0.90 | varied | - | 2/4 | 158.02 | yes | 0 | 0 | 0 | 6 | 0 | - | - |
| 15 | w_v02_bosfor_yildirim_max_93 | bosfor_yildirim | max | 372 | 0.93 | varied | - | 1/4 | 151.30 | yes | 0 | 0 | 0 | 7 | 0 | - | - |
| 16 | w_v03_bosfor_yildirim_max_95 | bosfor_yildirim | max | 372 | 0.95 | varied | - | 1/4 | 149.35 | yes | 0 | 0 | 0 | 5 | 0 | - | - |
| 17 | w_v04_bosfor_yildirim_max_99 | bosfor_yildirim | max | 372 | 0.99 | varied | - | 1/4 | 146.02 | yes | 0 | 0 | 0 | 6 | 0 | - | - |
| 18 | w_v05_bosfor_yildirim_stock_97 | bosfor_yildirim | stock | 352 | 0.97 | varied | - | 2/4 | 158.12 | yes | 0 | 0 | 0 | 6 | 0 | - | - |
| 19 | w_v06_kestrel_revenant_max_96 | kestrel_revenant | max | 382 | 0.96 | varied | - | 2/4 | 157.62 | yes | 0 | 0 | 0 | 4 | 0 | - | - |
| 20 | w_v07_kestrel_revenant_stock_92 | kestrel_revenant | stock | 362 | 0.92 | varied | - | 1/4 | 155.08 | yes | 0 | 0 | 0 | 6 | 0 | - | - |
| 21 | w_v08_kestrel_apex_max_98 | kestrel_apex | max | 358 | 0.98 | varied | - | 1/4 | 152.55 | yes | 0 | 0 | 0 | 6 | 0 | - | - |
| 22 | w_v09_kestrel_strike_max_94 | kestrel_strike | max | 346 | 0.94 | varied | - | 1/4 | 153.95 | yes | 0 | 0 | 0 | 7 | 0 | - | - |
| 23 | w_v10_noctra_titan_stock_91 | noctra_titan | stock | 262 | 0.91 | varied | - | 2/4 | 161.48 | yes | 0 | 0 | 0 | 9 | 0 | - | - |
| 24 | w_v11_kestrel_gtr_max_97 | kestrel_gtr | max | 332 | 0.97 | varied | - | 1/4 | 149.23 | yes | 0 | 0 | 0 | 5 | 0 | - | - |
| 25 | w_v12_arden_bruiser_max_99 | arden_bruiser | max | 288 | 0.99 | varied | - | 1/4 | 167.50 | yes | 0 | 0 | 0 | 24 | 0 | - | - |

**pursuit_wharf_survive**: 25 runs, 0 with a stuck event, teleport or reset (0 %), 19 distinct results; stuck events 0, teleports 0, stuck resets 0, boxed_by_police 0, not finished 0, CAREER_BOT_STALL 0, script errors 0; traffic hits mean 6.3, race time mean 151.9 s

## Unfixed code: pursuit_harbour_chase

| # | run | car | upgrades | top km/h | skill | kind | warm-up race | pos | time s | finished | stuck | teleports | resets | traffic hits | boxed_by_police | stuck cars | same result as |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | h_c0_fresh | bosfor_yildirim | max | 372 | 0.97 | career | - | 1/4 | 189.98 | yes | 0 | 0 | 0 | 29 | 0 | - | - |
| 2 | h_c1 | bosfor_yildirim | max | 372 | 0.97 | career | midnight_time_trial | 1/4 | 191.83 | yes | 0 | 0 | 0 | 33 | 0 | - | - |
| 3 | h_c2 | bosfor_yildirim | max | 372 | 0.97 | career | maslak_time_trial | 4/4 | 228.55 | yes | 0 | 0 | 0 | 29 | 0 | - | - |
| 4 | h_c3 | bosfor_yildirim | max | 372 | 0.97 | career | yildirim_cumba_sprint | 1/4 | 196.25 | yes | 0 | 0 | 0 | 35 | 0 | - | - |
| 5 | h_c4 | bosfor_yildirim | max | 372 | 0.97 | career | galata_sprint | 4/4 | 228.55 | yes | 0 | 0 | 0 | 29 | 0 | - | h_c2 |
| 6 | h_c5 | bosfor_yildirim | max | 372 | 0.97 | career | yildirim_isinma | 1/4 | 196.25 | yes | 0 | 0 | 0 | 35 | 0 | - | h_c3 |
| 7 | h_c6 | bosfor_yildirim | max | 372 | 0.97 | career | drift_harbour | 1/4 | 191.83 | yes | 0 | 0 | 0 | 33 | 0 | - | h_c1 |
| 8 | h_c7 | bosfor_yildirim | max | 372 | 0.97 | career | drift_bogaz | 1/4 | 191.83 | yes | 0 | 0 | 0 | 33 | 0 | - | h_c1 |
| 9 | h_c8 | bosfor_yildirim | max | 372 | 0.97 | career | yildirim_okul_drift | 1/4 | 196.25 | yes | 0 | 0 | 0 | 35 | 0 | - | h_c3 |
| 10 | h_s1_skill_0.9701 | bosfor_yildirim | max | 372 | 0.9701 | career, skill +0.0001 | - | 1/4 | 192.05 | yes | 0 | 0 | 0 | 44 | 0 | - | - |
| 11 | h_s2_skill_0.9702 | bosfor_yildirim | max | 372 | 0.9702 | career, skill +0.0002 | - | 2/4 | 206.20 | yes | 0 | 0 | 0 | 31 | 0 | - | - |
| 12 | h_s3_skill_0.9703 | bosfor_yildirim | max | 372 | 0.9703 | career, skill +0.0003 | - | 1/4 | 200.70 | yes | 0 | 0 | 0 | 40 | 0 | - | - |
| 13 | h_s4_skill_0.9704 | bosfor_yildirim | max | 372 | 0.9704 | career, skill +0.0004 | - | 3/4 | 200.98 | yes | 0 | 0 | 0 | 22 | 0 | - | - |
| 14 | h_v01_bosfor_yildirim_max_90 | bosfor_yildirim | max | 372 | 0.90 | varied | - | 4/4 | 229.00 | yes | 1 | 0 | 0 | 38 | 0 | player Aerovane Aurelion x1 | - |
| 15 | h_v02_bosfor_yildirim_max_93 | bosfor_yildirim | max | 372 | 0.93 | varied | - | 1/4 | 196.47 | yes | 0 | 0 | 0 | 36 | 0 | - | - |
| 16 | h_v03_bosfor_yildirim_max_95 | bosfor_yildirim | max | 372 | 0.95 | varied | - | 1/4 | 192.10 | yes | 1 | 1 | 1 | 32 | 0 | Blackridge Wildfire x1 | - |
| 17 | h_v04_bosfor_yildirim_max_99 | bosfor_yildirim | max | 372 | 0.99 | varied | - | 1/4 | 210.12 | yes | 0 | 0 | 0 | 193 | 0 | - | - |
| 18 | h_v05_bosfor_yildirim_stock_97 | bosfor_yildirim | stock | 352 | 0.97 | varied | - | 4/4 | 238.28 | yes | 1 | 0 | 0 | 51 | 0 | Blackridge Ironclad x1 | - |
| 19 | h_v06_kestrel_revenant_max_96 | kestrel_revenant | max | 382 | 0.96 | varied | - | 4/4 | 222.82 | yes | 2 | 1 | 1 | 35 | 0 | player Aerovane Vantaro x2 | - |
| 20 | h_v07_kestrel_revenant_stock_92 | kestrel_revenant | stock | 362 | 0.92 | varied | - | 1/4 | 213.10 | yes | 1 | 0 | 0 | 38 | 0 | Blackridge Ironclad x1 | - |
| 21 | h_v08_kestrel_apex_max_98 | kestrel_apex | max | 358 | 0.98 | varied | - | 1/4 | 200.70 | yes | 0 | 0 | 0 | 29 | 0 | - | - |
| 22 | h_v09_kestrel_strike_max_94 | kestrel_strike | max | 346 | 0.94 | varied | - | 1/4 | 202.45 | yes | 0 | 0 | 0 | 37 | 0 | - | - |
| 23 | h_v10_noctra_titan_stock_91 | noctra_titan | stock | 262 | 0.91 | varied | - | 2/4 | 208.40 | yes | 0 | 0 | 0 | 30 | 0 | - | - |
| 24 | h_v11_kestrel_gtr_max_97 | kestrel_gtr | max | 332 | 0.97 | varied | - | 1/4 | 186.10 | yes | 0 | 0 | 0 | 25 | 0 | - | - |
| 25 | h_v12_arden_bruiser_max_99 | arden_bruiser | max | 288 | 0.99 | varied | - | 2/4 | 208.20 | yes | 0 | 0 | 0 | 38 | 0 | - | - |

**pursuit_harbour_chase**: 25 runs, 5 with a stuck event, teleport or reset (20 %), 20 distinct results; stuck events 6, teleports 2, stuck resets 2, boxed_by_police 0, not finished 0, CAREER_BOT_STALL 0, script errors 0; traffic hits mean 40.4, race time mean 204.8 s

## Unfixed code: pursuit_wharf_survive

| # | run | car | upgrades | top km/h | skill | kind | warm-up race | pos | time s | finished | stuck | teleports | resets | traffic hits | boxed_by_police | stuck cars | same result as |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | w_c0_fresh | bosfor_yildirim | max | 372 | 0.97 | career | - | 4/4 | 221.53 | yes | 0 | 0 | 0 | 31 | 0 | - | - |
| 2 | w_c1 | bosfor_yildirim | max | 372 | 0.97 | career | midnight_time_trial | 2/4 | 191.75 | yes | 1 | 1 | 1 | 27 | 0 | player Aerovane Aurelion x1 | - |
| 3 | w_c2 | bosfor_yildirim | max | 372 | 0.97 | career | maslak_time_trial | 2/4 | 210.47 | yes | 1 | 0 | 0 | 32 | 0 | player Aerovane Aurelion x1 | - |
| 4 | w_c3 | bosfor_yildirim | max | 372 | 0.97 | career | yildirim_cumba_sprint | 4/4 | 208.90 | yes | 2 | 1 | 1 | 24 | 0 | player Aerovane Aurelion x2 | - |
| 5 | w_c4 | bosfor_yildirim | max | 372 | 0.97 | career | galata_sprint | 2/4 | 207.47 | yes | 1 | 0 | 0 | 33 | 0 | player Aerovane Aurelion x1 | - |
| 6 | w_c5 | bosfor_yildirim | max | 372 | 0.97 | career | yildirim_isinma | 4/4 | 208.90 | yes | 2 | 1 | 1 | 24 | 0 | player Aerovane Aurelion x2 | w_c3 |
| 7 | w_c6 | bosfor_yildirim | max | 372 | 0.97 | career | drift_harbour | 2/4 | 191.75 | yes | 1 | 1 | 1 | 27 | 0 | player Aerovane Aurelion x1 | w_c1 |
| 8 | w_c7 | bosfor_yildirim | max | 372 | 0.97 | career | drift_bogaz | 2/4 | 191.75 | yes | 1 | 1 | 1 | 27 | 0 | player Aerovane Aurelion x1 | w_c1 |
| 9 | w_c8 | bosfor_yildirim | max | 372 | 0.97 | career | yildirim_okul_drift | 4/4 | 208.90 | yes | 2 | 1 | 1 | 24 | 0 | player Aerovane Aurelion x2 | w_c3 |
| 10 | w_s1_skill_0.9701 | bosfor_yildirim | max | 372 | 0.9701 | career, skill +0.0001 | - | 1/4 | 199.57 | yes | 0 | 0 | 0 | 46 | 0 | - | - |
| 11 | w_s2_skill_0.9702 | bosfor_yildirim | max | 372 | 0.9702 | career, skill +0.0002 | - | 2/4 | 190.50 | yes | 1 | 1 | 1 | 32 | 0 | player Aerovane Aurelion x1 | - |
| 12 | w_s3_skill_0.9703 | bosfor_yildirim | max | 372 | 0.9703 | career, skill +0.0003 | - | 4/4 | 238.67 | yes | 0 | 0 | 0 | 51 | 0 | - | - |
| 13 | w_s4_skill_0.9704 | bosfor_yildirim | max | 372 | 0.9704 | career, skill +0.0004 | - | 2/4 | 212.33 | yes | 0 | 0 | 0 | 40 | 0 | - | - |
| 14 | w_v01_bosfor_yildirim_max_90 | bosfor_yildirim | max | 372 | 0.90 | varied | - | 3/4 | 220.02 | yes | 0 | 0 | 0 | 53 | 0 | - | - |
| 15 | w_v02_bosfor_yildirim_max_93 | bosfor_yildirim | max | 372 | 0.93 | varied | - | 2/4 | 218.47 | yes | 1 | 0 | 0 | 35 | 0 | player Aerovane Aurelion x1 | - |
| 16 | w_v03_bosfor_yildirim_max_95 | bosfor_yildirim | max | 372 | 0.95 | varied | - | 4/4 | 230.67 | yes | 0 | 0 | 0 | 52 | 0 | - | - |
| 17 | w_v04_bosfor_yildirim_max_99 | bosfor_yildirim | max | 372 | 0.99 | varied | - | 2/4 | 205.57 | yes | 0 | 0 | 0 | 27 | 0 | - | - |
| 18 | w_v05_bosfor_yildirim_stock_97 | bosfor_yildirim | stock | 352 | 0.97 | varied | - | 2/4 | 193.32 | yes | 3 | 0 | 2 | 34 | 0 | Blackridge Ironclad x2, player Aerovane Aurelion x1 | - |
| 19 | w_v06_kestrel_revenant_max_96 | kestrel_revenant | max | 382 | 0.96 | varied | - | 2/4 | 219.95 | yes | 1 | 0 | 0 | 37 | 0 | player Aerovane Vantaro x1 | - |
| 20 | w_v07_kestrel_revenant_stock_92 | kestrel_revenant | stock | 362 | 0.92 | varied | - | 4/4 | 231.40 | yes | 3 | 2 | 2 | 29 | 0 | Kairova Kagero x1, player Aerovane Vantaro x2 | - |
| 21 | w_v08_kestrel_apex_max_98 | kestrel_apex | max | 358 | 0.98 | varied | - | 1/4 | 189.42 | yes | 0 | 0 | 0 | 34 | 0 | - | - |
| 22 | w_v09_kestrel_strike_max_94 | kestrel_strike | max | 346 | 0.94 | varied | - | 3/4 | 224.27 | yes | 2 | 0 | 0 | 54 | 0 | Blackridge Wildfire x1, player Aerovane Furore x1 | - |
| 23 | w_v10_noctra_titan_stock_91 | noctra_titan | stock | 262 | 0.91 | varied | - | 4/4 | 223.18 | yes | 0 | 0 | 0 | 43 | 0 | - | - |
| 24 | w_v11_kestrel_gtr_max_97 | kestrel_gtr | max | 332 | 0.97 | varied | - | 1/4 | 179.42 | yes | 0 | 0 | 0 | 26 | 0 | - | - |
| 25 | w_v12_arden_bruiser_max_99 | arden_bruiser | max | 288 | 0.99 | varied | - | 4/4 | 206.98 | yes | 0 | 0 | 0 | 56 | 0 | - | - |

**pursuit_wharf_survive**: 25 runs, 14 with a stuck event, teleport or reset (56 %), 21 distinct results; stuck events 22, teleports 9, stuck resets 11, boxed_by_police 0, not finished 0, CAREER_BOT_STALL 0, script errors 0; traffic hits mean 35.9, race time mean 209.0 s

## Repeatability

Of 17 configurations that were run more than once on the same code (matrix runs against telemetry runs of the same arguments), 14 gave
the same race to 0.01 s and 3 did not: unfixed harbour at skill 0.99 (221.38 s and 210.12 s), unfixed wharf after `maslak_time_trial`
(207.47 s twice and 210.47 s, the same stuck event at s 1006, t 36.8 s in all three), fixed harbour with `kestrel_gtr` (165.12 s with
78 traffic hits in the matrix, 163.75 s with 15 in the replay). Each table row is the one run that was made for it; no run was repeated to
get a better row. Two more unfixed harbour runs, after `bogaz_time_trial` and `wharf_time_trial`, repeated run `h_c1` to 0.01 s (191.83 s,
stuck 0, 33 hits) and were replaced in the matrix by other warm-ups; they are not in the tables.

## Runs that died and were rerun

Other work on the same PC uses a GPU capture runner that kills every Godot process when it stops a capture. A process of this matrix that
died without the bot's closing line (`CAREER_BOT races=`) was started again from an empty profile by the run script (up to three tries), and
only the complete run is in the tables. The same holds for the test runs. Processes that died this way:

- `h_c8_after_yildirim_okul_drift` (unfixed code)
- `w_c1_after_midnight_time_trial` (unfixed code)
- `w_c6_after_drift_harbour` (fixed code)
- `w_c7_after_drift_bogaz` (fixed code)
- `gen12_fixed` (fixed code, general sample)
- `fixed_h_chase` (fixed code, chase trace)
- `fixed_w_chase` (fixed code, chase trace)
- `final2_t2` (test batch), 2 times
- `fix_t2` (test batch)

## General sample (regression check)

`--skill=0.97 --max-races=12` from a fresh profile, once on each code version. The career diverges after the first race (its result changes
cash and reputation, so the bot picks other events), so the rows are compared as a sample, not race by race.

| # | event | car | before: pos | time s | stuck | teleports | traffic hits | errors | after: pos | time s | stuck | teleports | traffic hits | errors |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | wharf_sprint | noctra_sable | 2/4 | 74.00 | 0 | 0 | 14 | 0 | 3/4 | 62.57 | 0 | 0 | 1 | 0 |
| 2 | neon_strip_circuit | noctra_sable | 2/6 | 133.08 | 0 | 0 | 15 | 0 | 2/6 | 124.70 | 0 | 0 | 2 | 0 |
| 3 | midnight_time_trial | noctra_sable | 1/1 | 48.52 | 0 | 0 | -1 | 0 | 1/1 | 48.57 | 0 | 0 | -1 | 0 |
| 4 | overpass_duel / galata_night | noctra_sable | 1/2 | 95.87 | 0 | 0 | -1 | 0 | 1/5 | 83.15 | 0 | 0 | -1 | 0 |
| 5 | harbour_run / overpass_duel | arden_havoc | 1/6 | 148.85 | 0 | 0 | -1 | 0 | 1/2 | 100.73 | 0 | 0 | -1 | 0 |
| 6 | syndicate_final / harbour_run | arden_havoc | 1/6 | 149.45 | 0 | 0 | -1 | 0 | 1/6 | 149.52 | 0 | 0 | -1 | 0 |
| 7 | maslak_sprint / syndicate_final | kestrel_marten | 1/4 | 54.93 | 0 | 0 | -1 | 0 | 1/6 | 148.18 | 0 | 0 | -1 | 0 |
| 8 | bogaz_circuit / maslak_sprint | kestrel_marten | 1/6 | 99.57 | 0 | 0 | -1 | 0 | 1/4 | 55.12 | 0 | 0 | -1 | 0 |
| 9 | maslak_night / bogaz_circuit | kestrel_vanta | 1/6 | 105.53 | 0 | 0 | -1 | 0 | 1/6 | 99.28 | 0 | 0 | -1 | 0 |
| 10 | bogaz_final / maslak_night | kestrel_vanta | 1/6 | 148.07 | 0 | 0 | -1 | 0 | 1/6 | 105.05 | 0 | 0 | -1 | 0 |
| 11 | maslak_time_trial / bogaz_final | kestrel_vanta | 1/1 | 52.68 | 0 | 0 | -1 | 0 | 1/6 | 144.87 | 0 | 0 | -1 | 0 |
| 12 | bogaz_duel / maslak_time_trial | kestrel_vanta | 1/2 | 50.33 | 0 | 0 | -1 | 0 | 1/1 | 51.75 | 0 | 0 | -1 | 0 |

Before: 12 races, errors 0, stuck 0, teleports 0. After: 12 races, errors 0, stuck 0, teleports 0.

## Bot-level regression check

A deterministic unit reproduction exists (`game/tests/test_ai_two_way_traffic.gd`, see `ROOT_CAUSE.md`). The whole-race check is this matrix:
it passes when every run of both events ends with `stuck=0`, `tp=0`, a finished race with a full result list and no `CAREER_BOT_STALL` line.
A short form of it is six runs that all fail on the unfixed code (five without a warm-up race and the CI stall itself):

```
for a in "--skill=0.95 --car=bosfor_yildirim --maxup --events=pursuit_harbour_chase" \
         "--skill=0.96 --car=kestrel_revenant --maxup --events=pursuit_harbour_chase" \
         "--skill=0.97 --car=bosfor_yildirim --events=pursuit_harbour_chase" \
         "--skill=0.97 --car=bosfor_yildirim --events=pursuit_wharf_survive" \
         "--skill=0.92 --car=kestrel_revenant --events=pursuit_wharf_survive" \
         "--skill=0.97 --car=bosfor_yildirim --maxup --events=maslak_time_trial,pursuit_wharf_survive"; do
  <the command above with $a>      # each line of output must read stuck=0 tp=0
done
```

The last line is the CI stall itself: on the unfixed code it stops the player at s 1006 m, t 36.8 s beside the guard rail, as in the CI row.

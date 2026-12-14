# Game loop audit, STREET EMPIRE, branch final/loopaudit, base commit a0d0a2bfb (2026-12-14)

Auditor run, nothing trusted from old results. Windows 11, RTX 5060 Ti 8 GB, Godot 4.7.2 stable, every run with `--audio-driver Dummy`.
Desktop evidence only: nothing here is iPhone evidence.

## Result in one paragraph
Six headless test runs (80 test files, 596 cases summed over the runs, 0 failed, exit code 0 each), the career bot (20 real races on a
fresh profile across two processes, save and resume, 0 errors) and 14 real-scene GPU captures (7 districts x day and night) support the
loop. One real defect: **25 of 26 garage strings (GarageText) have no Catalan text**, so the garage shows English in Catalan, and no test
catches it (test_ui checks only tr and en). Gaps (not defects): reward "paid once" is only indirectly proven, "all 30 cars can be raced" is
proven for load, spec and physics but only 5 cars were raced in a real race scene, 85 of 85 is proven at gate level, not by playing 85 races.

## Commands (all from the worktree root, GODOT = C:/Users/berk/tools/godot/Godot_v4.7.2-stable_win64_console.exe)
Headless tests: `"$GODOT" --headless --audio-driver Dummy --fixed-fps 60 --path game -s res://tests/run_tests.gd -- --only=<list>`

| Run | Test files | Cases | Failed | Exit |
|---|---|---|---|---|
| A | test_onboarding, test_car_shop, test_modify_purchase_flow, test_persistence_restart, test_save_failure, test_economy, test_game_state, test_flow_e2e, test_first_race, test_iap, test_l10n_coverage, test_guided_upgrade, test_free_build, test_goals | 91 | 0 | 0 |
| B | test_events, test_career2, test_career_stuck, test_progression_gates, test_race_start, test_finish_banner, test_ui_results_money, test_results_phone, test_ui_settings, test_modes, test_pursuit_mode, test_pursuit_state, test_pursuit_survive, test_escape_event, test_traffic, test_ai_traffic | 112 | 0 | 0 |
| C | test_audio, test_audio_layers, test_race_scene, test_ui_menu_fixes, test_car_validation, test_progression_gates, test_career_bot, test_race_start_districts, test_time_of_day, test_district_defence, test_pursuit_menu, test_pursuit_heat, test_pursuit_tactics, test_event_race, test_gap_fixes, test_ai_traffic, test_traffic_lanes | 129 | 0 | 0 |
| D | test_audio_engine, test_audio_cc0, test_audio_measured, test_window_close_music, test_handling_feel, test_fx, test_city_catalog, test_city_entitlement, test_city_race, test_steer_hold_cars, test_touch_layout, test_mobile_readiness, test_settings, test_ui_hud_w6, test_ui_results_polish, test_ui_main_menu, test_records_screen | 124 | 0 | 0 |
| E | test_ui, test_garage, test_ui_career_ladder, test_ui_district_map, test_domination, test_smoke, test_feel_fx, test_hud_draws, test_district_galata, test_district_yildirim, test_career_names | 65 | 0 | 0 |
| F | test_vehicle, test_handling, test_modes, test_audio_layers, test_district_dolapdere, test_district_taksim, test_district_nisantasi, test_ui_career_districts, test_city_registry, test_ui_settings, test_ui_fit | 75 | 0 | 0 |

(test_progression_gates, test_ai_traffic, test_modes, test_audio_layers, test_ui_settings appear in two runs: totals are summed run counts.)
Not run: the other ~450 test files (rendering, world dressing, perf, net tests); no full-suite run was made in this audit.

Career bot, fresh empty profile folder (APPDATA redirected):
- `career_bot_boot.gd -- --skill=0.97 --max-races=14 --out=bot_a.json` then, same folder, `--max-races=20 --resume`.
- Pursuit sample (separate profile): `--events=pursuit_harbour_chase,bogaz_escape,pursuit_wharf_escape,pursuit_wharf_survive --max-races=4 --no-cities --no-tail`.
- Day/night capture (GPU, serial runner): `--capture=tod_tracks --tods=day,night --tracks=<district>`; first attempt with all seven tracks in one process was killed by the runner at 6.04 GB (rc=91, after 5 shots), rerun one district per process, all rc=0 (peak 4.2 GB).

## Bot numbers (profile prof_a, 20 races, ladder, skill 0.97)
- 20 of 20 races finished and passed, 0 busted, 0 blocked, 0 stuck, 0 teleports, 0 script errors, 0 negative cash, 54 stars, level 8.
- Process 1 (races 1-14): cash 6,880 -> 28,744, rep 60 -> 3,488, 5 cars owned. Process 2 (`--resume`, races 15-20): rep and cash continued from process 1
  (race 15 rep 3,788 = 3,488 + 300), ended cash 152,924, rep 5,073. Includes one district defence (overpass_duel, won).
- Purchases seen as cash drops: noctra_sable -> arden_havoc (race 5), kestrel_marten (7), kestrel_vanta (9), bosfor_yildirim (13).
  Saved profile (user://career_bot_save.json, version 9): owned_cars 5, selected bosfor_yildirim, upgrades persisted per car
  (bosfor_yildirim and kestrel_vanta all four parts level 5, noctra_sable engine 4 nitro 3 tires 5 weight 4, ...), iap block empty (no purchase).
- Pursuit sample: 4 of 4 pursuit events finished (escape / survive / chase), not busted, errors 0. Stuck events: 2 (rival Kairova Kagero on GuardRails in
  pursuit_harbour_chase and pursuit_wharf_survive, the player was not stuck). Cash 27,100 -> 9,720 on the third event = a car bought.
- The bot starts the profile directly at the first event: it does not walk the onboarding screens (the tests do).

## The 21 items
| # | Item | Status | Evidence |
|---|---|---|---|
| 1 | New profile, onboarding | pass | test_onboarding (10 cases: onboards once, old save counts as onboarded, step screen, coach steps, skip, controls text clear of touch pads, first race bonus once), test_flow_e2e, test_first_race. Bot skips the screens. |
| 2 | Car select | pass | test_car_shop test_selection_feeds_race_config, test_garage carousel, test_flow_e2e (selects the bought car). Bot drives the fastest owned car (selected_car saved). |
| 3 | Buy a car | pass | test_car_shop test_buy_flow: short cash blocks and changes nothing, affordable buy spends exact price, "no double buy", rep gate, negative price refused, owned car survives reload (uses fake catalog cars); test_game_state test_spend_more_than_cash_fails; real cars: test_flow_e2e and 4 bot purchases. |
| 4 | Upgrade and stat effect | pass | test_modify_purchase_flow: exact price charged, level +1, engine force rises, refused without cash, refused at max level; test_game_state test_upgrade_costs_and_max_level; bot upgraded all four parts. Only engine force is asserted for the stat effect; tires, nitro, weight effects are covered elsewhere (test_race_scene owned upgrades do not tune rivals), not per part here. |
| 5 | Upgrade and paint persist | pass | test_persistence_restart test_full_career_survives_restart (paint 1e5aa0, engine level 2, cash, owned car), second restart, torn main, missing main, stale staging; test_modify_purchase_flow test_upgrade_survives_reopen; bot `--resume` kept 5 cars and upgrades. |
| 6 | Race start, countdown, finish | pass | test_race_scene (countdown runs and race starts, autopilot completes a lap with results, bounded wait for unfinished rivals, retry), test_race_start, test_race_start_districts, bot 24 real races. |
| 7 | Reward once and only once | partial | test_race_scene test_finished_race_pays_table_rewards (1st pays table cash and rep, 6th pays nothing), test_goals (claim pays once), test_onboarding first race bonus once. Code: race_manager emits race_finished once (_end_race stops physics). Missing: no test calls _on_race_finished or record_result twice for one race. Smallest check: finish a race, call `scene._on_race_finished(results)` again, assert cash and rep unchanged. Note a replayed race pays again by design. |
| 8 | Career progress, 85 of 85 reachable | partial | test_progression_gates: 85 events with built tracks (73 Istanbul + 12 Barcelona), every gate opens with wins, with podiums and boss wins, city catalog / ladder / map agree, v8 save opens; test_events, test_career2, test_career_stuck pass. Bot played 20 ladder events in order (districts 1-3 ladder) and unlocks followed. Not shown: 85 races actually played this run (bot report lists the rest as unreached). 12 Barcelona events: availability in_development, `is_playable` only in debug builds, so a release build reaches 73, not 85 (test_progression_gates asserts this on purpose). |
| 9 | Save after race, reopen | pass | bot: process 2 started from the saved profile and continued cash, rep, cars and passed events; test_persistence_restart. |
| 10 | Save failure | pass | test_save_failure (3): failed commit emits save_failed per write, one SaveNotice node for a burst, in-memory state kept, normal commit silent, last good save kept and next commit retries; test_game_state blocked backup keeps primary. The notice node is asserted, its on-screen pixels are not. |
| 11 | All 30 cars load and can be raced | partial | test_car_validation (loops all 30 catalog ids plus police): scene loads (hard check), LOD0-2 and nodes, spec physical, wheels on ground, within mesh limits; test_steer_hold_cars and test_drift_exit drive every available car on a flat world. In the real race scene the bot raced 5 cars (noctra_sable, arden_havoc, kestrel_marten, kestrel_vanta, bosfor_yildirim). Smallest check: a test or capture scenario that starts RaceScene with each of the 30 ids, autopilot 15 s, asserts no script errors and the car moved. |
| 12 | 7 districts, day and night | pass | GPU capture `tod_tracks`, 14 of 14 shots (maslak, bogaz, galata, yildirim, dolapdere, taksim, nisantasi x day, night): scene loads, race starts, HUD at 10 s after GO, no dev-track error. Contact sheet docs/art/review/final_production/loop/tod_7districts_day_night.jpg (desktop render at 1920x1061, not iPhone; player car noctra_sable). test_race_start_districts covers night starts, test_time_of_day day and night. Bot played maslak/bogaz/wharf events in the career. |
| 13 | Pursuit: start, busted, escaped | pass | test_pursuit_mode (police spawn, heat, roadblock, bust when parked next to police, escape pays cash, finished player cannot be busted), test_pursuit_state, test_escape_event (bust shows a result with no reward, escape event runs to a result), test_pursuit_survive; test_race_scene busted race cannot be paused. Bot: 4 of 4 real pursuit events finished (escaped / survived, not busted). Busted outcome only in tests, not in a bot race. |
| 14 | Traffic in races | pass | test_traffic (counts per preset, lane clearance, push on contact, wedged respawn, five-AI race with traffic finishes), test_ai_traffic, test_traffic_lanes. Bot logs traffic_hits per race (15-34 in busy events). |
| 15 | Sound and music start/stop | pass (logic only) | Dummy driver: no sound was heard. test_audio (31 cases incl. all streams load, loops seamless, music crossfade and duck, race rotates, release drops streams, interruption mutes master until resume, UI sounds do not error), test_audio_layers, test_audio_engine, test_audio_cc0, test_audio_measured, test_window_close_music. 0 errors across all runs. |
| 16 | Nitro | pass | test_vehicle test_nitro (top speed with nitro, start and end signals), test_audio test_nitro_loop_only_with_nitro, test_gap_fixes, upgrades "nitro" level bought by the bot. |
| 17 | Pause, resume, pause over settings | pass | test_race_scene test_pause_toggles_tree_paused (pause pauses the tree, resume unpauses), test_ui_menu_fixes test_pause_panel_hidden_behind_settings (hidden while Settings is open, restored after, reference freed), test_gap_fixes pause restart. |
| 18 | Results screen | pass | test_race_scene (results visible after finish), test_finish_banner, test_ui_results_money, test_results_phone, test_ui_results_polish, test_ui_fit (main menu, pause, results at phone sizes). |
| 19 | Economy sanity | pass | test_economy (rewards follow stars, cash caps before integer addition, career cost ratio in the 1.5-2x band, cash table falls with place), test_progression_gates test_economy_band_with_and_without_city_packs, test_game_state spend/refuse cases; bot: cash never negative in 20 races, payouts rise with place (e.g. 1st on maslak_endurance +30,800, 3rd on bogaz_rush +9,240 after +reputation). |
| 20 | No IAP or store button in 1.0 | pass | test_free_build: PURCHASES_ENABLED false, even with a store backend installed no shop button on the main menu (phone and desktop layout), no sku can be bought, a city for sale has no buy button, no other screen references the store; test_iap (16) pass; bot iap block empty. |
| 21 | Four languages have every key | **fail** | I18n.DICT: 778 keys, all four languages present (independent script l10n_check.py, 0 gaps); test_l10n_coverage passes (career keys, 4 langs, same format specifiers); Barcelona city strings 22 of 22 complete. **GarageText (ui/garage/garage_text.gd): 25 of 26 keys lack "ca"** (only garage.car_buy has it), so the Catalan garage falls back to English (garage.car_select SELECT, car_selected, class labels, finish, modify, not_enough_car ...). test_ui test_i18n_keys_complete_and_used checks only tr and en for I18n and does not read GarageText, so no test sees this. |

## Defects
1. major, item 21: 25 GarageText keys have no Catalan (list in `python l10n_check.py game/ui/garage/garage_text.gd`). Fix: add "ca" to each entry (or move to I18n.DICT), and extend test_ui / test_l10n_coverage to check tr, en, es, ca for GarageText.DICT.
2. minor, tests: test_ui only checks tr and en for all I18n keys (es and ca of the other 778 keys are clean today by script, no test guards them). Add es and ca.
3. minor, bot observation: in pursuit_harbour_chase and pursuit_wharf_survive a rival (Kairova Kagero) hit "stuck" on GuardRails once each (bot_p.json rows 1 and 4). Player unaffected, race finished.

## Gaps and the smallest checks
- Item 7: double-finish call test (above).
- Item 11: race each of the 30 cars in RaceScene for 15 s.
- Item 8: bot full run (`career_bot_boot.gd` without --max-races, hours) was not done here; earlier q85 run is old evidence and was not trusted.
- Items 12, 18: desktop renders only, no iPhone run. Items 15: no audible check.
- Observation: in maslak_day, maslak_night, bogaz_day, bogaz_night the player car is not in the chase frame at 10 s (low camera, cars ahead); not judged as a defect.

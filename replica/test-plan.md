# Street Empire Racing 1.0 regression matrix

Run the four headless shards with isolated saves. Check high desktop and phone-size captures separately. Phone-size renders do not establish iPhone performance.

| Flow | Acceptance condition | Check |
|---|---|---|
| F01 | A cold start reaches the race and pays out once | test_flow_e2e |
| F02 | Career districts and map selection agree | test_ui_district_map, test_ui_career_districts |
| F03 | Upgrades survive a restart with correct cash | tools/restart_check.py |
| F04 | Paint and owned packs persist | test_game_state, test_iap |
| F05 | Vehicle setup survives garage changes | test_ui_garage_preview, test_persistence_restart |
| F06 | Drift exit and nitro stay controllable | test_handling_feel, test_drift_harbour_autopilot |
| F07 | Police pursuit ends at the intended gap | test_pursuit_mode |
| F08 | Buying a car changes ownership and balance | test_flow_e2e |
| F09 | Steering remains readable at full lock | test_touch_steer, test_camera_one_lens |
| F10 | Quit requires confirmation | test_pause_confirm |
| F11 | Earning both premium cars hides the offer | test_store_entry |
| F12 | Unavailable products cannot be bought | test_iap, test_store_entry |
| F13 | Compare a repeat finish against the previous race time without changing payout | test_game_state, test_ui_results_polish |
| F14 | Verify countdown animation across languages and layouts | test_ui_r12 |

On a physical iPhone check first launch, race, garage, five local prices, sandbox purchase, restore and content after relaunch. Record the flow for review.

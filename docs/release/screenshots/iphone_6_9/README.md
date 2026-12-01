# iPhone App Store screenshots (landscape, RGB PNG, no alpha)

Four sets, nine frames each, re-made 2026-12-01 (round 3: frames 01-03, 05, 06 and 08 regenerated, 04, 07 and 09 are from round 2) from the capture harness (TR and EN; dev PC, RTX 5060 Ti; not an iPhone render),
High preset, build with 30 cars and the Karakoy - Galata track:
`iphone_6_9` (Turkish, 2868x1320), `iphone_6_9_en` (English), `iphone_6_1` (Turkish, 2556x1179), `iphone_6_1_en`.
The owner approves before upload (RELEASE_CHECKLIST step 26).

| file | harness command (after `res://devtools/capture_boot.tscn --`, plus `--lang=tr` or `--lang=en`) | size |
|---|---|---|
| 01_ortakoy_sunset.png | `--capture=gameplay_reel --track=bogaz --tod=sunset --car=kestrel_vanta --skill=1.0 --notraffic --mix --phone --png --fps=30 --exact --skip=50 --seconds=0.05 --size=2868x1320 --tag=hero` (engine arg `--fixed-fps 30`, window 2868x1320): player 1st of 6 | native |
| 02_ortakoy_night.png | `--capture=gameplay_reel --track=bogaz --tod=night --car=kestrel_vanta --skill=1.0 --notraffic --mix --phone --png --fps=30 --exact --skip=50 --seconds=0.05 --size=2868x1320 --tag=hero` (engine arg `--fixed-fps 30`, window 2868x1320): player 1st of 6 | native |
| 03_maslak_night.png | `--capture=gameplay_reel --track=maslak --tod=night --car=kestrel_vanta --skill=1.0 --notraffic --mix --phone --png --fps=30 --exact --skip=50 --seconds=0.05 --size=2868x1320 --tag=hero` (engine arg `--fixed-fps 30`, window 2868x1320): player 4th of 6 | native |
| 04_arden_bay_day.png | round 2, unchanged: `--capture=tod_tracks --tracks=city --phone --size=2868x1320 --preset=high` (city_day), 10 s after GO, pack ahead; the round-3 re-take (city, 90 s, player 3rd) looked worse (grey canyon, rival hidden under the speedometer) and was not kept | native |
| 05_garage.png | `--capture=garage --lang=tr` or `en` (overview_2556x1179_<lang>): the scene is reloaded after `MSTheme.set_phone(true)`, so it is the real phone layout; scaled to 2868 wide, cropped to 1320 | scaled |
| 06_galata_sunset.png | `--capture=gameplay_reel --track=galata --tod=sunset --car=kestrel_vanta --skill=1.0 --notraffic --mix --phone --png --fps=30 --exact --skip=50 --seconds=0.05 --size=2868x1320 --tag=hero` (engine arg `--fixed-fps 30`, window 2868x1320): player 3rd of 6 | native |
| 07_career.png | `--capture=ui_event_select --lang=tr|en` (iphone_arden_2796x1290_<lang>; scaled to 2868 wide, cropped to 1320) | scaled |
| 08_city_map.png | `--capture=ui_district_map` (iphone_2796x1290_<lang>), scaled to 2868 wide, cropped to 1320 | scaled |
| 09_results.png | `--capture=evidence_career --only=results --phone --size=2868x1320 --preset=high` (results_first_win): the results screen of a real finished race, the first career race (Ortakoy night) won by the autopilot player on a new profile; rival names are the game's own | native |

The 6.1-inch sets are the same frames resized to 2556x1179.
Known:
- Race frames 01-03 and 06 are taken 50 s after GO of a real race: autopilot at skill 1.0 in the fast `kestrel_vanta`, no traffic, rivals a mix of catalogue cars. The grid slot is unchanged (the player always starts last); the places in the table are what the race gave at that moment. The HUD percent reads `% 51` in Turkish and `51%` in English.
- 09_results is from a real race (not `ui_results_mock`). It shows the goal and milestone toast of a first win, and the player name is the default driver name "Nova Rike".
- The city map frame comes from a test profile (level 4, one district owned), not from a played career.

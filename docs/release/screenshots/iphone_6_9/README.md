# iPhone App Store screenshots (landscape, RGB PNG, no alpha)

Four sets, nine frames each, re-made 2026-11-30 (UI pass S18; career and city map frames come from the 2796x1290 phone scenarios), from the capture harness on 2026-11-29 (dev PC, RTX 5060 Ti; not an iPhone render),
High preset, build with 30 cars and the Karakoy - Galata track:
`iphone_6_9` (Turkish, 2868x1320), `iphone_6_9_en` (English), `iphone_6_1` (Turkish, 2556x1179), `iphone_6_1_en`.
The owner approves before upload (RELEASE_CHECKLIST step 26).

| file | harness command (after `res://devtools/capture_boot.tscn --`, plus `--lang=tr` or `--lang=en`) | size |
|---|---|---|
| 01_ortakoy_sunset.png | `--capture=tod_tracks --tracks=bogaz,maslak,city,galata --phone --size=2868x1320 --preset=high` (bogaz_sunset) | native |
| 02_ortakoy_night.png | same run (bogaz_night) | native |
| 03_maslak_night.png | same run (maslak_night) | native |
| 04_arden_bay_day.png | same run (city_day) | native |
| 05_garage.png | `--capture=garage` (overview_2556x1179) | scaled to 2868 wide, cropped to 1320 |
| 06_galata_sunset.png | the tod_tracks run (galata_sunset) | native |
| 07_career.png | `--capture=ui_event_select` (iphone_arden_2796x1290; EN run 2026-11-30 with `--lang=en`, scaled to 2868 wide, cropped to 1320) | scaled |
| 08_city_map.png | `--capture=ui_district_map` (iphone_2532x1170) | scaled |
| 09_results.png | `--capture=evidence_career --only=results --phone --size=2868x1320 --preset=high` (results_first_win): the results screen of a real finished race, the first career race (Ortakoy night) won by the autopilot player on a new profile; rival names are the game's own | native |

The 6.1-inch sets are the same frames resized to 2556x1179.
Known:
- Race frames are taken 10 s after GO; rivals drive a mix of catalogue cars, as in the career.
- 09_results is from a real race (not `ui_results_mock`). It shows the goal and milestone toast of a first win, and the player name is the default driver name "Nova Rike".
- The city map frame comes from a test profile (level 4, one district owned), not from a played career.

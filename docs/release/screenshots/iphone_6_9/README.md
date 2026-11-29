# iPhone App Store screenshots (landscape, RGB PNG, no alpha)

Four sets, eight frames each, from the capture harness on 2026-11-29 (dev PC, RTX 5060 Ti; not an iPhone render),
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
| 07_career.png | `--capture=ui_event_select` (iphone_arden_2556x1179) | scaled |
| 08_city_map.png | `--capture=ui_district_map` (iphone_2532x1170) | scaled |

The 6.1-inch sets are the same frames resized to 2556x1179.
Known:
- Race frames are taken 10 s after GO; rivals drive a mix of catalogue cars, as in the career.
- The results screen is not in the set: the only results scenario uses mock driver names, which is not allowed for the store.
- The city map frame comes from a test profile (level 4, one district owned), not from a played career.

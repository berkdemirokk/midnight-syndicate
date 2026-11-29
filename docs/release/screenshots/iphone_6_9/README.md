# iPhone 6.9-inch App Store screenshots (landscape 2556x1179, RGB PNG, no alpha)

All frames come from the capture harness on 2026-11-29 (dev PC, RTX 5060 Ti; not an iPhone render), High preset,
`--resolution 2556x1179 --size=2556x1179`. Owner approves before upload (RELEASE_CHECKLIST step 26).

| file | harness command (after `res://devtools/capture_boot.tscn --`) |
|---|---|
| 01_ortakoy_sunset.png | `--capture=tod_tracks --tracks=bogaz,maslak,city --phone` (bogaz_sunset) |
| 02_ortakoy_night.png | same run (bogaz_night) |
| 03_maslak_night.png | same run (maslak_night) |
| 04_arden_bay_day.png | same run (city_day) |
| 05_garage.png | `--capture=garage` (overview_2556x1179) |
| 06_results.png | `--capture=ui_results_mock` (iphone_2556x1179) |

Known: the race frames are taken 10 s after GO with the player in 6th place; the main menu capture renders at
2532x1170, so it is not in this set. The city_night shot timed out in this run (harness 120 s limit).

# iPhone 6.9-inch App Store screenshots (landscape 2868x1320, RGB PNG, no alpha)

All frames come from the capture harness on 2026-11-29 on the final STREET EMPIRE build (dev PC, RTX 5060 Ti; not an
iPhone render), High preset. Owner approves before upload (RELEASE_CHECKLIST step 26).

| file | harness command (after `res://devtools/capture_boot.tscn --`) | size |
|---|---|---|
| 01_ortakoy_sunset.png | `--capture=tod_tracks --tracks=bogaz,maslak,city --phone --size=2868x1320` with `--resolution 2868x1320` (bogaz_sunset) | native |
| 02_ortakoy_night.png | same run (bogaz_night) | native |
| 03_maslak_night.png | same run (maslak_night) | native |
| 04_arden_bay_day.png | same run (city_day) | native |
| 05_garage.png | `--capture=garage` (overview_2556x1179) | scaled up 1.12x to 2868 wide, 1-2 px cropped top and bottom |
| 06_results.png | `--capture=ui_results_mock` (iphone_2556x1179) | same scaling |
| 07_career.png | `--capture=ui_event_select` (iphone_2556x1179) | same scaling |

Known:
- Race frames are taken 10 s after GO; rivals drive a mix of catalogue cars (`rival_mix`), as in the career.
- The race HUD and the garage/results screens are in Turkish; an English set is not made yet.
- The garage, results and career scenarios render at a fixed 2556x1179, so those three are scaled, not native.

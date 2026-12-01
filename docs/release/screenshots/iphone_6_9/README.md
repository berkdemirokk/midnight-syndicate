# iPhone App Store screenshots (landscape, RGB PNG, no alpha)

Four sets, nine frames each, re-made 2026-12-01 (final round 3 pass, re-captured on build head 3dfbed50: frames 01-04 and 06 regenerated; 07, 08 and 09 unchanged; 05 regenerated in round 4) from the capture harness (TR and EN; dev PC, RTX 5060 Ti; not an iPhone render),
High preset, build with 30 cars and the Karakoy - Galata track:
`iphone_6_9` (Turkish, 2868x1320), `iphone_6_9_en` (English), `iphone_6_1` (Turkish, 2556x1179), `iphone_6_1_en`.
The owner approves before upload (RELEASE_CHECKLIST step 26).

| file | harness command (after `res://devtools/capture_boot.tscn --`, plus `--lang=tr` or `--lang=en`) | size |
|---|---|---|
| 01_ortakoy_sunset.png | `--capture=gameplay_reel --track=bogaz --tod=sunset --car=kestrel_vanta --skill=1.0 --notraffic --mix --phone --png --fps=30 --exact --skip=50 --seconds=0.05 --size=2868x1320 --tag=hero` (engine arg `--fixed-fps 30`, window 2868x1320): player 1st of 6 | native |
| 02_ortakoy_night.png | `--capture=gameplay_reel --track=bogaz --tod=night --car=kestrel_vanta --skill=1.0 --notraffic --mix --phone --png --fps=30 --exact --skip=70 --seconds=0.05 --size=2868x1320 --tag=hero` (engine arg `--fixed-fps 30`, window 2868x1320): player 1st of 6, 70 s after GO so it is a different race moment from 01 | native |
| 03_maslak_night.png | `--capture=gameplay_reel --track=maslak --tod=night --car=kestrel_vanta --skill=1.0 --notraffic --mix --phone --png --fps=30 --exact --skip=50 --seconds=0.05 --size=2868x1320 --tag=hero` (engine arg `--fixed-fps 30`, window 2868x1320): player 4th of 6 | native |
| 04_arden_bay_day.png | `--capture=tod_tracks --only=city:day --phone --size=2868x1320 --preset=high` (city_day, window 2868x1320), 10 s after GO, player 6th of 6 with the pack ahead; no rival under the speedometer | native |
| 05_garage.png | `--capture=garage --lang=tr` or `en` (overview_2556x1179_<lang>): the scene is reloaded after `MSTheme.set_phone(true)`, so it is the real phone layout; regenerated 2026-12-01 (round 4) on a temporary mid-career profile (level 4, REP 600, $18 000, blue paint applied; the 6.1 files are the native 2556x1179 capture, the 6.9 files are scaled and centre-cropped); scaled to 2868 wide, cropped to 1320 | scaled |
| 06_galata_sunset.png | `--capture=gameplay_reel --track=galata --tod=sunset --car=kestrel_vanta --skill=1.0 --notraffic --mix --phone --png --fps=30 --exact --skip=50 --seconds=0.05 --size=2868x1320 --tag=hero` (engine arg `--fixed-fps 30`, window 2868x1320): player 3rd of 6 | native |
| 07_career.png | `--capture=ui_event_select --lang=tr|en` (iphone_arden_2796x1290_<lang>; scaled to 2868 wide, cropped to 1320) | scaled |
| 08_city_map.png | `--capture=ui_district_map` (iphone_2796x1290_<lang>), scaled to 2868 wide, cropped to 1320 | scaled |
| 09_results.png | `--capture=evidence_career --only=results --phone --size=2868x1320 --preset=high` (results_first_win): the results screen of a real finished race, the first career race (Ortakoy night) on a new profile, the autopilot player finished 2nd of 4 (two stars, podium goal); rival names are the game's own | native |

The 6.1-inch sets are the same frames resized to 2556x1179.
Known:
- Race frames 01, 03 and 06 are taken 50 s after GO (02 at 70 s) of a real race: autopilot at skill 1.0 in the fast `kestrel_vanta`, no traffic, rivals a mix of catalogue cars. The grid slot is unchanged (the player always starts last); the places in the table are what the race gave at that moment. The HUD percent reads `% 51` in Turkish and `51%` in English.
- 09_results is from a real race (not `ui_results_mock`). It shows 2nd place, two stars and the podium goal toast (not a win), and the player name is the default driver name "Nova Rike".
- The city map frame comes from a test profile (level 4, one district owned), not from a played career.
- 05_garage (round 4, fix stage): the sawtooth band on the sill came from the garage ReflectionProbe: toggling shadows, the planar floor mirror and the contact shadow changed nothing, probe intensity 0 removed it, and turning off the probe's box projection removed it too (box projection magnifies the car mesh's sill normals; the mesh was not touched). The probe is now plain (not box-projected) and still skips the car. Still visible: a few soft dark reflection patches on the front door, much smaller than before (the mesh normals are the likely source: lead decision, not a lighting fix). The camera tabs are on a plate with 132 px targets; the wall logo is not built on the phone layout (the HUD logo is the only one); collection cards are sized so whole cards fit; thumbnails of repainted cars are tinted to the paint (approximation of the white thumbnail, not a re-render); the Turkish rear tab reads ARKA 3/4; the profile is level 4, REP 600, $18 000 (picked for this scenario, not matched to the other frames). Before and after sill crops: evidence/r4_garage_store/sill_before_after.jpg.

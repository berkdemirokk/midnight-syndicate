# G3: Store screenshot shot list, TR + EN (run later)

Track G3 of `docs/superpowers/plans/2026-12-07-release-to-90.md`. RELEASE_CHECKLIST step 26.
Prepared 2026-12-07. **Not run.** Run only after the final build is cut (plan week 5, Jan 5-11), one capture at a
time (`C:\Users\berk\car race\.capture.lock`), never while another GPU job runs.
The current 36 files in `docs/release/screenshots/` are from heads 424442c9 / c80f4566 (2026-12-01), were captured before the rename of 2026-12-08 and show removed names (the old city name in the 04 frame, old car names); they are outdated, must not be uploaded, and are replaced once this list is shot.

## Rules

- Harness captures only (`res://devtools/capture_boot.tscn`); no mock scenes (`ui_results_mock`, `ui_hud_mock`,
  `ui_mock_*`), no edited images except scale and centre-crop.
- High preset, `--phone` layout. Each frame is looked at: no debug text, no FPS card, no test profile name, car not
  clipped, HUD in the chosen language, car names are the wave 10 names (VEHICLE_BRANDS.md).
- Quote the sidecar "render" block for each frame in the README; `"lighting_valid": false` frames are discarded.
- The owner approves every frame before upload.
- Captions on the images: none (Apple shows the screenshot; text belongs in the description).

## Sizes

| Set | Size (landscape) | Required |
|---|---|---|
| `iphone_6_9` (TR), `iphone_6_9_en` | 2868 x 1320 | Yes: Apple's largest iPhone class; App Store Connect scales it for smaller phones |
| `iphone_6_1` (TR), `iphone_6_1_en` | 2556 x 1179 | Optional (resize of the 6.9 frames) |

Check on upload day which sizes App Store Connect asks for; the 6.9 set is the one to keep if only one is needed.

## Command prefix

```
C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe --path game --audio-driver Dummy --resolution 1920x1080 --position 20000,0 res://devtools/capture_boot.tscn -- <args> --lang=tr
```
Run each shot twice: `--lang=tr` and `--lang=en`. Race shots add engine arg `--fixed-fps 30` and use a 2868x1320 window.
Arguments are the ones that produced the 2026-12-01 set (`docs/release/screenshots/iphone_6_9/README.md`).

## Shot list (order = store order; the first two sell the game)

| # | File | Args after `--` | Check |
|---|---|---|---|
| 01 | `01_bogaz_sunset.png` | `--capture=gameplay_reel --track=bogaz --tod=sunset --car=kestrel_vanta --skill=1.0 --notraffic --mix --phone --png --fps=30 --exact --skip=50 --seconds=0.05 --size=2868x1320 --tag=hero` | Coast road, sunset light, player in the pack |
| 02 | `02_bogaz_night.png` | same as 01 with `--tod=night --skip=70` | Night, wet/neon reflections, a different moment from 01 |
| 03 | `03_maslak_night.png` | `--capture=gameplay_reel --track=maslak --tod=night --car=kestrel_vanta --skill=1.0 --notraffic --mix --phone --png --fps=30 --exact --skip=50 --seconds=0.05 --size=2868x1320 --tag=hero` | Towers in frame |
| 04 | `04_pursuit.png` (new) | a pursuit event: `--capture=gameplay_reel --track=<pursuit event track> ...` with a police car in frame. If no harness scenario puts a police car on screen, skip this shot and tell the lead; do not stage it by hand | Police car visible; nothing suggests injury |
| 05 | `05_nisantasi_day.png` | `--capture=tod_tracks --only=nisantasi:day --phone --size=2868x1320 --preset=high` | Day city street, no rival under the speedometer. The old `city` circuit is not used by any release event, so it is not a store frame |
| 06 | `06_galata_sunset.png` | `--capture=gameplay_reel --track=galata --tod=sunset --car=kestrel_vanta --skill=1.0 --notraffic --mix --phone --png --fps=30 --exact --skip=50 --seconds=0.05 --size=2868x1320 --tag=hero` | Galata area readable |
| 07 | `07_garage.png` | `--capture=garage` (overview, phone layout) | Real maker/model name, price shown, no empty fields |
| 08 | `08_career.png` | `--capture=ui_event_select` | Unlocked tab selected, star display, no profile name |
| 09 | `09_city_map.png` | `--capture=ui_district_map` | Districts with real progress; the side districts appear once they are unlocked |
| 10 | `10_results.png` | `--capture=evidence_career --only=results --phone --size=2868x1320 --preset=high` | Real finished race, stars match the place |

Apple allows up to 10 per size class; this list uses 10 (9 if shot 04 is skipped).
1.0 is free with no in-app purchases (owner decision 2026-12-07): no store screen and no product review screenshot.
Check every frame for a store button; the main menu must not show one.

## After capture

1. Scale/crop UI shots to 2868x1320 the same way as the 2026-12-01 set (README "scaled" rows); race shots are native.
2. Make the 6.1 set by resizing to 2556x1179 (optional).
3. Check: RGB PNG, no alpha, exact size (harness log, or Godot `Image.load` in a headless script; no pip install).
4. Replace the files in `docs/release/screenshots/`, rewrite its README with head SHA, date and render blocks.
5. Owner approves; owner uploads in App Store Connect (TR and EN localizations).

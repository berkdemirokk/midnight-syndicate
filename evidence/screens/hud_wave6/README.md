# Wave 6 HUD pass (wave6/hud)

Real GPU captures (RTX 5060 Ti, preset High, desktop render at phone sizes, not iPhone numbers), all through `tools/ui_capture.py`.
Race: `gameplay_reel --track=bogaz --skip=7 --seconds=1 --fps=1 --notraffic [--phone --touch] --size=WxH` (real race, Ortakoy night, noctra_sable on
autopilot; `--touch` adds an unbound touch layer). Garage: new `ui_garage_w6` (Tenko R selected, Kumo D owned, Turkish).
BEFORE is `9ff24cee`, AFTER is this branch. `before/` and `after/` hold the full-size race frames, the side-by-sides are downscaled.

| Frame | Sizes |
|---|---|
| `race_hud_19x9_2556x1179.jpg`, `race_hud_16x9_1334x750.jpg`, `race_hud_4x3_2732x2048.jpg` | phone HUD + touch layer (iPhone 19.5:9, iPhone SE 16:9, iPad 4:3) |
| `race_hud_desktop_1920x1080.jpg` | desktop HUD (no touch layer) |
| `garage_19x9_2796x1290.jpg`, `garage_16x9_1334x750.jpg`, `garage_4x3_2732x2048.jpg`, `garage_desktop_1920x1080.jpg` | garage, TR |
| `garage_settings_overlay_*.jpg` | what the new gear opens (the existing settings screen, BACK returns to the garage) |

## 1. Race HUD (restrained, nothing over the car)
Defects in the BEFORE frames: the speed ring plate was 420 px wide (39 % of the screen height on a phone) with nine scale numbers, the minimap
324 px, the nitro gauge a third round meter with its own caption; NITRO and DRIFT sat on the car's rear and plate, the steer pads and the brake
under the bumper.

| Change | Where |
|---|---|
| Speed: compact ring (plate 176 vs 300 frame units), 58 px digits (was 92), gear box in the arc's gap, scale numbers 0..8 and the NITRO caption removed (the bolt says it), nitro disc 48 vs 100 | `race_hud.gd` |
| Minimap 136 vs 232 frame units; position number 58 px (shares the speed size, so no extra text batch: model draw count 13 against the budget of 16) | `race_hud.gd` |
| Phone: minimap and speed cluster stack on top of the thumb zones in the lower corners (`gauge_centres`, `TouchControls.thumb_top`), never over them | `race_hud.gd`, `touch_controls.gd` |
| Touch: steer pads side by side bottom-left; nitro (bottom corner) with drift above it, brake pedal left of them, bottom-right. All inside the free band beside the car (`car_half`: 19 % of the width or 31 % of the height, measured on the frames above). Zones are at least 44 pt (124 px), nitro/drift 14 % of the height, 24 px margin from the safe area, steer arrows drawn at twice the word size, idle pads a little more visible | `touch_controls.gd` |

`test_touch_layout` contract changed, on purpose: it encoded "steer pads start right of the minimap, brake left of the tachometer, nitro and
drift left of the pedal", which is exactly the layout that put the buttons under the car. New contract: steer pads left of the car, brake/nitro/drift
right of it, drift above nitro, brake left of the nitro stack, no overlaps, no thumb zone touches a gauge (`RaceHUD.gauge_boxes`), every phone zone
>= 44 pt and `thumb_top` matches the real zone top, tilt still draws no pads. Kept as they were: zone rects stay the hit areas (hit areas are the whole
zone, grown by half a margin), the steer zones, `test_mobile_readiness` (44 pt, safe area, multi-touch) and `test_touch_steer` untouched. `test_touch_survival`
only swapped its HUD box helper for `RaceHUD.gauge_boxes`.

## 2. Garage leftovers
| Item | Result |
|---|---|
| Wallet in lira | Turkish shows `₺500.000` (mark in `garage.money`, dot grouping in `RaceHUD.money`); English keeps `$500 000`. Display only: no price, reward or save changed. Applies to every `RaceHUD.money` user (cards, BUY button, confirm dialog, results, career, main menu). `test_ui_results_money` updated (it pinned the `$` mark in TR), plus `SATIN AL %s` now uses `money()` |
| Owned cars | Card says `Sahip` (green, tick) in TR, `Owned` in EN; the selected car says `Seçili` / `Selected` (pearl, tick) with the red frame. New keys `garage.card_owned`, `garage.card_selected` in all four languages |
| Settings icon | Gear at the end of the top bar (plate, 44 pt target on phone, after the wallet on desktop); opens `SettingsMenu` as an overlay, BACK closes it back to the garage. New `gear` kind in `ui_icon.gd` |
| Notification bell | Omitted: the game has no notification system, so a bell would be fake |

## Tests
All `ui_*`, `hud_*`, `touch_*`, `garage*`, `l10n`, `store`/`iap`, `car_shop`, `settings`, `mobile_readiness`, `driver_camera`, `onboarding`, career and district tests pass
(49 files, headless). New `test_ui_hud_w6` covers gauge size, gear box geometry, lira wallet, Sahip/Seçili, gear opens settings and no bell.

## Not done / seen
- Rival cars passing at the screen edges can still sit behind the corner gauges; they are small and semi-opaque by design.
- On a 4:3 iPad the free band beside the car is narrow (about 340 px per side), so the pads are only just over 124 px wide.
- The 19.5:9 camera frames the car about 25 % larger than 16:9 (measured), which is why the free band is computed from width and height both.


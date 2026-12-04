# Garage / menu / HUD UI pass (wave3/garage-ui)

All frames are real GPU captures (RTX 5060 Ti, preset High, `lighting_valid: true`), taken through `tools/ui_capture.py`.
Each JPG is BEFORE (left) and AFTER (right), downscaled from the capture. Not iPhone numbers: a desktop render at phone sizes.

Scenarios: `showroom_r4` (menu and garage 16:9 and 19.5:9, EN), `ui_garage_sweep` (new: garage and menu at 1334x750, 2796x1290,
2732x2048 and desktop, TR), `gameplay_reel --track=bogaz --phone --touch --png --size=2796x1290` (real race, phone HUD; `--touch`
is new and adds an unbound touch layer, because the autopilot race has none), `ui_hud_mock`, `ui_touch`, `ui_phone_sweep`.

| # | Defect found | Fix | Frame |
|---|---|---|---|
| 1 | Phone layout on a 16:9 phone (iPhone SE 1334x750): the nav column (500) and the featured card (700) are fixed canvas widths, leaving 29 % of the width. The nav column covered the car's nose and the card covered its tail. | Nav and card widths follow the canvas width (430/640 at 1920 up to 500/700 at 2340). The stage now fits the car into the span between the two columns (`ShowroomStage.fit_gap`: dolly from the span, camera shift to its centre) and the name plate follows the span centre. | `01_menu_iphone_se_1334x750_tr.jpg` |
| 2 | Same on an iPad 4:3 (2732x2048): nav column over the car's nose, car cropped. | Same fit. The car is smaller in a tall frame (the width of the span is the limit). | `02_menu_ipad_2732x2048_tr.jpg` |
| 3 | Regression guard: iPhone 19.5:9 menu. | The same fit lands on the old framing (car about 38 % of the width, centred between the columns, plate under it). | `03_menu_iphone_19x9_en.jpg` |
| 4 | Regression guard: desktop 16:9 menu. | Untouched (fit is phone only). | `04_menu_desktop_16x9_unchanged.jpg` |
| 5 | Real race, phone: the touch pads draw whole 36 %-height zones with hairline outlines over the player's car (steer, brake outlines across the rear, DRIFT and NITRO on the plate). | At rest a steer or brake zone draws a small chip on its bottom edge at 60 % alpha. Held zones still draw in full red, hit areas are unchanged (touch tests green). | `05_race_touch_pads_over_car_19x9.jpg` |
| 6 | Race HUD, phone: the nitro disc (alpha 0.74) and its STEEL caption vanish over bright signage. | Disc alpha 0.9 and TITANIUM caption. | `06_race_nitro_gauge_crop.jpg` |
| 7 | Garage 19.5:9 (reference only). Car fills 52 % of the width between the stat column and the paint panel, nothing covers it. | None: the garage already fits the car to the HUD's free rect (`garage.gd::_fit_orbit`). | `07_garage_iphone_19x9_unchanged.jpg` |

## Not fixed (seen, left)
- Race touch layer: the NITRO and DRIFT buttons still sit in the middle of the screen, over the car's rear (DRIFT over the plate). Moving them breaks the
  layout contract in `test_touch_layout` (steer pads stop before the nitro stack, buttons left of the pedal), so it needs a design decision.
- Desktop garage paint panel: about 80 px of reserved message height between BRIGHTNESS and RACE (it keeps the panel from jumping when a message shows).
- Desktop garage collection strip: the CLASSICS divider takes a full card width.
- Garage car paint: slate grey default for the Ardore Vampa reads flat next to the golden red frames; paint is the maker's colour (BrandPaint), not a UI matter.
- iPad menu: the car is small in the middle of a dark field; a 4:3 specific layout would be a new design.
- Menu main screen at 19.5:9 had no grey void in the current build (checked, dark studio with the city behind).

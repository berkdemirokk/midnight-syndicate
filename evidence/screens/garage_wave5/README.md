# Garage wave 5: concrete and glass showroom (branch wave5/garage)

Brief: docs/art/GARAGE_ART_DIRECTION_2026-12-04.md, 11_GARAGE_ART_DIRECTION.jpg. Capture: `py -3.10 tools/ui_capture.py garage_w5 --preset=high|low` (scenario game/devtools/scenarios/garage_w5.gd), Turkish UI, Vampa on the stage. Every frame: GPU, NVIDIA GeForce RTX 5060 Ti (desktop, not an iPhone), sidecar `render.lighting_valid` true. The phone and iPad frames are the phone UI layout at those resolutions on the desktop GPU (`phone_profile` false in the sidecar). The 16:9 red frame and the phone/iPad frames use red paint (set by the scenario); the first 16:9 frame is the stock paint.

## Before / after
| Frame | Before (wave 4 base a44431a7) | After |
|---|---|---|
| 16:9 High | before/garage_1920x1080_tr.png | after_high/garage_1920x1080.png, after_high/garage_red_1920x1080.png |
| 19.5:9 phone, High | before/garage_2796x1290_tr.png | after_high/garage_2796x1290.png |
| 19.5:9 phone, Low | before/premium_low/phone_overview.png (English) | after_low/garage_2796x1290.png |
| 4:3 iPad, High | before/garage_2732x2048_tr.png | after_high/garage_2732x2048.png |
| 16:9 Low | before/premium_low/desktop_overview.png | after_low/garage_1920x1080.png |
| camera presets | before/premium_high/desktop_front, _side, _rear34 | after_high/garage_front_1920x1080, garage_side_1920x1080, garage_rear34_1920x1080 |

## Measured (PerfProbe, 90 frames, default view, RTX 5060 Ti)
| preset | size | primitives | draw calls | frame ms avg | 3D scale / MSAA |
|---|---|---|---|---|---|
| High before | 1920x1080 | 145130 | 225 | 1.55 | 1.0 / 4 |
| High after | 1920x1080 | 145498 | 247 | 1.62 | 1.0 / 4 |
| High after | 2796x1290 | 144432 | 210 | 2.70 | 1.0 / 4 |
| High after | 2732x2048 | 144162 | 201 | 3.17 | 1.0 / 4 |
| Low before | 1920x1080 | 113399 | 177 | 0.71 | 0.67 / off |
| Low after | 1920x1080 | 114235 | 203 | 0.73 | 0.67 / off |
| Low after | 2796x1290 | 113171 | 167 | 1.10 | 0.67 / off |
| Low after | 2732x2048 | 112957 | 157 | 1.32 | 0.67 / off |

garage_premium budget: Low 230k / 230, High 450k / 500: inside it on every size. These are desktop GPU numbers, not iPhone numbers.

## What changed
- New room `game/ui/showroom/garage_gallery.gd` (the garage only; the main menu keeps garage_showroom.gd): board-formed concrete back wall with the brand wordmark sign and a red light column, mezzanine with glass railing, wood wall, furniture, lamps and plants on the left, a mullioned window wall on the right over one Istanbul night skyline picture (assets/world/far_photo/garage_skyline_night.jpg, each landmark once), ceiling softboxes (four CeilingPanel, strip grid), warm interior lights against a cool window spot, thin emissive red ring round a satin metallic stage, polished concrete floor with the planar mirror (Medium/High). Low: same room, the window spot and the warm interior omni are dropped.
- Camera: 46 deg lens (was 38) and a 3.5 deg overview pitch (was 8): the car is ~55 % of the frame width, the room shows above it.
- HUD: camera tabs sit on a plate at every size and right-align beside the wallet (they no longer cross the sign), collection cards 262 px so five fit at 16:9, class text ellipsis, classics divider narrower. Stats, tabs, swatches, sliders, YARIS, purchases and l10n keys are the existing ones.
- test_garage.gd: the wall now carries a WallSign (owner brief) instead of forbidding a second logo.
- No downloads: textures are the CC0 Poly Haven sets already in assets/textures/cc0 (brushed_concrete_03, concrete_tile_facade, dark_wooden_planks).

## Tests
105 tests of the garage, shop, ui, l10n, touch, store (iap), brand and main-menu files pass (`--only=` list in the commit message).
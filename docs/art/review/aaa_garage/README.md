# AAA garage evidence (aaa/garage)

Real frames from the capture harness (devtools/scenarios/garage_aaa.gd), High preset, RTX 5060 Ti desktop proxy (not an iPhone). Phone = 2796x1290 with `--phone-profile`, desktop = 1920x1080. fps is the 60-frame probe after each shot (uncapped: headroom over 60).

Sheets: `<car>_before_after.jpg` (desktop), `<car>_before_after_phone.jpg`, `<car>_phone.jpg` / `<car>_desktop.jpg` (overview, front 3/4, side, rear 3/4), `<car>_closeup.jpg`.

Framing (car screen box / HUD free rect, from `car_screen_rect`): overview fills 0.94-1.00 of the free width and 0.58-0.87 of its height on both profiles; front view 0.45-0.71 of the width (a nose is narrow); every view is inside the free rect.

Round 3: `car_change_strip.jpg` = six raw frames at 40-850 ms after the car swap (camera dolly and sweep, stand turn, scale settle, key and stage light sweep). Perf below is the round-3 set.

| car | mode | view | draw calls | primitives | fps | p99 ms |
|---|---|---|---|---|---|---|
| Aurelion | phone | overview | 245 | 164588 | 280 | 3.74 |
| Aurelion | phone | front | 219 | 137456 | 362 | 2.97 |
| Aurelion | phone | side | 200 | 135228 | 340 | 3.13 |
| Aurelion | phone | rear34 | 193 | 147652 | 299 | 3.55 |
| Aurelion | phone | closeup | 230 | 160052 | 261 | 4.11 |
| Aurelion | desktop | overview | 287 | 153102 | 418 | 2.83 |
| Aurelion | desktop | front | 254 | 138538 | 473 | 2.47 |
| Aurelion | desktop | side | 244 | 134350 | 511 | 2.13 |
| Aurelion | desktop | rear34 | 239 | 136248 | 456 | 2.39 |
| Aurelion | desktop | closeup | 268 | 158072 | 362 | 2.97 |
| Lumessa | phone | overview | 250 | 123090 | 275 | 3.84 |
| Lumessa | phone | front | 221 | 108566 | 336 | 3.18 |
| Lumessa | phone | side | 206 | 86256 | 332 | 3.20 |
| Lumessa | phone | rear34 | 198 | 105876 | 297 | 3.57 |
| Lumessa | phone | closeup | 236 | 118868 | 263 | 4.31 |
| Lumessa | desktop | overview | 298 | 111458 | 431 | 2.49 |
| Lumessa | desktop | front | 264 | 96728 | 467 | 2.31 |
| Lumessa | desktop | side | 255 | 86658 | 511 | 2.12 |
| Lumessa | desktop | rear34 | 250 | 94382 | 449 | 2.46 |
| Lumessa | desktop | closeup | 281 | 116688 | 370 | 2.89 |
| Kagero | phone | overview | 251 | 161122 | 279 | 3.78 |
| Kagero | phone | front | 231 | 140980 | 327 | 20.31 |
| Kagero | phone | side | 207 | 138316 | 338 | 3.17 |
| Kagero | phone | rear34 | 209 | 138492 | 309 | 3.40 |
| Kagero | phone | closeup | 241 | 161406 | 249 | 4.40 |
| Kagero | desktop | overview | 293 | 156148 | 431 | 2.53 |
| Kagero | desktop | front | 267 | 139314 | 486 | 5.57 |
| Kagero | desktop | side | 250 | 131048 | 505 | 2.23 |
| Kagero | desktop | rear34 | 246 | 139034 | 437 | 2.47 |
| Kagero | desktop | closeup | 278 | 158996 | 348 | 3.08 |

## Workshop space (2026-12-12, owner rejected the loft; new direction)
Space rebuilt from scratch in `game/ui/showroom/garage_workshop.gd`: an old Istanbul underground workshop (cast concrete, steel,
half-open roll-up shutter onto the night skyline, OTO SERVIS board, tool bay with pegboard/bench/sticker locker/roll cart, tea corner,
tyre rack, two-post lift with a car, steel mezzanine, closed shutters, work lamps, fluorescent tubes). Sheets: `workshop_phone_sheet.jpg`
(2796x1290, phone profile) and `workshop_desktop_sheet.jpg` (1920x1080). Capture sidecars, all 3 cars x 5 views: phone max 298 draw
calls / 181,148 primitives, min 229 fps (RTX 5060 Ti, desktop GPU, not an iPhone figure); desktop max 340 draws.

### Round 5 (red team fixes, merged build 42442bad)
Sheets `workshop_r5_phone_sheet.jpg` and `workshop_r5_desktop_sheet.jpg`. Lift car moved to a right-wall side bay in dark graphite; OTO SERVIS board
lowered over the locker, clear of the top tab row; sealed polished floor (planar mirror, roughness 0.2, smear 0.007); thin warm stage ring; warm key plus
cool rim; mid-depth props (drums, pallet, engine hoist, racks), wall lamps. Capture sidecars, 3 cars x 5 views: phone max 258 draw calls / 180,833
primitives, min 215 fps; desktop max 256 draws (RTX 5060 Ti, not an iPhone figure).

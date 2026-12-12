# AAA garage evidence (aaa/garage)

Real frames from the capture harness (devtools/scenarios/garage_aaa.gd), High preset, RTX 5060 Ti desktop proxy (not an iPhone). Phone = 2796x1290 with `--phone-profile`, desktop = 1920x1080. fps is the 60-frame probe after each shot (uncapped: headroom over 60).

Sheets: `<car>_before_after.jpg` (desktop), `<car>_before_after_phone.jpg`, `<car>_phone.jpg` / `<car>_desktop.jpg` (overview, front 3/4, side, rear 3/4), `<car>_closeup.jpg`.

Framing (car screen box / HUD free rect, from `car_screen_rect`): overview fills 0.94-1.00 of the free width and 0.58-0.87 of its height on both profiles; front view 0.45-0.71 of the width (a nose is narrow); every view is inside the free rect.

| car | mode | view | draw calls | primitives | fps | p99 ms |
|---|---|---|---|---|---|---|
| Aurelion | phone | overview | 239 | 163352 | 292 | 3.86 |
| Aurelion | phone | front | 217 | 136228 | 360 | 3.17 |
| Aurelion | phone | side | 200 | 135228 | 337 | 3.30 |
| Aurelion | phone | rear34 | 193 | 147652 | 278 | 3.93 |
| Aurelion | phone | closeup | 225 | 158818 | 259 | 4.29 |
| Aurelion | desktop | overview | 281 | 151866 | 453 | 2.55 |
| Aurelion | desktop | front | 254 | 137314 | 483 | 2.40 |
| Aurelion | desktop | side | 244 | 134350 | 512 | 2.17 |
| Aurelion | desktop | rear34 | 239 | 136248 | 451 | 2.60 |
| Aurelion | desktop | closeup | 264 | 156840 | 371 | 3.07 |
| Lumessa | phone | overview | 244 | 121854 | 290 | 3.66 |
| Lumessa | phone | front | 221 | 107342 | 308 | 3.87 |
| Lumessa | phone | side | 206 | 86256 | 305 | 4.00 |
| Lumessa | phone | rear34 | 198 | 105876 | 280 | 4.32 |
| Lumessa | phone | closeup | 232 | 117636 | 270 | 3.98 |
| Lumessa | desktop | overview | 292 | 110222 | 420 | 2.86 |
| Lumessa | desktop | front | 264 | 95504 | 468 | 2.31 |
| Lumessa | desktop | side | 255 | 86658 | 500 | 2.42 |
| Lumessa | desktop | rear34 | 250 | 94382 | 445 | 2.58 |
| Lumessa | desktop | closeup | 277 | 115456 | 359 | 3.18 |
| Kagero | phone | overview | 245 | 159886 | 287 | 3.75 |
| Kagero | phone | front | 229 | 139752 | 354 | 3.06 |
| Kagero | phone | side | 207 | 138316 | 319 | 3.58 |
| Kagero | phone | rear34 | 209 | 138492 | 316 | 3.46 |
| Kagero | phone | closeup | 237 | 160174 | 255 | 4.29 |
| Kagero | desktop | overview | 287 | 154912 | 440 | 2.36 |
| Kagero | desktop | front | 265 | 138086 | 437 | 20.14 |
| Kagero | desktop | side | 250 | 131048 | 485 | 2.31 |
| Kagero | desktop | rear34 | 246 | 139034 | 437 | 2.53 |
| Kagero | desktop | closeup | 274 | 157764 | 353 | 3.13 |

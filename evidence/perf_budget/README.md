# Launch primitive budget (car_launch, phone profile, night, 5 rivals)

Command (2 runs each, `--phone-profile` keeps the iPhone detail profile on the desktop GPU, RTX 5060 Ti):

```
py -3.10 tools/ui_capture.py car_launch --track=bogaz --preset=low --phone-profile --at=10
```
Logs: `w4_*.log` here (CAR_LAUNCH_WIN every 0.25 s, CAR_LAUNCH, CAR_LAUNCH_PEAK_CARS, CAR_ATTR). Budgets: Low 230 000 primitives / 230 draws, High 450 000 / 500.

| track, preset | 2da1e91b (director) | after the honest start only | now (honest start + mosque culling) | draws, worst 0.25 s window |
|---|---|---|---|---|
| bogaz Low | 257 062 | 243 392 / 243 429 | **229 550 / 229 550** (peak at 1.44 s) | 219 / 218 |
| bogaz High | 546 685 | 428 749 / 425 953 | **430 404 / 425 933** | 289 / 289 |
| city Low | - | 194 572 | **194 572** | 224 |
| maslak Low | - | 188 431 | **188 431** | 205 |

Final code (with the camera patch), one more run each: bogaz Low 229 560, bogaz High 428 749 (w4_final_*.log). All under budget. Bogaz Low has a thin margin: 440-450 primitives (0.2 %). The two runs are identical because the scene is deterministic from GO; another rival order or hour would move it. Bogaz Low draws peak 219 (budget 230).

## What cost what (CAR_ATTR and a per-group hide, Bogaz Low, 4.6 s after GO, 242 783 total)

| | primitives |
|---|---|
| player (LOD0, wheels 21k, trim 19k, body 14k, interior 8k) | 68 700 |
| rival A (LOD1, 9 m) / rival B (LOD1, 9 m) / rival C (LOD2, 16 m) | 22 900 / 21 900 / 6 100 |
| Landmarks mosque LOD0 (`landmark_mosque_lod02` = the 21 676-triangle hall) | 21 676 |
| far shore (16 160), road 19 291, parked cars 12 473, street fronts 15 292, props 7 008, far scenery 6 277, ... | rest |

Cause of the over-budget peak: with the pack effect two rivals sat in LOD1 (6-12 m) together with the player's LOD0 and the mosque. The honest start spreads them a little, but the car pair is still there for about 0.5 s at 4.5 s, so the saving had to come from something that is not on screen.

## The fix: the mosque hall is cut into slices and drawn only where the lens sees it

`world/landmarks/landmarks.gd`. The 21 676-triangle LOD0 hall (range 0-120 m) was one mesh. The engine culls by the world-axis box of the mesh; the Bogaz road runs diagonally to the world axes, so the box of the whole hall (and of any slice that contains the long quay-deck triangles) was 40 x 50 x 75 m and stayed "visible" while the camera was already 18-33 m past it, with every triangle behind the lens. Measured: hiding the hall at 4.6 s removed the full 21 676 although the frame shows none of it (`mosque/` pictures: before / after at 3 s are the same).

- LOD0 stone (17 432 triangles) is split along the road into six slices (triangles longer than 6 m go to one quay piece), the rest stays in one mesh: same vertices, same shader, same transform, so no pixel changes.
- `_cull_lod0` tests each piece's own oriented box against the camera frustum every frame and sets a piece outside the view to shadows-only (its sun shadow is unchanged by day; at night nothing is drawn).
- The LOD0/LOD1 switch is now one script test (distance from the camera to the centre of the LOD1 box, 120 m), the same number the engine used for LOD1, so no piece can show together with LOD1 or leave a hole.
- Cost: +7 draws while the whole mosque is in view (draws peak 212 -> 219, budget 230).
- `tests/test_landmarks.gd::test_lod0_stone_is_sliced_and_culled_by_its_own_box`: 21 676 triangles kept, 8 meshes, a camera facing the hall draws the slices, a camera beside it looking away stops them.

Windows around the old peak (CAR_LAUNCH_WIN, Low): 4.50 s 243 392 -> 227 582, 4.75 s 243 392 -> 227 547; the new worst window is 1.25-1.50 s at 229 550 (grid rivals ahead plus the mosque, which is really in view there).

## Tried and not used

- Race mesh LOD threshold 5 / 6 px on Low (4 now): 243 097 / 240 441. Not worth the quality.
- Forcing near rivals to LOD2 (wip/lod-cap): rejected by the owner (visible vehicle quality).
- Culling the rival interior: it shows through the rear glass in the chase frame.
- Finer far-shore chunks (16k, the next biggest culling gap): +10 draws, and Low draws are at 219 of 230.
- Importer mesh LODs of the mosque: `smooth_dome_mesh` drops them, but the shipped LOD edge lengths are 41 m and 61 m, so they never switch at 4 px; restoring them changes nothing (measured, reverted).
- Not touched: `arcade_car.gd`, audio, materials, `world/city_01`. Parked cars (12k, in `city_builder`) are the next saving if more margin is needed.

## Camera (task 3)

`git diff 894969b9 b0f86825 -- game/camera game/tests/test_driver_camera.gd` is only wall comfort, no acceleration / braking / nitro reaction. Taken (`git apply --3way`, clean): the chase vector is probed as a whole (diagonal obstacles that missed the three axis probes), pull-in is immediate and the spring only eases out, a real wall wins over `min_distance_m`, orbit respects a nearby wall, plus its two tests. Open-road framing is unchanged (fraction 1.0): the medium lens (42-52 deg, 4.6 m, whole car visible) is untouched. Rejected: nothing else is in that range. `test_driver_camera` 48 tests of the camera group pass.
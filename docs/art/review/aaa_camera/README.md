# Garage camera framing (aaa/camera, 2026-12-12)

Rule: the larger axis of the car's silhouette box (projected mesh points) fills 82.5 % of `GarageHud.car_rect()` minus the safe area, in every view, every class. Free orbit is held between 60 % and 98 % fill. Car-change sweep starts and ends on fitted poses.

Files: `camera_sheet.jpg` (rows: Kagero phone, Kagero desktop, Lumessa... see list; columns overview, front, side), `car_change_strip.jpg` (6 frames, phone 2796x1290, t = 40, 160, 300, 450, 620, 850 ms).
Rows top to bottom: Kagero (noctra_sable) phone 19.5:9 / desktop 16:9, Hotaru-class kestrel_vanta phone / desktop, bosfor_yildirim phone / desktop. Cars are the scenario's trio (`garage_aaa`).

Computed fill (box / free rect, from the capture log; fill = larger of w, h):

| car | view | phone w / h | desktop w / h |
|---|---|---|---|
| bosfor_yildirim | overview | 0.82 / 0.61 | 0.82 / 0.46 |
| | front | 0.56 / 0.83 | 0.71 / 0.83 |
| | side | 0.83 / 0.46 | 0.82 / 0.37 |
| kestrel_vanta | overview | 0.83 / 0.64 | 0.83 / 0.50 |
| | front | 0.66 / 0.82 | 0.82 / 0.83 |
| | side | 0.82 / 0.50 | 0.83 / 0.40 |
| noctra_sable (Kagero) | overview | 0.82 / 0.73 | 0.82 / 0.56 |
| | front | 0.55 / 0.82 | 0.70 / 0.82 |
| | side | 0.82 / 0.54 | 0.83 / 0.43 |

Regression: `game/tests/test_garage_camera_framing.gd` (30 cars x 4 screens, 4560 checks, headless ~20 s).

## After the merge with visual/aaa-overhaul (workshop room, screen split, new Aurelion)

`merged_sheet.jpg`: root screen, rows Aurelion (bosfor_yildirim) phone 19.5:9 / desktop 16:9, Kagero phone / desktop, Lumessa-class kestrel_vanta phone / desktop; columns overview, front, side. `merged_car_change_strip.jpg`: Kagero to Aurelion, phone, t = 40..850 ms, in the workshop.

Fill (w / h of the free rect, larger axis = fill; capture log): Aurelion phone overview 0.77 / 0.82, front 0.41 / 0.82, side 0.83 / 0.66; Aurelion desktop overview 0.82 / 0.57, front 0.60 / 0.82, side 0.83 / 0.45. The other cars land the same way (0.82-0.83 on the larger axis).

Root cause of `test_garage_fit` front 0.797: the distance step `d *= fill / target` rings in the front view (lens 4.7 m from a 4.5 m car), 14 steps ended mid-swing. The solver now follows the secant of 1/fill (near-linear in d). The hull stand-in was also tightened (512 support directions, within 1 % of the full mesh) so the 98 % near limit stays under 100 % on the full mesh.

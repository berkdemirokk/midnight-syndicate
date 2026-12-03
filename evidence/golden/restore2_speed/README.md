# fx/restore2-speed: sense of speed and car presence against 5beffe7b

Machine: Windows 11, RTX 5060 Ti 8 GB, Vulkan, Godot 4.7.2, Mobile renderer. Desktop frames, not iPhone evidence.
Captured 2026-12-03/04 under the shared GPU lock with a private APPDATA, golden README commands (`--preset=high|low`).

Triptychs: LEFT 5beffe7b (evidence/golden/2026-11-29_5beffe7b, High only for the reel), MIDDLE base 014cc1f3
(origin/fx/pr14-gpu), RIGHT this branch.

* `speed_<kmh>_<preset>.jpg` - gameplay_reel --track=bogaz --tod=night --fps=10 --seconds=25, frames at the nearest
  speed. The 5beffe7b column is its High reel on both strips (5beffe7b has no Low reel in the golden set).
* `tod_<track>_night_<preset>.jpg` - tod_tracks --tracks=bogaz,maslak --tods=night, 10 s after GO.
* `rival_nitro_<preset>.jpg` (+ `_zoom`) - new devtools scenario `rival_nitro`: real race, every rival's nitro switched on
  6 s after GO. LEFT the old rival OmniLight (`--rivallight`, the 5beffe7b rig), MIDDLE no light and no pool (014cc1f3),
  RIGHT the new NitroPool road glow. The middle shot is taken 1 s after the right one (the perf probe of the first shot).

## What was measured, what changed

* Chase camera: game/camera/chase_camera.gd is byte-identical to 5beffe7b (preset B, rest 4.0 m / top 4.5 m, FOV 62-68,
  nitro +5.5 deg kick, 0.85 m push-back, 3 deg punch, speed shake from 150 km/h). At equal speed without nitro the car
  is the same size on screen in both builds (speed_178). The smaller car in the golden pair at 187-211 km/h is the nitro
  kick and push-back: the 5beffe7b autopilot fired nitro in that window, the current one did not (AI nitro gate).
* Rival nitro: rivals lost their nitro OmniLight on 2026-11-30 (pipeline hitches, 2b63abfa). They now get an additive
  glow_pool quad on the road behind the pipes while the nitro burns (same shader and mesh type as the underglow and the
  lane lamps, so no new pipeline class). See rival_nitro_*_zoom.jpg.
* Not restored, owner decisions: the radial speed blur (BLUR_TAPS 5 -> 0) and the always-on speed lines (0.75 -> 0) were
  removed on 2026-11-30 after the owner's report of smeared screen edges ("yanlarda hep bir bulaniklik") and the ship
  directive against artificial motion blur (b473bc87). Speed lines still show while nitro burns (rect visible when the
  intensity is above 0). RainOnLens was removed from races on 2026-12-01 by the same kind of owner report.

## Budgets (tod_tracks --phone-profile, 10 s after GO, desktop GPU)

| | base 014cc1f3 | this branch | budget |
|---|---|---|---|
| Bogaz night High | 345 474 prims / 255 draws | 345 011 / 254 | 450k / 500 |
| Maslak night High | 182 925 / 176 | 182 925 / 176 | 450k / 500 |
| Bogaz night Low | 200 244 / 195 | 200 244 / 195 | 230k / 230 |
| Maslak night Low | 124 724 / 143 | 124 692 / 143 | 230k / 230 |

A rival pool adds one 2-triangle draw per rival only while its nitro burns.

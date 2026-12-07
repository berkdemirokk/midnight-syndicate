# Day race start: the default first race (Bogaz, night, 5 rivals, 0.97 autopilot, mid-grid)

Measured headless, deterministic (same numbers in fresh processes). No GPU, no captures.
Setup: `tests/test_day_race_start.gd`, autopilot player noctra_sable at skill 0.97, 5 mixed rivals, player 4th of 6 on the grid (`player_grid_slot` -2), 20 s after GO.
Timeline with every car at 0.1 s: `evidence/day/race_start_timeline.json` (written by the test).

## Before / after

| | before (base 08bc2379, unchanged code) | after |
|---|---|---|
| player place at 5 / 10 / 15 s | 4 / 5 / 4 (`race_start_before.json`, probe) | 4 / 3 / 3 |
| player speed at 10 s, drive gear | 190.3 km/h, gear 4 | 204.0 km/h, gear 5 |
| first gear 2 (readout) | 92.8 km/h | 68.8 km/h |
| gear 1 real top (redline) / upshift point | 93.7 / 90.9 km/h | 70.1 / 68.0 km/h |
| player hits in 20 s | Aras at 2.8 s, 7056 impulse | Aras at 2.8 s, 3455 impulse |
| best place in 20 s | 4 (first 15 s), worst 5 | 3 |

Gear readout check (`RaceHUD.shown_gear` on every 0.1 s row): gear 1 is shown only up to 70.1 km/h, max overshoot 0.0 km/h.

## What the cause was

The physics report pointed at the grid. The grid is by design (4th of 6), so it was not the fault. The timeline shows the real loss:

1. Up to 2.6 s the player launches as well as the rivals: 74 km/h at 2.5 s, level with the front cars.
2. Gear 1 is capped by `drive_force_limit_n` (10200 N), not by torque. So the gear ratios do not change the launch. The gear 1 ratio only sets where the shift comes, and the first shift came at 91 km/h. That is why the test failed the "gear 2 before 70 km/h" target.
3. At 2.8 s the autopilot rear-ended Aras (it had lifted to 30-48 km/h) at 85 km/h: 7056 impulse, the player drops to 63 km/h. The autopilot passes held cars (`pass_held`), and the side clearance failed. This contact cost the player 3 places.

## Changes

- `vehicles/specs/noctra_sable.tres`: `gear_ratios` 3.3, 2.3 (...) -> **4.41, 2.6** (gears 3-6 unchanged, 6th gear top unchanged). Gear 1 upshifts at 68 km/h, gear 2 is re-spaced so the drive cap still holds at the shift. Launch force is unchanged (cap-limited).
- `ui/hud/race_hud.gd`: the gear readout is `shown_gear(drive_gear, speed_kmh, spec)`: it rises while the displayed speed is above that gear's upshift speed. Physics is not touched. A slide (speed = full velocity, the gearbox counts forward speed) could read gear 1 above its top before this.
- `tests/test_day_race_start.gd` (new): the 20 s timeline and the targets (top 3 at 10 s, gear 2 below 70 km/h, readout never gear 1 above its top) plus unit checks of `shown_gear`.

## Measured and not used

Single seed, same settings. The grid was not changed.

| variant | place at 10 s | note |
|---|---|---|
| player on pole (`player_grid_slot` 0) | 1st, 174.6 km/h (original gears), 178.8 (final gears), 0 hits | would change every career race |
| player 2nd on grid (slot 1) | 1st, 188.5 km/h (original gears), 192.8 (final gears), 0 hits | same |
| gears 4.29 / 2.56 | 3rd | first gear 2 at 70.9 km/h, misses the 70 km/h target |

## Not done

- **Speed blur (C): not implemented.** The owner removed the speed blur on 2026-11-30 (`fx/post_fx.gd` BLUR_TAPS all 0; `tests/test_post_fx.gd`, `tests/test_reduced_motion.gd`, `tests/test_driver_camera.gd` assert it stays off on High; `docs/` and agent notes say "no heavy motion blur"). The brief said there was no blur at all, which is not the case. Re-enabling it on High reverses that recorded decision, so it needs the owner's decision first.
- The contact (2.8 s) is still there (3455 impulse). The root is the autopilot's pass into a lifted car, in `ai/ai_driver.gd`, which is not in this change's scope.
- `noctra_sable` is also a rival model in `vehicles/car_catalog.gd` (`rival: true`), so rivals of that model get the new gearing too. Their skill values are unchanged.
- Single seed and skill. Not measured: other skills, other tracks, a human driver.

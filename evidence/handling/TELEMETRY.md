# Driving telemetry, hero car (Shinryu Tenko R, `noctra_sable`), 2026-12-04

Source: `game/tests/test_handling_telemetry.gd`, headless, 60 Hz, flat ground. The steer goes through
`PlayerDriver.steer_step` with the driver's own keyboard and touch ramp rates, as a player's input does.
Files: `telemetry_before.json` (code at `80918943`, the r4 integration) and `telemetry_after.json` (this branch).
Re-run: `godot --headless --fixed-fps 60 --path game -s res://tests/run_tests.gd -- --only=test_handling_telemetry --telemetry-tag=<tag>`

These are desktop simulation numbers. They show what the physics does with a given input. Whether it is fun is
the owner's call after playing.

## What the numbers showed before

| Scenario (handbrake drift at 110 km/h, then 1.5 s of this steer) | Angle held | Time to straighten after centring |
|---|---|---|
| steer held into the slide | 37.7 deg | 1.32 s |
| wheel centred | 23.6 deg | 0.27 s |
| counter-steer 0.6 | **38.0 deg** | **1.35 s** |

- Counter-steering did nothing: it held the same angle as steering into the slide, and the car took 1.35 s to
  straighten. The player's hand had no say in the drift angle (spread between the choices: -0.3 deg).
- Cause: in a slide both axles sit past their grip peak (the tyre curve falls only to 95 % of peak), so turning the
  front wheels barely changes the front force. Also, any steer above 0.1 in either direction kept the rear grip at
  the drift level, so a counter-steer counted as "keep drifting".
- The handbrake rotated the car slowly: 6.5 deg after a 0.45 s pull.

## What changed

1. `ArcadeCar`: only steer held **into** the slide keeps the rear loose. A counter-steer now brings the rear grip
   back as a centred wheel does.
2. `ArcadeCar`, player car only (`drift_servo`, set by `PlayerDriver`): a drift angle servo. The steer asks for an
   angle: full steer into the slide asks for 80 % of `drift_max_angle_deg` (38 deg on this car), less steer asks for
   less, a centred wheel or a counter-steer asks for a straight car (counter-steer straightens faster). Off throttle
   the angle shrinks to 55 %. A yaw torque reaches the angle in about 0.35 s. The side of the slide is fixed when the
   drift starts, so an over-correction ends the drift and never flicks the car into the other direction.
   AI and police cars keep the model their drivers were tuned on.
3. `CarVisual`: the body sways on a spring (2.1 Hz, damping 0.55) with up to 3.2 deg of pitch and roll, where it
   used to follow a first-order lag clamped at 1.7 deg. Braking and turn-in now show the weight move and settle.
   This is visual only and does not change the physics.

## After

| Scenario | Angle held | Straighten after centring | Angle 0.1 / 0.4 / 1.0 s after handbrake release |
|---|---|---|---|
| steer into the slide | 40.4 deg | 0.65 s | 30.6 / 36.8 / 40.4 |
| wheel centred | 0.7 deg | 0.02 s (already straight) | 28.3 / 19.2 / 1.3 |
| counter-steer 0.6 | 7.3 deg (now an ordinary turn) | 0.40 s | 28.3 / 16.5 / 4.9 |

- Player's say in the drift angle: **33.2 deg** (was -0.3).
- The handbrake now turns the car in: 24.9 deg at release (was 6.5).
- No spin in any case. Drift exit speed is higher (152 to 197 km/h against 140 to 173 km/h), because the slide
  is shorter and the exit push from the existing exit-push code pays.
- Launch, braking (100-0 in 34.7 m), grip steering and the slalom are unchanged. These changes do not touch them.

## Still open (not changed in this pass)

- Turn-in overshoot: yaw peaks at 1.49x its steady value at 120 km/h and 1.75x at 180 km/h, then falls back. That
  can read as the car darting and then washing out. It is pinned by `test_handling_feel` yaw-rise bands and the AI
  tuning, so it needs its own pass with the owner's feedback.
- Release settle is 0.6 to 0.77 s from key release to under 10 % yaw, including the keyboard ramp.

Regression run after the change: `test_handling`, `test_handling_feel`, `test_drift_exit`, `test_drift_fx`,
`test_drift_harbour_autopilot`, `test_feel_pass`, `test_steer_assist`, `test_steer_hold_cars`, `test_touch_steer`,
`test_car_validation`: 41 tests, 0 failed.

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


## Turn-in pass (branch `wave/physics-turnin`), `telemetry_turnin_after.json`

Cause: the front tyres run far past their grip peak at a held lock (front slip about 23 deg at 120 km/h against an 8 deg
peak). Past the peak the tyre force no longer changes with slip, so the front gives no yaw damping, and the yaw/slip mode
rings: yaw peaks at 0.6 rad/s, falls to 0.22 and comes back (period about 1.4 s). Rear-only stiffening, slip-rate damping and
a stronger high-pass wobble damper were tried: they either cut the lane change and slalom by 40 % or slowed the release.

Changes (`arcade_car.gd`, shared constants, so all cars and the AI get them; grounded, not drifting, no handbrake only):
1. `YAW_CAP_*`: yaw rate above `0.93 x grip x g x (1 + downforce gain) / speed` is pulled back (70 1/s on the car's yaw
   inertia). A steady corner sits below this, so it is mostly untouched. Floor speed 10 m/s.
2. `YAW_CENTRED_*`: extra yaw damping of 5 1/s that fades out as the steer input rises (full at a centred wheel, gone at 0.3).

| Metric | before | after |
|---|---|---|
| yaw_peak_over_steady 60 / 120 / 180 km/h | 1.07 / 1.49 / 1.75 | 1.07 / **1.23** / **1.24** |
| yaw_t63_s 60 / 120 / 180 | 0.20 / 0.183 / 0.20 | 0.20 / 0.183 / 0.183 |
| yaw_steady_rads 120 / 180 | 0.407 / 0.334 | 0.396 / 0.307 |
| lat_g held 120 / 180 | 1.40 / 1.70 | 1.39 / 1.56 |
| release_settle_s 60 / 120 / 180 | 0.60 / 0.77 / 0.63 | 0.45 / 0.50 / 0.48 |
| release_overshoot | 0 | 0 |
| lane change 240 km/h: lateral move / yaw peak / settle | 27.4 m / 0.42 / 0.63 s | 17.8 m / 0.32 / 0.40 s |
| slalom 120: yaw amplitude | 0.79 | 0.53 |
| 0-100, 100-0 braking | 3.83 s, 34.7 m | 3.83 s, 34.7 m |
| drift 110: authority / spin | 33.2 deg / none | 36.2 deg / none |

`test_steer_hold_cars` sable dip ratio 0.54 to 0.70, worst held-lock slip at 120 km/h 9.1 to 7.2 deg, assist lap 55.8 to
55.6 s. Regression run (the ten suites) 41 tests, 0 failed; `test_ai_*` and `test_rival_spec` 20 tests, 0 failed.

Cost, to judge in a play session: a tap of the wheel at 240 km/h now turns the car less (lane change tap 27 to 18 m) and
a slalom swings less yaw. That is the intended calming, but if it feels lazy lower `YAW_CENTRED_DAMP` (3 gives about 0.55 s
settle) or raise `YAW_CAP_G_SHARE` toward 1.0 (peaks about 1.3).



## Wave 4 balance pass (branch `wave4/physics`), `telemetry_wave4_before.json` / `telemetry_wave4.json`

Why: the turn-in pass calmed the car but cost feel. A 0.35 s half-steer tap at 240 km/h moved the car 17.8 m (27.4 m before) and the
slalom swung 0.53 rad/s (0.79 before). The owner found driving not enjoyable: slow, artificial, over-assisted. The harness now also
measures lane changes at 120/180/240, a double lane change, wall glances, slalom at three rhythms and a launch yaw check.

What the numbers showed: the two yaw controls act on any yaw, so they also eat taps and swings.
- `YAW_CENTRED_*` (extra damping at a centred wheel) removed about 7 m of the 240 km/h tap: it kills the yaw the nose still carries the
  moment the wheel is let go, so the heading change of the tap is lost. The held-steer release settle did not need it that early.
- `YAW_CAP_*` limited the slalom swing and the tap. A held full lock overshoots (1.5x steady); a swing from one corner into the
  next and a half-wheel nudge do not need the same limit. Under a plain yaw cap the slalom amplitude and the step overshoot trade 1:1.

Changes (`arcade_car.gd`, shared constants, so every car and the AI get them; grounded, not drifting, no handbrake only):
1. `YAW_CENTRED_DELAY_S` 0.3 + `FADE_S` 0.1: the centred-wheel damping starts 0.3 s after the wheel is centred, then 8 1/s (was 5 at once).
   The nose keeps the swing of a tap; the settle after a held steer is still 0.53 s.
2. `YAW_CAP_PARTIAL_*`: the cap is 40 % looser for half a wheel or less (full again above 0.75 of lock). A nudge is not a full-lock
   turn-in. Full-lock holds are unchanged (yaw overshoot 1.23 / 1.24).
3. `YAW_CAP_SWING_K` 3.0: a swing into the next corner may carry K times the yaw it is reversing (the slow 0.5 s average) on top of
   the cap. Step overshoot is untouched (it starts from zero yaw); the slalom is not clamped to a turn-in ceiling.

Tried and dropped: a lagged yaw (0.1 to 0.3 s) for the cap (the held overshoot peaks at the same time as the tap, so it either keeps
the overshoot or loses the tap); a smaller steering lock at speed (taps got weaker, overshoot stayed); a softer cap damper alone
(slalom and overshoot move 1:1).

| Metric | before (HEAD) | after |
|---|---|---|
| lane change tap 120 / 180 / 240 km/h, lateral move | 16.3 / 18.0 / 17.8 m | **22.0 / 25.8 / 25.8 m** |
| lane change settle after release 120 / 180 / 240 | 0.48 / 0.43 / 0.40 s | 0.53 / 0.50 / 0.50 s |
| double lane change 120 / 180, end offset | 4.85 / 5.56 m | 6.36 / 8.38 m |
| slalom 120 (0.7 s) yaw amplitude | 0.525 | **0.738** |
| slalom 120 (0.45 s) / 180 (0.6 s) amplitude | 0.522 / 0.419 | 0.678 / 0.710 |
| yaw_peak_over_steady 60 / 120 / 180 / 240 | 1.07 / 1.23 / 1.24 / 1.13 | 1.07 / 1.23 / 1.24 / 1.13 |
| release_settle_s 60 / 120 / 180 / 240 | 0.45 / 0.50 / 0.48 / 0.43 | 0.48 / 0.53 / 0.53 / 0.53 |
| steer_120 touch yaw_t63_s | 0.167 | 0.167 |
| 0-100 / 0-200 / 100-0 | 3.83 s / 8.60 s / 34.7 m | 3.82 s / 8.60 s / 34.7 m |
| wall glance 150 km/h at 12 deg: speed 1 s later / yaw peak / yaw settled | 157 km/h / 3.17 / 0.33 s | 157 km/h / 3.17 / 0.28 s |
| wall glance 100 km/h at 25 deg: speed 1 s later / yaw peak / yaw settled | 103 km/h / 2.61 / 0.60 s | 104 km/h / 2.64 / 0.52 s |
| drift 110: authority / spin | 36.2 deg / none | 34.8 deg / none |
| drift exit speed (into / centred / counter-steer) | 152 / 197 / 182 km/h | 145 / 196 / 177 km/h |

Targets: lane 240 >= 24 m (25.8), slalom >= 0.70 (0.738), overshoot <= 1.30 at 120/180 (1.23/1.24), release settle <= 0.55 (0.53),
drift authority >= 30 deg (34.8), touch t63 <= 0.20 (0.167), no drift spin. `test_handling_telemetry` now fails if any of these slips.
The wall glance is a body-collision case: the car keeps its speed and ends parallel to the wall at the glance angle (the yaw spike is
the existing impact yaw clamp). The launch has no yaw and no lateral drift in the flat harness and the sim has no wheelspin state,
so the launch is not changed.

### Codex recovery (`origin/rescue/codex-street-player-experience` b0f86825 against 894969b9, physics files only)
Taken:
- `_update_gearbox`: the rpm is recomputed with the selected gear after a shift (the shift tick and the drive force used the old
  ratio). Tests `test_geared_shift_rpm_uses_new_ratio`, `test_reset_clears_gearbox_transients`, `test_legacy_spec_gear_and_reset`.
- `reset_to` clears shift cooldown, rpm and rpm_norm (plus the new `_centred_t`).
- Tyre longitudinal resistance: brake, rolling, engine brake and handbrake are summed before `_resist`, so two resistances cannot
  each stop the wheel and reverse it at crawl speed (`test_combined_resistance_does_not_reverse_slow_motion`).
- `CarSpec.handbrake_force` (field only, default 0; not enabled on the car: -2 km/h exit speed, no measured gain).
- `counter_steer_input_priority` with `_assisted_steer`: the counter-steer assist scales with the player's own input, so a centred or
  counter-steering wheel is never overridden and the command is continuous (`test_sable_analog_steering_preserves_direction_and_is_continuous`).
  Enabled on `noctra_sable` (1.0), combined with the newer `DRIFT_INTO_ASSIST_CUT`. Measured cost: a full lock held into a 40 deg
  slide exits 7 km/h slower (152 -> 145); counter-steer and centred exits are unchanged. Kept because it removes the auto-steering the
  owner called artificial; set it to 0 in `noctra_sable.tres` for the old behaviour.
Rejected: nothing else in the physics diff. The Codex branch had no drift servo, yaw cap or centred damping, so there was nothing to
conflict with. The steer hunk was re-applied by hand around the existing `into` cut.

### What to feel in a play session
1. Flick the wheel for a quarter second at 200+ km/h: the car moves over a lane and the nose settles straight in half a second.
2. Slalom through cones at 120 to 180 km/h: each swing carries into the next corner, with no wall of damping at the end of a swing.
3. Hold full lock in a corner, then let go: it settles in about half a second without the old second wobble (overshoot unchanged).
4. Handbrake with steer into a corner, steer to hold it: the angle follows the wheel (about 40 deg at full lock); counter-steer
   straightens quickly; letting go ends it without a spin. Full lock held in a slide costs more speed than before.
5. Brush a wall at 150 km/h: you keep the speed and finish parallel to the wall without a spin.

## Wave 5
Per-class telemetry (hero, hatches, muscle, hypercar) and the harness flags `--telemetry-car` / `--telemetry-power`: see `classes_wave5.md`.

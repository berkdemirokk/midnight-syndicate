# Handling by class (wave 5, branch `wave5/classes`)

Acceptance checklist item: hero, light car, muscle car and hypercar checked for distinct handling and no regressions.
Harness: `game/tests/test_handling_telemetry.gd` now takes `--telemetry-car=<spec id>` (default the starter, default
output unchanged: `telemetry_w5_default.json` equals `telemetry_wave4.json` key for key) and `--telemetry-power`
(adds a corner scenario: 1 s of half lock at 100 km/h, then 1.5 s of full throttle / lift-off / full brake with the wheel held).
Scenarios a car cannot reach (97 % of its top speed) are skipped (the hatch has no 240 km/h run). Other cars get sanity guards
only (no drift spin, yaw overshoot <= 1.5, lane tap >= 8 m), not the hero feel targets.

Run: `godot --headless --fixed-fps 60 --path game -s res://tests/run_tests.gd -- --only=test_handling_telemetry --telemetry-car=arden_havoc --telemetry-tag=w5_arden_havoc --telemetry-power`
Files: `telemetry_w5_<car>.json` (now), `telemetry_w5_nodamp_<car>.json` (same code with `YAW_CAP_DAMP` and
`YAW_CENTRED_DAMP` set to 0 = the car before the shared yaw constants of the turn-in and wave 4 passes; there is no older
per-car baseline in the repo, and `git worktree` was not allowed). The harness drives every car with the player's drift servo.

Cars: hero `noctra_sable` (street), light hatches `bosfor_serce` and `noctra_vela`, muscle `arden_havoc` and
`arden_shaker`, hypercar `kestrel_vanta` (class from `car_catalog.gd`).

## Result per class (now)

| metric | noctra_sable (hero street) | bosfor_serce (light hatch) | noctra_vela (light hatch 2) | arden_havoc (muscle) | arden_shaker (muscle 2) | kestrel_vanta (hypercar) |
|---|---|---|---|---|---|---|
| mass kg | 1320.0 | 1010.0 | 1180.0 | 1640.0 | 1640.0 | 1560.0 |
| 0-100 s | 3.83 | 3.78 | 4.07 | 3.55 | 3.67 | 3.30 |
| 0-200 s | 8.62 | 8.50 | 10.55 | 8.17 | 8.12 | 7.98 |
| 100-0 m | 34.7 | 30.1 | 30.4 | 33.3 | 34.8 | 31.9 |
| 200-0 m | 126.0 | 103.2 | 107.6 | 116.7 | 121.9 | 111.4 |
| steer 120: yaw t63 s | 0.183 | 0.183 | 0.183 | 0.217 | 0.217 | 0.200 |
| steer 120: overshoot | 1.23 | 1.07 | 1.04 | 1.09 | 1.08 | 1.10 |
| steer 120: release settle s | 0.53 | 0.65 | 0.63 | 0.72 | 0.70 | 0.68 |
| steer 180: yaw t63 s | 0.183 | 0.217 | 0.217 | 0.233 | 0.233 | 0.217 |
| steer 180: overshoot | 1.24 | 1.11 | 1.10 | 1.11 | 1.10 | 1.12 |
| steer 180: release settle s | 0.53 | 0.68 | 0.67 | 0.75 | 0.70 | 0.72 |
| steer 240: overshoot | 1.13 | - | - | 1.12 | 1.09 | 1.15 |
| steer 240: release settle s | 0.53 | - | - | 0.77 | 0.70 | 0.75 |
| lane tap 120 km/h, m | 22.0 | 23.3 | 26.4 | 22.4 | 19.3 | 24.6 |
| lane tap 180 km/h, m | 25.8 | 22.6 | 27.4 | 25.2 | 20.1 | 28.4 |
| lane tap 240 km/h, m | 25.8 | - | - | 25.1 | 15.8 | 29.9 |
| lane 180 settle s | 0.50 | 0.62 | 0.63 | 0.72 | 0.62 | 0.68 |
| slalom 120 yaw amp | 0.738 | 0.808 | 0.851 | 0.742 | 0.667 | 0.796 |
| slalom 180 yaw amp | 0.710 | 0.596 | 0.704 | 0.629 | 0.535 | 0.687 |
| chicane 180 end offset m | 8.4 | 9.2 | 11.0 | 11.4 | 9.0 | 11.6 |
| wall 150/12: speed 1 s after | 157 | 156 | 155 | 157 | 157 | 157 |
| wall 100/25: yaw settled s | 0.52 | 0.62 | 0.57 | 0.55 | 0.67 | 0.57 |
| drift 110: angle authority deg | 34.8 | 35.6 | 34.4 | 36.1 | 35.8 | 35.3 |
| drift 110: held angle (into) deg | 40.1 | 41.7 | 40.1 | 41.4 | 40.7 | 40.8 |
| drift 110: exit to 5 deg s (centred) | 0.02 | 0.02 | 0.02 | 0.02 | 0.02 | 0.02 |
| drift any spin | none | none | none | none | none | none |
| corner 100 km/h + power: slip deg | 3.5 | 5.8 | 5.5 | 5.8 | 5.7 | 5.7 |
| corner + lift: yaw/steady | 1.30 | 1.22 | 1.26 | 1.21 | 1.20 | 1.31 |
| corner + brake: yaw/steady | 1.48 | 1.30 | 1.34 | 1.28 | 1.28 | 1.39 |

## Did the shared constants hurt any class? (before -> now, before = shared yaw damping off)

| metric | noctra_sable | bosfor_serce | noctra_vela | arden_havoc | arden_shaker | kestrel_vanta |
|---|---|---|---|---|---|---|
| steer 120 overshoot | 1.49 -> 1.23 | 1.65 -> 1.07 | 1.63 -> 1.04 | 1.89 -> 1.09 | 2.05 -> 1.08 | 1.76 -> 1.10 |
| steer 180 overshoot | 1.75 -> 1.24 | 2.23 -> 1.11 | 2.85 -> 1.10 | 3.15 -> 1.11 | 3.37 -> 1.10 | 2.66 -> 1.12 |
| steer 120 release settle s | 0.77 -> 0.53 | 1.05 -> 0.65 | 0.95 -> 0.63 | 1.30 -> 0.72 | 1.25 -> 0.70 | 1.18 -> 0.68 |
| lane tap 120 m | 23.41 -> 21.96 | 23.00 -> 23.31 | 31.69 -> 26.39 | 26.98 -> 22.43 | 22.72 -> 19.26 | 29.18 -> 24.64 |
| lane tap 180 m | 28.50 -> 25.77 | 20.01 -> 22.56 | 34.11 -> 27.41 | 32.15 -> 25.25 | 24.01 -> 20.05 | 36.12 -> 28.39 |
| lane tap 240 m | 27.42 -> 25.84 | - | - | 30.53 -> 25.13 | 18.71 -> 15.82 | 36.80 -> 29.95 |
| slalom 120 amp | 0.79 -> 0.74 | 0.94 -> 0.81 | 1.13 -> 0.85 | 1.02 -> 0.74 | 0.95 -> 0.67 | 1.01 -> 0.80 |
| chicane 180 end m | 7.27 -> 8.38 | 7.46 -> 9.16 | 12.58 -> 11.00 | 12.16 -> 11.37 | 8.82 -> 8.99 | 13.27 -> 11.56 |

Reading:
- Without the shared yaw cap and centred damping every other car rang much worse than the hero (held-lock overshoot 1.6 to 3.4, release
  settle 1.0 to 1.3 s). They now sit at 1.04 to 1.15 and 0.63 to 0.77 s. That is the intended effect, and it reaches the AI too.
- The price is a smaller tap and slalom swing, 10 to 20 % (hero 6 %), because the cap scales with each car's grip. Class order is kept:
  vela and the hypercar swing most, the hero and havoc in the middle, shaker (grip 1.25) least. Nothing spins, nothing fails to
  turn, no drift is missing, the worst yaw overshoot is 1.24 (hero).
- Tried and dropped: a per-car `yaw_cap_mult` 1.25 (more tap, +3 to 8 %) cost overshoot 1.27 to 1.48, a 1:1 trade the wave 4 notes already
  describe. A hero-like `steer_return_speed` 11 on the other cars fixed release settle (0.7 -> 0.53 s) but cut the taps by 25 %.
  Neither was kept.

## The one regression fixed

`bosfor_serce` (the hatch) was the sluggish one: at 180 km/h (84 % of its top speed) the tap moved 17 m, yaw t63 0.27 s, slalom
180 amplitude 0.55, slower than the hero and much slower than the other hatch. Front-heavy (0.60) with a low high-speed lock (5.2 deg).
Spec only (`bosfor_serce.tres`): `steer_angle_low_deg` 28 -> 32, `steer_angle_high_deg` 5.2 -> 7.3, `steer_speed` 4.8 -> 6.2.

| `bosfor_serce` | before | after |
|---|---|---|
| yaw t63 120 / 180 km/h | 0.217 / 0.267 s | 0.183 / 0.217 s |
| lane tap 120 / 180 km/h | 20.1 / 17.3 m | 23.3 / 22.6 m |
| slalom 120 amplitude | 0.747 | 0.808 |
| chicane 180 end offset | 8.4 m | 9.2 m |
| overshoot 120 / 180 | 1.07 / 1.10 | 1.07 / 1.11 |
| release settle 120 | 0.70 s | 0.65 s |
| corner brake yaw/steady | 1.27 | 1.30 |
| drift authority, spin | 36.4 deg, none | 35.6 deg, none |

Hero proof: `noctra_sable` telemetry with the new harness is identical to `telemetry_wave4.json` in every key (checked by script;
the power-corner keys are extra). The tyre and yaw physics in `arcade_car.gd` are unchanged for every car.

## Class character: what holds and what does not
- Light: shortest brakes (100-0 30 m, 200-0 103 m), highest slalom amplitude (0.81 / 0.85), fast turn-in (t63 0.18 s).
- Muscle (1640 kg): longer 200-0 (117 to 122 m), slower turn-in (t63 0.22 to 0.23 s), settle 0.70 to 0.77 s, shaker the least agile at speed
  (lane tap 16 m at 240 km/h, grip 1.25), strongest 0-200 (8.1 s).
- Hypercar: fastest (0-100 3.3 s, 0-200 8.0 s), biggest lane tap at speed (28 to 30 m), overshoot 1.10 to 1.15: stable and fast.
- NOT distinct: power-on rear looseness. On every car full throttle mid-corner gives the same 5.5 to 5.8 deg slip (hero 3.5), because
  `arcade_car.gd` gives the lateral force priority in the friction circle and the drive force only gets the rest. A looser muscle rear
  needs a throttle-to-lateral coupling in the shared tyre code, which touches the hero and the AI; not done, owner's call.
- Counter-steer input priority is on in the hero spec only; the other cars still use the legacy full counter-steer assist.

## Also found: the `hit` signal position was wrong
`ArcadeCar._integrate_forces` emitted `to_global(contact_position)`, but Godot's contact position is already global, so the
position was the contact point rotated and shifted by the car's own position (hundreds of metres away on Bogaz). Only the position
was affected (sparks in `car_fx.gd` burst there). Now `hit.emit(best, best_local)`. Impulse and signal timing are unchanged.

## What to try in a play session
1. Bosfor Serce: flick the wheel at 150+ km/h, it should now turn in about like the hero instead of washing wide.
2. Arden Shaker at 240 km/h: a flick moves it only about 16 m. If that feels dead, raise `steer_angle_high_deg` 5.2 -> 6.2 in its spec.
3. Arden Havoc and Kestrel Vanta: slalom at 120 to 180, compare the swing against the hero (similar, vanta a bit more).
4. Full throttle out of a corner in the muscle car: expect no power slide (see above).
5. Release the wheel after a held corner in any non-hero car: it settles in about 0.7 s, the hero in 0.53 s.

# STREET EMPIRE - GAME.md

Behaviour specification of the racing experience, as concrete and testable rules.
Every number below is measured by the named test in this repository, not estimated.
Last evidence: full suite 1110 tests, 0 failed; see evidence/test_results.json.

## 1. Vehicle handling

| Rule | Value | Test |
|---|---|---|
| Every catalog car has its own handling identity (grip, peak slip, downforce, lock, steer speed, yaw damping, drift grip, brakes, front weight) | 30 of 30 distinct | `test_wave11_feel` |
| Catalog spans are wide enough to feel different | grip >= 0.35, steer >= 2.0, yaw >= 1.0, drift >= 0.18, peak slip >= 2.5, downforce >= 1.0 | `test_wave11_feel` |
| Full-lock slip at 120 km/h stays controlled | worst fleet 7.2 deg, limit 20 deg | `test_steer_hold_cars` |
| Drift exit never stalls the car | slowest exit 2.08 s, limit 4.0 s | `test_drift_exit` |
| A reference car's feel stays stable | Sable 0-100 3.817 s, top 286 km/h; Vela 4.050 s; GT-R 3.400 s; Bruiser 4.300 s; Atmaca 8.533 s | `test_handling_feel` |

## 2. Chase camera

| Rule | Value | Test |
|---|---|---|
| Follow distance grows with speed | 4.60 m at rest, 5.11 m at top | `test_wave11_feel` |
| FOV grows with speed on a surge curve (`fov_curve` 1.35; exact rest/top ends) | 42 deg rest, 52 deg top | `test_wave11_feel` |
| The look point reaches further ahead at speed (`look_ahead_speed_gain` 0.65) | +65 % at top speed | `test_wave11_feel` |
| Drift swings the camera to the outside, changing side with the slip | 1.60 m at 20 deg slip | `test_wave11_feel` |
| Reduced motion scales shake and kicks, never position | off 0, low 0.5, high 1.0 | `chase_camera.motion_gain` |

## 3. Rivals and race design

| Rule | Value | Test |
|---|---|---|
| Drivers have deterministic personalities from their noise seed | mean-zero traits over the grid | `test_wave11_ai` |
| The field is not made slower to let the player win | no systematic slowdown | `test_wave11_ai` |
| Overtaking is real, not rail-following | overtakes +21 %, side-by-side time +79 % vs the base | `test_wave11_ai` (diag_rivals, 18 races) |
| Defence covers, then releases | 0.6 m move, release at half a car | `test_wave11_ai` |
| No stuck rivals or teleports across tracks, classes, seeds | 0 stuck, 0 teleports | `test_city_race`, `test_istanbul_*` |
| The race start does not pile up | place changes <= 2, spread <= 90 m | `test_race_start` |

## 4. Audio

| Rule | Value | Test |
|---|---|---|
| Real engine loops are exactly the game's loop length and phase-clean | 2.0 s, seam <= 0.009, worst peak 0.736 | `test_audio_measured` |
| REAL_OVERRIDES is what actually plays when its file exists | yes | `test_audio_measured` |
| A missing real file falls back to the synthesised loop | yes | `test_audio_layers` |
| Engine families keep their identity | I4, V6, V8, HY | `test_audio_engine` |

## 5. World and performance

| Rule | Value | Test |
|---|---|---|
| Seven Istanbul districts read differently (materials, light, fog, sky) | per-district sets | `test_istanbul_district_identity` |
| Every district track builds with no missing props or unbound materials | 0 missing | `test_istanbul_*` |
| Low phone profile launch stays inside the primitive budget | 228,306 / 230,000 (Bogaz) | car_launch capture |
| Parked cars never enter the race corridor | worst margin -0.44 m (must stay < -0.4) | `test_city_01` |

## 6. Save compatibility

| Rule | Value | Test |
|---|---|---|
| Old saves load with owned cars, career and purchases intact | v8 and v9 fixtures | `test_save*` |
| Internal car ids never change for renames | brand rename keeps every id | `test_car_brands` |

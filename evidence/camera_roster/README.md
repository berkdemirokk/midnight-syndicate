# Wave 3: chase camera framing and roster hulls

Machine: Windows 11 dev PC, RTX 5060 Ti 8 GB, Godot 4.7.2, High preset, desktop profile. Not an iPhone.

## A. Chase camera: hero car width share

QA: "the car is still under 55 % of the frame width, and the car looks small in frame".

**What changed** (`game/camera/chase_camera.gd`, preset B, the owner pick; presets A and C keep their old lens):

| | before (B) | after (B) |
|---|---|---|
| vertical FOV, rest to top speed (16:9) | 62 to 74 deg | 31 to 39 deg (rise kept: +8 deg, relatively larger) |
| camera distance behind the car, rest / top | 4.0 / 4.5 m | 4.35 / 4.45 m |
| camera height | 1.15 m | 1.25 m |
| look-ahead / look height | 9 m / 0.45 m | 6 m / -0.1 m (pitched down: the tail lamps and plate stay in frame, road ahead readable) |
| wide screens | vertical FOV fixed, car shrinks on a phone | vertical FOV narrowed so the horizontal view stays that of 16:9 (`_wide_fov`), look point lowered by `wide_look_drop_m x (1 - 16:9 / aspect)` |
| `max_hfov_gain_deg` | 14 | 20 (nitro and speed still cap the lens) |

Kept: FOV rise with speed, nitro FOV kick and kick-back, the GO launch push (`launch()`: +4 deg, 0.9 m back, shake), shake, roll, wall rays. No blur, no constant speed lines.

**Measurement.** `gameplay_reel` now writes `car_width_share` per frame: the player car's LOD0 vertices (wing and wheels included)
projected through the rendering camera at the window aspect, as a share of the frame width. Read with `py -3.10 tools/reel_width_stats.py <reel_dir>`.
Same scripted Bogaz night race (autopilot, 2 laps, seconds 8 to 20 after GO), 1280x720 and the phone aspect 1560x720 (19.5:9, `--phone`).
Cruise = 150 to 200 km/h without nitro, slow = 100 to 150 km/h. The race is not bit-identical between runs (about +-0.05 on the share).

| aspect | band | before median (range) | after median (range) |
|---|---|---|---|
| 16:9 | cruise | 0.296 (0.273-0.343) | 0.547 (0.520-0.628) |
| 16:9 | slow | 0.349 (0.313-0.399) | 0.625 (0.567-0.673) |
| 19.5:9 | cruise | 0.266 (0.245-0.306) | 0.628 (0.586-0.721) |
| 19.5:9 | slow | 0.301 (0.274-0.350) | 0.692 (0.642-0.796) |

(The 16:9 "after" run was taken one tuning step before the final wide-screen look-point change, which does not touch 16:9, so the camera is the same.)
Spot check by eye on the frames: 16:9 body about 0.55, 19.5:9 body about 0.62 at 183 km/h. The reference frames `vertical_slice/wave2_14s.jpg` (about 0.24) and the old B (about 0.34 by eye, 0.29 by projection) show why QA read the car as small.

Frames (same race moment, 183 km/h and about 105 km/h): `before169_cruise_183kmh.jpg`, `after169_cruise_183kmh.jpg`, `before195_cruise_183kmh.jpg`, `after195_cruise_183kmh.jpg`, and `*_slow.jpg`. Raw numbers: `*_reel_meta.json` (`car_width_share` is the last column).

**Tests.** `test_driver_camera` pinned the rest FOV at 62; it now pins the preset's own rest lens and a 28-36 deg band. test_driver_camera, test_reduced_motion, test_race_start, test_race_scene, test_replay, test_race_warmup, test_steer_assist, test_pursuit_mode, test_fx: 97 tests, 0 failed.

Trade-off to know: the share falls with speed (FOV rise), about 0.65 near 100 km/h to 0.52 near 200 km/h on 16:9, and the nitro kick dips it further for a moment (by design).

## B. Roster: duplicate hulls and vintage cars

**Hull provenance** (THIRD_PARTY_LICENSES.md, LOD0 file hashes, mesh counts): the 30 catalogue cars have 30 different credited source models and 30 different LOD0 files; no two cars share a glb. A silhouette comparison of the glbs does not separate them (every car is normalised to the same box and all pairs overlap about 90 %), so "same hull" here is a family look, not a shared file:

- muscle coupe family (vinish.dev): `arden_bruiser`, `arden_havoc`, `arden_ramjet`, `arden_shaker` (all rival-flagged, 262-300 km/h). In a `street,muscle` grid four of five rivals are this one silhouette.
- hatchbacks: `noctra_vela`, `bosfor_kivilcim`, `bosfor_serce`.
- vinish.dev saloons and GTs: `noctra_sovereign`, `noctra_volta`, `kestrel_gtr`, `noctra_meridian`, `kestrel_marten` (decimated to the same 90k budget).
- body-kit derivatives: `kestrel_vanta` (Mid-Engine Supercar + rombo kit) and `bosfor_yildirim` (Hypercar + vampa kit); `kestrel_apex` and `kestrel_revenant` and `kestrel_strike` and `noctra_azure` all come from Unity Fan concept cars.
- vintage (Lodos heritage, class `classic`): `bosfor_kartal`, `lale`, `galata`, `moda`, `pera`, `sahil` plus `atmaca_modified` (drift sedan, 170 km/h).
  Earlier history already dropped two true duplicates (noctra_regent was the sovereign body with another wing, noctra_monarch the meridian body, PROGRESS.md).

**How a race ends up with the same hull twice** (RaceConfig.rival_mix, race_scene `_spawn_cars`, `CarCatalog.rival_models`):

1. `rival_mix` defaults to false: every rival is a clone of the player's model (5 identical hulls). All career events switch it on; the default only reaches dev races, captures (`gameplay_reel` without `--mix`) and the router fallback. Not changed (tests and captures rely on it); use `--mix`.
2. Class pools smaller than the grid: the four `street`-only events (`wharf_sprint`, `yildirim_simit`, `yildirim_cumba_sprint`, `galata_sprint`) have only two rival-flagged street cars (`noctra_sable`, `arden_ramjet`) for three rivals: one repeats, and with the starter as the player the grid held the player's own hull. `bosfor_vali` (250 km/h) cannot be flagged: it is below the 252 km/h profile cap (test_rivals_reach_the_speed_profile_cap).
3. Vintage cars: they race only in `classic_cup` (class filter `classic`), which is intended. The one leak was the fallback in `_rival_ids()` (fewer than two flagged cars available returned every car, vintage included).

**Changes** (`game/vehicles/car_catalog.gd`, nothing deleted, no save or purchase touched):

- `_rival_ids()` fallback and `_rival_pool()` fallback skip heritage cars unless the class filter names them.
- the player's model leaves the rival pool when two other models remain (was three).
- new test `test_street_grids_hold_no_vintage_cars_and_not_the_players_hull`.
- Catalog, shop, career, events, garage and economy tests: 326 tests, 0 failed.

Open for the owner (not low-risk, so not done): give the `street` class a third rival-flagged car (needs a 252+ km/h street model), or widen the four street-only events to `street,muscle`; thin the muscle-coupe family to two cars in rival grids; default `rival_mix` on.

## Lead review, 2026-12-04: lens retuned

The 31 deg lens reached 0.55-0.63 of the frame width but cut off the tail and the plate at the bottom of the frame, and the long lens flattened the road ahead and the sense of speed. Rejected. Preset B is now a medium lens (rest 4.6 m, top 5.1 m, height 1.3 m, look height 0.7 m, look-ahead 9 m, vertical FOV 42 to 52 deg at 16:9, the wide-screen rule kept). Measured on bogaz night, 16:9, gameplay_reel: cruise 150-200 km/h median **0.367** (was 0.30), 100-150 km/h **0.405**. The whole car, the road ahead and the skyline are in view: final_B42_169_201kmh.jpg.

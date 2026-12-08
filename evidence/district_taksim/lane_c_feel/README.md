# Lane C feel round: Taksim wider road, S-bend, bright day and sunset (2026-12-08)

Judged on the phone profile (`--preset=low --phone-profile`), as the brief asks. One High day frame is kept for reference only.

## What changed
- Drivable road 12.6 m (three 4.2 m lanes; was 10.5 m). The building line, square guard wall, bollards (7.1 m), festoons and the spanning arch moved out with it.
- One gentle S-bend (12 m amplitude, 360 m wave) replaces the long straight on s 250-610. Lap 2051 m. Grid, tram stop and finish stay on straight road.
- Day: sun 58 deg, warm (1, 0.9, 0.74), energy 3.6, ambient 1.4, exposure 1.16, saturation 1.24. Sunset: sun 19 deg, energy 3.4, ambient 1.45, exposure 1.14, saturation 1.22. Night is unchanged.
- No alternate line: the Taksim road pipeline (build_road.py) builds one closed loop only, so a side-street shortcut or a plaza cut would need a branch-capable road builder and AI routing.

## Render block (sidecar of every phone frame)
`{"adapter": "NVIDIA GeForce RTX 5060 Ti", "adapter_type": "discrete", "lighting_valid": true, "phone_profile": true, "preset": "low", "rendering_method": "mobile", "msaa_3d": 0, "screen_space_aa": "off", "scaling_3d_scale": 1.0, "viewport_size": [1920, 1061]}`

## Budget (desktop RTX 5060 Ti, at=1; not iPhone numbers)
| run | prims | draws | cap |
|---|---|---|---|
| Low phone day | 175,883 | 195 | 230k / 250 |
| Low phone sunset | 173,175 | 194 | 230k / 250 |
| Low phone night | 173,307 | 195 | 230k / 250 |
| High day (reference) | 276,746 | 269 | 420k / 500 |

## Frames
`sheet_feel_phone.jpg`: rows are day, sunset and night. Columns are the race start and spots 638 (square entry), 430 (S-bend, chase height), 520 (S-bend exit) and 284.

## What the frames show
- Day reads bright and open. The road spans about three car widths, and the S-bend shows as a gentle sweep at chase height.
- Sunset reads warm. It shows a low-sun glint on the cobbles.
- The cobbles at day are a little light. To check: whether they still read at speed on a real phone.

## Tests
- 47 tests, 0 failed after merging day/premium-push: the Taksim tests, plus test_detail_profile, test_finish_line, test_race_start_districts, test_road_ao_world and test_city_registry.
- Another 34 tests that touch Taksim, 0 failed (crowd walkers, Nisantasi district, export perf build, district identity, kit families, mesh splitter, rail panels, road tone, career ladder).
- `asset_factory validate`: 1714 records, 0 failing.

# Lane C: Taksim day cobbles get more tone (2026-12-08)

Lead review of 413c070e: the day setts were washed out, almost white. Sunset was right and the facades should stay as bright as they were.

## Change
- In TimeOfDay, the Taksim granite setts (M_Cobble) always took albedo_scale 1.0 and scan_contrast 1.0. The road tone knobs never reached them.
- New per-track fields `sett_albedo` and `sett_contrast` (default 1.0, so nothing else changes) are applied to M_Cobble.
- Taksim day uses `sett_albedo` 0.5, `sett_contrast` 1.3 and `road_specular` 0.12 (was 0.3). With the asphalt replaced, this specular only reaches the setts.
- Sunset and night are unchanged. The facades are unchanged.
- Tried before this: albedo 0.8 / contrast 1.15 gave road luma -3%, and 0.62 / 1.3 gave -7%. The diffuse sun sits near the tonemap shoulder, and the sun specular glares toward the horizon, so albedo alone hardly moved the frame.

## Result (Low phone day, mean luma of the road crop x 500-1400, y 700-1060)
| spot | before | after |
|---|---|---|
| 638 square entry | 181 | 157 |
| 430 S-bend | 185 | 155 |
| 520 S-bend exit | 202 | 177 |
| 284 | 184 | 156 |

Stone contrast at spot 520: stddev 31.5 before, 37.3 after.

`sheet_day_cobble_ab.jpg`: the top row is before (413c070e) and the bottom row is after.

## Render block (sidecar)
`{"adapter": "NVIDIA GeForce RTX 5060 Ti", "adapter_type": "discrete", "lighting_valid": true, "phone_profile": true, "preset": "low", "rendering_method": "mobile"}`

Budget: unchanged at 175,883 prims and 195 draws (Low phone day, desktop RTX 5060 Ti at=1, not iPhone numbers).

## Tests
31 tests, 0 failed: the Taksim tests, test_road_tone and test_detail_profile.

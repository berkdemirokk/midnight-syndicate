# Lane C: Taksim sett scale and near crowd at speed (2026-12-08)

Lead review of taksim_speed_day_low_1 (209 km/h, 88816e60) asked for two fixes:
- Setts read about 35-40 cm next to the car, toy-sized.
- Faceless standing figures by the right kerb looked cheap at close range.

## Changes
- `taksim_street.gd` SETT_TILE_M changed from 2.6 to 1.04, so the tiling is 2.5x denser.
  - Stones now read about 10-15 cm.
  - The normal and roughness maps share the same UV, so they stay matched.
  - The road AO is a world-space map that does not depend on the sett tile.
- `taksim_crowd.gd`: standing people (cards, card clusters, 3D figures) stand in a band 2.8-3.3 m off the road edge. That is 2.0-2.5 m behind the bollard line at 0.8 m, by the shop fronts.
  - Group members that fall nearer than 2.2 m are kept at 20%. So are walkers that end up standing nearer than 2.7 m.
  - Walkers keep the whole pavement band.
  - The crowd count is unchanged: Low has 13,668 people now, 13,888 before. The far crowd stays.
  - A first try that dropped 80% of everyone within 3.0 m emptied the far pavement too (8,423 people), so it was rejected.
  - The chase camera is untouched; it belongs to Lane A.

## Before and after (taksim_speed, Low phone, day, the car moving)
`sheet_speed_ab.jpg`: the top row is before (lane_c_speed), the bottom row is after. The autopilot run differs slightly, so the shots land at s 591-674 instead of 600-684.

| shot | before s / km/h / prims / draws | after s / km/h / prims / draws |
|---|---|---|
| 0 | 600 / 190 / 178,915 / 164 | 591 / 190 / 170,232 / 161 |
| 1 | 641 / 209 / 178,490 / 149 | 631 / 207 / 180,235 / 157 |
| 2 | 684 / 203 / 171,242 / 134 | 674 / 211 / 169,031 / 126 |

Desktop RTX 5060 Ti numbers, not iPhone numbers. Frame times are 5.2-5.7 ms avg.

## Render block (sidecar)
`{"adapter": "NVIDIA GeForce RTX 5060 Ti", "adapter_type": "discrete", "lighting_valid": true, "phone_profile": true, "preset": "low", "rendering_method": "mobile", "screen_space_aa": "fxaa", "viewport_size": [1920, 1061]}`

## Not verified
- Shimmer at speed: the frames are stills, so they show no aliasing on the denser setts. They cannot prove that there is no temporal flicker.
- That needs a short video, or a look on the phone.

## Tests
20 tests, 0 failed: test_taksim_crowd, test_istanbul_taksim, test_district_taksim, test_taksim_square and test_crowd_walkers.

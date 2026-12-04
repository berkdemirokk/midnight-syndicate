# City and lighting pass, Bogaz night (wave3/city-low)

Machine: NVIDIA GeForce RTX 5060 Ti, Windows 11, Vulkan, Mobile renderer, desktop. Nothing here is an iPhone number.
Scenario `tod_tracks --only=bogaz:night --at=<s>` (real race scene, autopilot, chase camera, 1920x1061 window). High = desktop profile, Low = `--preset=low --phone-profile`. Before = HEAD 21825889, after = this branch. Same race second and the same player position (s within about 1 m, checked on the "player s=" line; the Low t24 frame never matched and is left out). Before is on the left (top in the stacked crops), after on the right.

## What changed (shader and one data row, no geometry, no new draw)
- `world/street_fronts/photo_facade.gdshader` + `photo_fronts.gd` (Bogaz group only, `wall_fx`): the blank party and back walls of the photo rows, the big flat brick slabs, are dressed:
  - brick repeat broken: the scan was repeating every 1.5 m (the diamond lattice); now 2.4 m per repeat plus a second read at another scale blended in patches, anisotropic filtering on the wall maps;
  - a window grid computed in metres: stone surrounds and sills, shadow under each sill, reveal shadow, mullion cross; lit rooms (amber, curtain pattern), dark glass that catches street lamps, closed timber shutters, balconies with railings, doors and roller shutters on the ground floor; 40 % of the windows are lit after dark;
  - storey string courses with a shadow under each, eave shadow, rain drips, a tone and warmth per house (side districts no longer repeat one wall);
  - features fade into the wall tone when a window is under about 3 px, so nothing crawls at distance; edges use derivative anti-aliasing (Low has no MSAA).
  - Galata, Maslak and City 01 rows do not set `wall_fx` and keep their walls (test below).
- `shaders/board_sponsor.gdshader`: anisotropic mipmaps on the sponsor atlas. The boards were sampled with plain trilinear along a grazing barrier, which turned the diagonal hatch and the lettering into blocks.
- `shaders/wet_asphalt.gdshader` (Low night path only): the panorama reflection takes 7 taps down the elevation instead of 5 and a lower light threshold with a higher gain, so lit windows and lamps streak on the wet road. Still one `textureLod` and no `texture()` (test_road_sheen). Other tracks on Low night use the same path: Maslak night Low checked, wetter and no orange sheet; Galata cobbles unchanged.
- `world/istanbul_bogaz/bogaz_shore.gdshader`: anti-aliased window grid on the far-shore blocks (hard `step()` stair-stepped on Low).
- `tests/test_photo_rows_look.gd`: `test_bogaz_party_walls_are_dressed_and_other_tracks_are_not`.

## Render blocks (lighting_valid true, GPU, not software; sidecars `bogaz_night_*.json` of the capture runs)
High: `{"adapter":"NVIDIA GeForce RTX 5060 Ti","adapter_type":"discrete","anisotropic_filtering":16,"lighting_valid":true,"msaa_3d":2,"phone_profile":false,"preset":"high","rendering_method":"mobile","scaling_3d_scale":1.0,"screen_space_aa":"off","showroom":false,"software_renderer":false,"viewport_size":[1920,1061]}`
Low: `{"adapter":"NVIDIA GeForce RTX 5060 Ti","adapter_type":"discrete","anisotropic_filtering":4,"lighting_valid":true,"msaa_3d":0,"phone_profile":true,"preset":"low","rendering_method":"mobile","scaling_3d_scale":1.0,"screen_space_aa":"off","showroom":false,"software_renderer":false,"viewport_size":[1920,1061]}`

## Pictures
- `t10_high_full_before_after.jpg`, `t10_low_full_before_after.jpg`: the race chase view 10 s after GO (s 534 m, the brick slab).
- `wall_t10_high_crop.jpg`, `wall_t10_low_crop.jpg`: that wall at native size.
- `billboards_t10_high_crop.jpg`, `billboards_t10_low_crop.jpg`: sponsor barrier, before above, after below.
- `t16_high_full_before_after.jpg`, `t16_low_full_before_after.jpg`, `rows_t16_*_crop.jpg`: the row ends down the street (s 780 m); the diamond brick gables become lit buildings.
- `t6_low_full_before_after.jpg`, `road_t6_low_crop.jpg`, `road_t6_high_crop.jpg`: wet road, Low gains streaked light, High is the reference (s 331 m).
- `t24_high_full_before_after.jpg`: cobble street, unchanged by design (photo rows already carried it).

## golden_compare (`bogaz_night`, golden = High; ranges are provisional)
Both before and after are RANGE_BROKEN on `bogaz_night`, `bogaz_day`, `bogaz_sunset` (the 10 s race frame varies run to run: car, sky, rain, rivals). Region numbers, before to after (final shader state, `golden_high/golden_report.json` in the gpu_verify folder):
- night city: luma_mean 0.090 to 0.111 (range min 0.248), luma_p90 0.235 to 0.396 (range min 0.528): closer, still below the golden.
- night road_near: luma_p90 0.188 to 0.153 (range max 0.158: now inside); sharpness 0.0074 to 0.0085 (range min 0.028: still broken, wet road, not changed on High).
- day city: p10 0.0627 to 0.0588 (range min 0.0716, broken before and after, slightly worse: the dark panes), p90 0.549 to 0.541 (range max 0.491, broken before and after).
- sunset: an intermediate version of the walls pushed the city region over its clipped limit (0.291 vs 0.263); the night-only wall lift fixed it, the final sunset frame has no city break. The sunset road_near break moves between 0.27 and 0.34 across runs of the same build, so it is noise, not this change.
I looked at every pair (`gold_*` side-by-sides were viewed, day and sunset included): walls read as buildings, no regression seen.

## gpu_verify (`evidence/gpu_verify/20261204_173801/`, bogaz, High and Low, phone profile for the budgets)
Chase view 10 s after GO: all four cells PASS. Low night 208,412 prims / 212 draws (230,000 / 230), 3.6 ms avg, p99 5.4; Low day 208,890 / 207; High night 442,905 / 360 (450,000 / 500); High day 416,756 / 296. Frame time is the desktop GPU, not a phone.
Race start peak (`car_launch`, 2 runs): Low 262,703 prims / 202 draws, High 515,897 / 260: both FAIL the budget. **Not caused by this branch:** the same run on the untouched HEAD gives Low 261,183 and High 515,897 (`gpu_verify_baseline_launch_HEAD_21825889.md`). The change is shader-only, the primitive count does not move. The peak is the rivals and nitro flames in the first 6 s after the race-start merge (earlier hero-car evidence had 229,006). Bringing it under budget needs the car LOD side, which this task did not touch.

## Tests (touched areas, all pass)
test_photo_fronts, test_photo_rows_look (new test included), test_road_sheen, test_road_look, test_road_tone, test_road_ao, test_detail_profile, test_istanbul_bogaz, test_istanbul_bogaz_shore, test_istanbul_bogaz_waterfront, test_street_props.

## Honest assessment
Facades: the flat brick slab and the diamond repeat are gone and the row ends carry windows, courses and lit rooms on High and Low; that was the visible box-canyon cue. The street faces (photo pictures with relief) were not changed. Low road: clearly wetter, but still not High (no real planar mirror, the streaks come from a fixed panorama, so they do not match the actual windows). Billboards: crisper at grazing angles; the atlas itself was not re-authored. The golden ranges stay broken for reasons that were already there.
Risks: the dressed walls are procedural, so they will look like the same window grid on every house until someone adds per-house variants; wet_asphalt's 7-tap pano is shared by every track on Low night (7 low-mip taps instead of 5 per road pixel: unmeasured on an iPhone); the Low and High race-start primitive peak stays over budget.

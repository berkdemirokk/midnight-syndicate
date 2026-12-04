# Wave 6: the historical Bosphorus night (Ortakoy Sahil), branch `wave6/night`

Machine: NVIDIA GeForce RTX 5060 Ti, Windows 11, Vulkan, Mobile renderer, desktop GPU. Nothing here is an iPhone number.
All frames are real GPU captures through `tools/ui_capture.py tod_tracks` (`lighting_valid: true`, `software_renderer: false`,
sidecars next to every PNG, `render` blocks and perf in `render_blocks.txt`). Brief: owner reference pack 10_RACE_ART_DIRECTION,
01_old_night_race_owner_reference, details/05 and 06 (warm lit shop windows, signs, arched lit windows, bridge against a cool sky,
controlled wet reflections, local contrast kept).

Before = the same build with `--diag-no-night-look` (wave-5 look, wave-5 tree share, old necklace size), after = default.
Same scenario, preset, resolution, race timestamps (6 s and 24 s after GO, `--at=`; high = desktop profile, low =
`--preset=low --phone-profile`), plus the golden timing (10 s, `sheet_high_night_t10_golden_timing_before_after.jpg`) and a
day frame. The autopilot race is not frame-deterministic: rivals and the car differ a little between runs.
`sheet_*_before_after.jpg` = before left, after right. `after_high_night_t6_facade.png` is the `--facade` close camera.

## What changed (shader / atlas / emissive only, no new geometry)
1. **Illuminated Turkish shop signs** (`tools/gen_shop_signs.py` -> `shop_signs.png`, 1024x2048, 12 invented names: ISKELE KAHVE,
   BOGAZ ECZANESI, LIMAN LOKANTASI, ORTAKOY KUMPIR ... with Turkish letters, Anton OFL, in `ASSET_MANIFEST.json`). `Storefront.build`
   puts one sign board (2 triangles, replaces nothing) over the facade picture's blank sign board above the awning of every Bogaz
   shop; vertex alpha 0.8 + UV2 mark it, `photo_facade.gdshader` draws it emissive (`sign_gain`). Neighbours never share a sign.
2. **Shop windows glow as rooms** (`storefront_glass.gdshader` `room_gain`, `PhotoFronts` Bogaz group): shop interior light 2.3
   (1.6), room walls/floor/ceiling 2.2x at night, shuttered shops 20 % -> 3 %, cool LED 25 % -> 10 %.
3. **Street light on the lower storeys** (`street_wash` in `photo_facade.gdshader`): the day picture lit warm, strongest at shop
   height and fading under the roof, so facade colour, balconies and cornices read at grazing angle; night tint of the facade
   x1.25; lit rooms on the dressed party walls 40 % -> 62 %.
4. **Bridge necklace** lamp size 2.2 -> 3.0 m (cable lights read at 700 m). **Pavement trees** 70 % -> 35 % of the shops
   (the dark crowns hid the lit shop fronts; also pays back primitives).
5. Low/phone: identical shader and atlas path, no extra light, no extra geometry.
6. `--diag-no-night-look` switches 1-4 off for A/B (same convention as the other `--diag-*` flags).

## Budget (`car_launch --track=bogaz --at=12`, `car_launch_numbers.txt`)
| | before | after |
|---|---|---|
| Low phone peak primitives (limit 230,000) | 229,550 (draws 189) | **229,420** (draws 188) |
| High peak primitives (limit 450,000) | 430,373 (draws 257) | **429,905** (draws 255) |
Per-second windows after t = 6 s differ by up to 17k on Low between runs (non-deterministic rivals); the peak, the contract
number, did not rise. Sign quads are 2 triangles per shop and are paid back by the tree cut.

## Golden compare (`golden_compare_output.txt`, `golden_compare_before_output.txt`, `golden_compare/`)
Both before and after break the tripwires of the three Bogaz goldens (exit 1) for reasons older than this wave (car and
near-road luma, day road sharpness). What this wave moved in `bogaz_night`: `city` (facades) mean 0.18 (below range) -> in range;
`city` p90 0.81 and clipped 0.18 are now above the range (0.65 / 0.10): the lit signs and shop windows are the brightest
pixels of the frame. Looked at: no bloom wash, car silhouette and road edges intact, the sky stays dark purple; the
tripwire is reported, not hidden. Day: unchanged (the same car/road breaks as before). Sunset: city p90 0.80 vs 0.79.

## Day check
`sheet_high_day_t6_before_after.jpg`, `sheet_low_day_t6_before_after.jpg`: day is unchanged apart from the pavement-tree
share and the new sign boards (visible as printed boards by day).

## Honest limits
- Where a track section has a high parapet (Bogaz t = 24 s) the ground floor is behind the wall; the signs sit above it at
  3.7 m in most sections but the chase view mostly shows the upper floors there. The old image's open shop row with
  pedestrians is not reproduced: no pedestrian asset was added (no existing shop-front figure card exists).
- Low wet-road reflection still uses the shared night panorama; High mirrors the real shop fronts via the planar mirror.
- No iPhone measurement.

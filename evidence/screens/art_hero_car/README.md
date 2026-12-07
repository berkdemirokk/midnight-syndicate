# Hero car art pass, Bogaz night (wave/art-hero-car)

Machine: NVIDIA GeForce RTX 5060 Ti, Windows 11, Vulkan, Mobile renderer, desktop. Nothing here is an iPhone number.
Scenario `tod_tracks --only=bogaz:night` (real race scene, autopilot, 10 s after GO, 1920x1061 window), High preset on the desktop profile and Low preset on the phone detail profile (`--preset=low --phone-profile`). Before = commit a15373f3, after = this branch. Sidecars next to the images (`*_before.json`, `*_after.json`).

## What changed
- `shaders/car_reflection.gdshader`, `CarMaterials.set_reflection(..., street_strip, road_damp)`: the paint mirror gets two soft street-light strip bands at fixed reflection elevations (a continuous highlight line along shoulders and haunches) and a damped wet-road half of the panorama (its orange smears were the blotch on the bumper). Race night only (`STREET_STRIP` 1.6, `STREET_ROAD_DAMP` 0.35, passed from `race_scene.gd`); garage and menu keep strip 0 / damp 1 and are pixel-identical (below).
- `RAIN_BEAD_SCALE` 0.2 -> 0.08 (High) and `RAIN_BEAD_SCALE_LOW` 0.07 -> 0.0 with the normal map off on Low: the beads were the crumpled-foil blotches on the rear deck.
- Low: `CarMaterials.set_edge_sheen` (paint rim, one pass, no geometry) as a stand-in for the mirror.
- `shaders/contact_shadow.gdshader`: tight dark contact edge at the sill (`edge * 0.6`), so the car stands on the road with the underglow starting away from the body. Shared with traffic cars.
- `REAR_REST` 1.9 -> 2.8: running tail lamps bloom a little more.
- Tyres and rims: no change. In the chase view they are hidden behind the fenders; `car_studio` wheel_closeup and side show 10-spoke rims, tread and dark rubber already reading clearly.

## Rejected
A mirror pass on the Low player car looked clearly better (`t6` trial) but adds ~14.5k primitives: `car_launch` bogaz Low peak_total 229,006 -> 243,500 against the 230,000 Low budget. Not shipped. Open option: a Low mirror pass that fades in after the launch window.

## Render blocks (all lighting_valid true, GPU, not software)
High, before and after: `{"adapter":"NVIDIA GeForce RTX 5060 Ti","adapter_type":"discrete","anisotropic_filtering":16,"lighting_valid":true,"msaa_3d":2,"phone_profile":false,"preset":"high","rendering_method":"mobile","scaling_3d_scale":1.0,"screen_space_aa":"off","showroom":false,"software_renderer":false,"viewport_size":[1920,1061]}`
Low, before and after: `{"adapter":"NVIDIA GeForce RTX 5060 Ti","adapter_type":"discrete","anisotropic_filtering":4,"lighting_valid":true,"msaa_3d":0,"phone_profile":true,"preset":"low","rendering_method":"mobile","scaling_3d_scale":1.0,"screen_space_aa":"off","showroom":false,"software_renderer":false,"viewport_size":[1920,1061]}`

## golden_compare (`bogaz_night_1129`, golden = High)
car region: luma_mean golden 0.202, before 0.185, after 0.190; luma_p90 golden 0.518 (range max 0.578), before 0.498, after 0.557: car region in range before and after. sharpness golden 0.052, before 0.060, after 0.058.
road_near in range both. sky and city regions are broken before AND after (before: city mean 0.177, sky p90 0.012; after: city 0.145, sky p90 0.024). They are the skyline and the sky, which this change does not touch; the frame at 10 s varies from run to run (camera position, rain, moon), so they are not a car result.
Low has no golden (the manifest is High only); `golden_compare` warns "candidate preset is low, the golden is high". Low car region luma_mean 0.166 -> 0.165, p90 0.353 -> 0.361 (tripwires only, look at the pair).
Garage (`garage` scenario, all five golden frames): before and after metrics are identical to four decimals. All five were already RANGE_BROKEN before this change (the garage moved on since 11-29), so this wave neither fixes nor worsens them.

## Performance (desktop 5060 Ti, `tod_tracks` PerfProbe, 3 runs each, frame_ms_avg)
Low:  before 4.63 / 4.58 / 5.02, after 4.94 / 4.49 / 4.86 (second set 4.34 / 4.64 / 3.74). Primitives 193,120 both.
High: before 4.92 / 6.04 / 5.91, after 5.02 / 5.00 / 4.90 (second set 5.81 / 5.71 / 5.85). Primitives about 372k both.
Session noise is about +-1 ms, larger than any difference; no consistent regression, no geometry added. `car_launch` bogaz Low phone profile peak_total 229,006 before and after (budget 230,000).

## Files
`bogaz_night_{high,low}_car_before_after.jpg` (crop, before left), `*_full.jpg`, `race_{drift,pack,racing_10s}_before_after.jpg` (High, race_bogaz, before left; the two runs differ in autopilot timing).

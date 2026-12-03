# Graphics benchmark

Numbers from the dev PC only. Never present these as phone numbers (B1 and B2 in BLOCKERS.md: no iPhone test yet).
Machine: dev PC, NVIDIA GeForce RTX 5060 Ti, Windows 11, Godot 4.7.2 Mobile renderer, 1920x1080 window (viewport 1920x1061).
Probe: `devtools/perf_probe.gd`, 60 frames after warm-up, vsync off.

## Hero car in engine

Machine: dev PC, RTX 5060 Ti, Windows 11, Godot 4.7.2 Mobile renderer, 1920x1080 (viewport 1920x1061). Dev PC numbers only, not phone numbers.
Source: shipped GLBs, final ship of this session (sha256 0e60.. LOD0, 2a82.. LOD1, 8bf6.. LOD2). Captures: `evidence/screens/car_studio/`, perf JSON beside each PNG.

Triangles per LOD (whole car, col_body excluded): LOD0 86 397, LOD1 27 498, LOD2 6 799. Budgets 45k-90k, 28k, 7k. All pass.
Materials at LOD0: 15 names, budget 14. FAIL, extra material M_Pillar (see docs/design/CAR_INTEGRATION.md).
Draw objects at LOD0: 17 (col_body excluded), budget 20. Pass.

Draw calls and objects from the perf counter (single run each; frame times are noisy, not used for claims):
| shot | draw calls | primitives | frame ms avg |
|---|---|---|---|
| empty_studio (no car, baseline) | 4 | 24 | 0.60 |
| front34 (LOD0, one car) | 21 | 93 503 | 0.92 |
| side (LOD0) | 20 | 90 341 | 0.90 |
| wheel_closeup (LOD0) | 21 | 164 621 | 1.42 |
| lights_on (LOD0, brake lamps) | 21 | 93 513 | 0.90 |
| rear34 (LOD0) | 21 | 93 513 | 0.91 |
| lod1 (forced, one car) | 30 | 44 820 | 0.44 |
| lod2 (forced, one car) | 25 | 9 566 | 0.38 |
| paint_variants (three cars, LOD0) | 57 | 332 081 | 1.08 |

Car alone (shot minus baseline): LOD0 17 draw calls per car (matches the 17 LOD0 objects). LOD2 21.
LOD1 shows 26, more than LOD0 with the same 17 mesh objects. Not explained, not chased. Shadow passes may be in the counter.

Texture memory: not measured per car. The perf probe reports one process figure, 444 MB video memory, identical in every shot, so it is not a car figure.
Car texture sources: flake 512 px, carbon base and normal 512 px, tyre base and normal 1024 px, brake, lens and plate per LOD.

## Garage

Machine: dev PC, NVIDIA GeForce RTX 5060 Ti, Windows 11, Godot 4.7.2 Mobile renderer, preset `high`, dev PC numbers only, not phone numbers.
Source: `evidence/screens/garage/*.json` (capture scenario `garage`, 60-frame probe after warm-up, vsync off).

| shot | size | draw calls | primitives | objects | frame ms avg | p95 | video MB |
|---|---|---|---|---|---|---|---|
| overview | 1920x1080 | 190 | 103 829 | 330 | 1.54 | 5.36 | 510 |
| front | 1920x1080 | 209 | 104 661 | 349 | 1.40 | 2.26 | 510 |
| overview | 2556x1179 | 205 | 108 105 | 345 | 2.12 | 5.51 | 566 |

Frame times are single runs and noisy. Video memory is the process figure, not a garage-only figure.

### Garage, review round 2 (same machine, same preset)

Source: `evidence/screens/garage/*.json` after the lighting, tab and upgrade-row fixes.

| shot | size | draw calls | primitives | objects | frame ms avg | p95 | video MB |
|---|---|---|---|---|---|---|---|
| overview | 1920x1080 | 190 | 103 829 | 330 | 1.67 | 5.52 | 511 |
| front | 1920x1080 | 209 | 104 661 | 349 | 1.54 | 1.57 | 511 |
| rims_tab | 1920x1080 | 191 | - | - | 1.66 | 5.52 | 511 |
| overview | 2556x1179 | 205 | 108 109 | 347 | 1.99 | 5.32 | 567 |

Dev PC numbers only, not phone numbers. Frame times are single 60-frame probes. Video memory is the process figure.

## City 01 in engine

Machine line: dev PC, NVIDIA RTX 5060 Ti 8 GB, Windows 11, Godot 4.7.2 Mobile renderer (Vulkan on desktop), 1920x1080, vsync off.
These are dev PC numbers. No phone has been measured. These numbers come from a desktop GPU and say nothing reliable about iPhone frame rates or thermals.

Pass: QA + optimization run, after the race reflection, car fill light, tyre smoke, city intrusion/skyline/draw-call and AI fixes.
Before = the numbers recorded in the previous pass of this section. After = this pass (same machine, same scenarios).

Sources: `evidence/screens/city_presets/*_300f.json` (scenario `city_presets`, run once per preset with `--preset=low|medium|high`, 60 settle frames, then `cap.measure` over 300 frames, vsync off) and `evidence/screens/race_city/*.json` (scenario `race_city`, one-lap run `--laps=1`, preset high, autopilot player, 5 rivals; each shot has a 60-frame probe). Logs: `evidence/logs/city_presets_qa_{low,medium,high}.log`, `evidence/logs/race_city_qa_1lap_r3.log` (the run that produced the shots kept here; r1 and r2 are earlier attempts).
The probe measures the frame loop on the CPU side with vsync off. It does not isolate GPU time, so treat the ms figures as relative numbers, not GPU cost.

### Optimization pass: race-pace pack, budgets, Low scale (current)

Machine: dev PC, RTX 5060 Ti, desktop, Mobile renderer (Vulkan), Windows 11, Godot 4.7.2, 1920x1080 window, vsync off. Dev PC numbers only.
Sources: `evidence/screens/city_presets/*_300f.json` (scenario `city_presets`, one run per preset, 300-frame probe per view), pack draw-call spread in `evidence/logs/city_presets_opt_{low,medium,high}.log`, race check `evidence/logs/race_city_opt_high_1lap.log`.

Changes in this pass:
- Planar mirror: off on Medium, on High only (`race/race_scene.gd` `_apply_reflection`). On High the mirror camera far plane is capped at 150 m (`PlanarReflection.max_distance_m`) and the mirror renders every second frame (`every_second_frame`).
- Mirror camera has physics interpolation off. The "Interpolated Camera3D triggered from outside physics process" warning came from `PlanarReflection/@SubViewport/@Camera3D`. The one-lap High race log has 0 of these warnings (the older race log had 2).
- Low renders at 0.67 on desktop. `GraphicsPreset.effective_scale()` returned 1.0 unless `scaling_confirmed_on_device` was set, so every preset read 1.00. Now desktop builds use the preset scale (Low 0.67, Medium 0.85, High 1.00). Phone builds still use 1.0 until a device measurement, and dynamic resolution stays gated on that measurement. Medium moved from 1.00 to 0.85 on desktop as a side effect of the same rule.
- `city_presets` pack view waits until two cars are above 120 km/h before settling and measuring (race pace; before, it was measured about 24 km/h after GO). Its log also prints the per-frame draw-call spread over 120 frames, because the probe reads one frame and the High mirror is on every second frame.

Pack view = 6 cars (player plus 5 rivals) at race pace, 300 frames. Budget verdicts use the worst sampled frame; the median is shown too.

| preset | budget (draw calls) | worst frame | median frame | verdict |
|---|---|---|---|---|
| low | 250 | 253 | 240 | FAIL (over by 3) |
| medium | 350 | 255 | 242 | PASS |
| high | 500 | 458 | 415 | PASS |

Before and after, pack view (draw calls):

| preset | before (previous pass, start of race, one probe frame) | after (race pace, one probe frame) | after, 120 sampled frames: min / median / max |
|---|---|---|---|
| low | 326 | 252 | 233 / 240 / 253 |
| medium | 629 | 254 | 234 / 242 / 255 |
| high | 633 | 247 | 238 / 415 / 458 |

The before column is not comparable with the after column. It was taken about one second after GO at about 24 km/h, from one frame. A race-pace before run was not measured. The High row alternates: frames that render the mirror sit near 415 to 458 draw calls, and the others near 238. So the mirror adds about 175 to 220 draw calls on each frame it renders.

Preset table (city views 300 frames each, pack at race pace; `draw calls` is the single probe frame; ms figures are CPU frame time, not GPU time):

| view | preset | ms avg | p95 | p99 | fps | draw calls | primitives | video MB | 3D scale |
|---|---|---|---|---|---|---|---|---|---|
| neon_strip | low | 1.46 | 2.72 | 5.42 | 684.7 | 193 | 127 966 | 634 | 0.67 |
| neon_strip | medium | 1.21 | 1.76 | 5.26 | 826.8 | 195 | 129 450 | 647 | 0.85 |
| neon_strip | high | 1.76 | 3.79 | 5.60 | 567.4 | 195 | 130 086 | 697 | 1.00 |
| downtown_overpass | low | 1.48 | 2.53 | 5.37 | 676.2 | 55 | 63 668 | 634 | 0.67 |
| downtown_overpass | medium | 1.81 | 3.17 | 5.55 | 552.4 | 57 | 65 152 | 647 | 0.85 |
| downtown_overpass | high | 1.27 | 1.46 | 1.68 | 787.7 | 57 | 65 788 | 697 | 1.00 |
| underpass | low | 1.00 | 2.00 | 4.47 | 998.4 | 157 | 42 724 | 634 | 0.67 |
| underpass | medium | 0.99 | 2.11 | 5.07 | 1013.5 | 159 | 44 208 | 647 | 0.85 |
| underpass | high | 0.90 | 0.96 | 2.74 | 1116.1 | 159 | 44 844 | 697 | 1.00 |
| pack (6 cars, race pace) | low | 2.12 | 3.06 | 3.54 | 470.8 | 252 | 210 656 | 723 | 0.67 |
| pack (6 cars, race pace) | medium | 2.29 | 3.96 | 5.42 | 436.0 | 254 | 212 140 | 736 | 0.85 |
| pack (6 cars, race pace) | high | 3.22 | 5.33 | 5.95 | 311.0 | 247 | 209 770 | 796 | 1.00 |

Race check (`race_city`, High, one lap, `--laps=1`): exit 0, no Interpolated Camera3D warning. Screenshot `evidence/screens/race_city/pack.png` shows the mirror on the wet road.

Not done in this pass:
- The mirror cull mask is not narrowed to cars, neon, signs, lamp heads, building LOD1/LOD2 and impostors. Only the road and the rain are excluded, so street furniture and small props are still mirrored. This needs layer assignment in `world/city_01/city_builder.gd` (prop MultiMeshes in `_build_props`, around line 497; building LOD meshes around line 249). Then set `PlanarReflection.excluded_layers` from `race_scene.gd`.
- High mirror resolution is still 0.33. The 0.40 target needs `race/race_config.gd` line 19 (`reflection_fraction_high`) changed to 0.40. That file is not owned in this pass.
- The every-second-frame mirror has not been checked for shimmer with motion. The stills show no obvious artifact, but that is not a stability test.
- Budget status: Low is over its 250 budget on the worst frame (253). Medium and High pass their budgets on the worst sampled frame.

No phone has been measured. These numbers come from a desktop GPU and say nothing reliable about iPhone frame rates or thermals.

### Preset table (city_presets, 300 frames each)

Draw calls are shown before and after. Budget: 350 draw calls, 450 000 primitives (city brief).

| preset | view | ms avg | p95 | p99 | fps | draw calls before -> after | primitives | video MB | 3D scale | planar | rain |
|---|---|---|---|---|---|---|---|---|---|---|---|
| low | neon_strip (grid, s=144) | 2.41 | 3.50 | 3.97 | 415.7 | 197 -> 193 | 127 966 | 659 | 1.00 | n/a (city view) | off |
| low | downtown_overpass (s=850) | 2.12 | 3.07 | 3.61 | 471.5 | 56 -> 55 | 63 668 | 659 | 1.00 | n/a | off |
| low | underpass (s=1620) | 0.85 | 0.86 | 5.44 | 1178.2 | 159 -> 157 | 42 724 | 659 | 1.00 | n/a | off |
| low | pack (6 cars, race) | 3.05 | 5.11 | 6.86 | 328.2 | 358 -> 326 | 260 316 | 748 | 1.00 | off (race path, Low) | off |
| medium | neon_strip | 1.40 | 2.01 | 5.24 | 713.2 | 199 -> 195 | 129 450 | 659 | 1.00 | n/a | on |
| medium | downtown_overpass | 1.23 | 1.32 | 5.28 | 815.9 | 58 -> 57 | 65 152 | 659 | 1.00 | n/a | on |
| medium | underpass | 0.79 | 0.85 | 1.02 | 1268.3 | 161 -> 159 | 44 208 | 659 | 1.00 | n/a | on |
| medium | pack (6 cars, race) | 3.51 | 6.42 | 8.41 | 284.8 | 360 -> 629 | 438 888 | 754 | 1.00 | on (race path) | on |
| high | neon_strip | 2.35 | 3.31 | 4.72 | 426.1 | 199 -> 195 | 130 086 | 697 | 1.00 | n/a | on |
| high | downtown_overpass | 1.86 | 3.08 | 4.64 | 538.3 | 58 -> 57 | 65 788 | 697 | 1.00 | n/a | on |
| high | underpass | 1.55 | 2.60 | 2.72 | 646.2 | 161 -> 159 | 44 844 | 697 | 1.00 | n/a | on |
| high | pack (6 cars, race) | 2.55 | 3.42 | 4.81 | 392.5 | 357 -> 633 | 455 525 | 796 | 1.00 | on (race path) | on |

Notes on the table:
- The pack row on Medium and High rose from about 358 to about 630 draw calls, and objects from about 600 to about 910. The race scene now attaches `PlanarReflection` on Medium and High (`race/race_scene.gd` `_apply_reflection`, off on Low). A mirror pass would redraw the cars, which fits the jump, but the cause is not isolated by a run with the reflection switched off. Low stays at 326 because it has no reflection.
- Before this pass the table said planar was off on every row. That was true for the city views only. `city_presets.gd` now prints and documents this (the print was a fixed string "planar=off" before).
- `scaling_3d_scale` reads 1.00 on all three presets. Low asks for 0.67 in `graphics_preset.gd`, but the value only applies once `scaling_confirmed_on_device` is true, and it is false. So Low is not rendered at 0.67 in this build.
- Rain follows `GraphicsPreset.rain_enabled` through `fx/rain.gd`: off on Low, on for Medium and High.
- Video memory is the process figure, not a city-only figure.
- The p99 values near 5 ms in the neon, downtown and underpass rows are spikes inside a 300-frame run. The cause is not confirmed (first-frame and shader work is likely). The pack rows are steady.
- The pack view is taken 1 s after GO at about 24 km/h, so the pack numbers are start-of-race, not race pace.

### Race shots (race_city, one-lap run, preset high)

Race shots show the HUD and race FX, so their counts are not directly comparable with the presets table.

| shot | draw calls before -> after | primitives | ms avg | p95 | p99 | fps | video MB |
|---|---|---|---|---|---|---|---|
| grid | 304 -> 530 | 479 373 | 2.92 | 4.19 | 5.59 | 342.9 | 791 |
| countdown_2 | 306 -> 532 | 479 377 | 2.45 | 3.22 | 6.45 | 408.6 | 795 |
| racing_10s (107 km/h, 5th) | 283 -> 481 | 506 243 | 2.76 | 3.58 | 3.71 | 362.7 | 796 |
| pack (4 rivals in view) | 277 -> 464 | 491 413 | 2.40 | 3.22 | 5.97 | 416.4 | 796 |
| drift | 183 -> 320 | 382 278 | 1.91 | 3.08 | 3.65 | 523.9 | 796 |
| racing_nitro (staged, 225.7 km/h, see notes) | not captured -> 541 | 481 173 | 2.44 | 3.04 | 5.04 | 409.2 | 796 |
| underpass | 264 -> 332 | 149 284 | 1.65 | 2.38 | 6.94 | 605.4 | 796 |
| results_1lap | 429 -> 411 | 320 052 | 2.61 | 3.21 | 6.05 | 383.7 | 798 |

Race draw calls rose on every shot except results. The likely cause is the same planar reflection on the road plus the new car fill light and tyre smoke. Not isolated.

### Budget comparison (city brief: 350 draw calls, 450 000 primitives)

| row | draw calls (vs 350) | primitives (vs 450 000) |
|---|---|---|
| preset neon_strip, low / medium / high | 193 / 195 / 195 PASS | 127 966 / 129 450 / 130 086 PASS |
| preset downtown_overpass, low / medium / high | 55 / 57 / 57 PASS | 63 668 / 65 152 / 65 788 PASS |
| preset underpass, low / medium / high | 157 / 159 / 159 PASS | 42 724 / 44 208 / 44 844 PASS |
| preset pack (6 cars), low / medium / high | 326 PASS / 629 FAIL / 633 FAIL | 260 316 PASS / 438 888 PASS / 455 525 FAIL (over by 5 525) |
| race_city grid | 530 FAIL | 479 373 PASS |
| race_city countdown_2 | 532 FAIL | 479 377 PASS |
| race_city racing_10s | 481 FAIL | 506 243 FAIL |
| race_city pack | 464 FAIL | 491 413 FAIL |
| race_city drift | 320 PASS | 382 278 PASS |
| race_city racing_nitro | 541 FAIL | 481 173 FAIL |
| race_city underpass | 332 PASS | 149 284 PASS |
| race_city results_1lap | 411 FAIL | 320 052 PASS |

Race and pack rows are over the draw-call budget after the race fixes. The budget was set for the city, so these rows are the first thing to optimise (the reflection pass is the first suspect).

### Known gaps in this table

- Low scale was fixed in the optimization pass above (0.67 on desktop). The preset table below it is the earlier pass, before that fix.
- No row has a GPU-timed number. The probe is CPU frame time.
- race_city `racing_nitro` is staged (capture only): the one-lap autopilot topped out at 177 to 138 km/h across runs and never reached 200 km/h. `race_city.gd` now sets the car's velocity to 230 km/h along the track tangent at s 200 to 240 m (the stretch where the track allows 252 km/h), then forces nitro. The shot was taken at 225.7 km/h. The car, physics and nitro are the real ones; the speed is not earned. The race is then driven on from there, so the one-lap race outcome in that run (1st, see results) is also not the autopilot's own pace.
- race_city `racing_nitro`: flames and speed lines are not clearly visible in the frame. Tyre smoke is visible at the rear wheels; the nitro bar drains. Not fixed in this pass.
- race_city 2 laps: not run. The `Capture` timeout is 120 s (`devtools/capture.gd` `timeout_s`, not set by the boot scene), and the one-lap run ended at 88 s. A two-lap race is expected to pass 120 s, but this was not measured.
- city_presets `downtown_overpass`: still faces a building block, not the guardrails. Not retaken in this pass.
- city_presets `pack` on all presets: start-of-race (see notes), not race pace.
- Results screen at one lap: CASH 1 000 and REP 100 (non-zero), player 1st. The earlier run without staging finished 6th with CASH 300 and REP 30.

## Visual quality gate — vertical slice, 2026-11-24 (round 3)

Two review stages on real captures from the capture harness (no mock-ups):
stage 1 = independent Haiku reviewer that did not build anything; stage 2 = lead (Claude) looking
at the same PNGs. Scale: 5 acceptable indie, 7 good commercial mobile, 9 top of the store.
Performance is desktop-only, so it is capped at 6 until a phone is measured.

| criterion | stage 1 | stage 2 (lead) | lead's reason, with the screenshot |
|---|---|---|---|
| vehicle geometry | 6 | 6 | credible original silhouette, strong wheels/brakes (`car_studio/`, `garage/overview.png`); greenhouse still boxy, wing plates plain |
| materials | 5 | 6 | clearcoat paint in the garage, convincing wet asphalt (`race_city/racing_10s.png`); rival paint reads near-black in the race, some facades flat |
| lighting | 6 | 7 | neon + lamp reflections on the wet road, lit tower windows, car-only fill light (`race_city/pack.png`, `city_districts/neon_strip.png`); waterfront and the 60 m establishing view still too dark |
| environment detail | 5 | 6 | Neon Strip dense with readable original signage; waterfront sparse; downtown street level plain |
| camera | 6 | 6 | stable chase framing with speed FOV (`race_city/racing_nitro.png`); no replay camera; drift shot weak |
| UI | 6 | 7 | coherent HUD, menus, garage and results (`race_city/results.png`); minimap sometimes over bright signs |
| effects | 5 | 5 | rain and reflections good; nitro flame reads as a white puff and speed lines are not visible at 180 km/h (`race_city/racing_nitro.png`) |
| performance | 5 | 6 | per-preset draw-call budgets met on the dev PC (table above); no phone measured |

Screens required by the brief: main menu, garage, car modification (garage paint/rims/upgrades),
race start, in-race camera, nitro, night atmosphere, results — captured. Car selection: one car
only (the garage shows it). **Police pursuit: not built (M3) — not evaluated.**

**Verdict: not passed for commercial quality.** The slice is complete and playable end to end
at an indie level (average 6.1 lead, 5.5 independent). Scaling content is still on hold.
Next fixes, in order: nitro flame + speed lines (effects 5), car paint readability in the race,
waterfront and establishing light, greenhouse/wing geometry.

### Round 4 — 2026-11-24 (after nitro/speed-line, paint and canopy fixes)

| criterion | stage 1 (independent, before the lead's paint and speed-line fixes) | stage 2 (lead, final captures) |
|---|---|---|
| vehicle geometry | 6 | 6 — continuous canopy and lower roof help; side glass still reads flat, small step at the rear of the greenhouse |
| materials | 6 | 6 — rivals now in distinct metallic colours (`race_city/pack.png`) |
| lighting | 6 | 7 |
| environment detail | 6 | 6 |
| camera | 5 | 6 |
| UI | 6 | 7 — speed lines reach into the HUD centre a little (`race_city/racing_nitro.png`) |
| effects | 5 | 6 — blue-white exhaust flames and speed lines now visible in the real race at 180 km/h |
| performance | 5 | 6 (desktop only) |

Verdict: **still not passed for commercial quality** (lead average 6.25). Earned evidence now covers
every vertical-slice item except police pursuit (not built). Remaining work toward 7+: car canopy
and side-glass shaping, pack-race traffic avoidance (stuck counts react chaotically to small AI
changes), speed-line mask over the HUD centre, waterfront and establishing light.

### Round 6 — 2026-11-25 (lead canopy rebuild, glass, flame, HUD scrim)

Two independent reviewers (art-director lens, technical-artist lens) looked at fresh captures
taken before the lead's last three fixes (glass border ring removed, flame colour, HUD scrim).
Note: both quoted race draw calls of 481-633 from an older table; the current per-preset table
above (Low 253 / Medium 255 / High 458 at race pace, budgets 250 / 350 / 500) supersedes them.

| criterion | art lens | tech lens | lead (final captures) |
|---|---|---|---|
| vehicle geometry | 6 | 6 | 7 — narrow greenhouse with tumblehome, one raked side window, A-pillar (`final/renders/contact_sheet.png` vs `contact_sheet_before_round5.png`, `garage/overview.png`); a few small steps remain at the windscreen corners |
| materials | 6 | 6 | 6 — clearcoat and wet road good; glass reads light grey at grazing angles in the garage (ceiling-bar fresnel) |
| lighting | 6 | 6.5 | 7 |
| environment detail | 5 | 6 | 6 — waterfront still sparse; rooftop "hexagon holes" in the 60 m view are AC units/tanks in shadow, not missing geometry, but they read badly |
| camera | 6 | 6 | 6 |
| UI | 6 | 6 | 7 — top scrim keeps the lap/time rows legible over neon (`ui_hud_mock/desktop_1920x1080.png`) |
| effects | 6 | 5.5 | 7 — nitro now a white-root, blue-to-magenta flame (`race_city/racing_nitro.png`), speed lines edge-only, rain, reflections |
| performance | 5 | 5 | 6 (desktop only) |

Verdict: **not passed** (lead average 6.5; materials, environment, camera and performance below 7;
performance cannot pass without a phone measurement). Next: environment density (waterfront,
rooftops), glass and car-paint read in the race, camera replay/cinematics, a phone build.

### Round 7 — 2026-11-25 (environment and camera)

| criterion | art lens | tech lens | lead |
|---|---|---|---|
| vehicle geometry | 6 | 6 | 7 |
| materials | 6 | 6 | 6 |
| lighting | 6 | 6 | 7 |
| environment detail | 5.5 | 5.5 | 6 — rooftop plant now reads as equipment; waterfront and downtown street level still sparse; parked cars built and tested but switched off (LOD2 hero car reads as a faceted white blob up close; needs a dedicated low-poly traffic car) |
| camera | 6 | 6 | 7 — race replay with trackside TV cameras, bumper inserts and a finish orbit (`race_replay/replay_finish_orbit.png`), grid intro ending in the chase pose without a pop (0.023 m step) |
| UI | 6 | 6 | 7 |
| effects | 6 | 6 | 7 |
| performance | 6 | 5 | 6 (desktop only) — parked-car regression found and fixed: one city-wide MultiMesh pushed Neon Strip primitives 213k -> 1.44M; per-cell culling restored 213k. Race pack High: 476 draw calls / 396k primitives (budgets 500 / 450k) |

Verdict: **not passed** (lead average 6.6). Below 7: materials, environment, performance (needs a
phone). Next: a dedicated low-poly traffic/parked car, waterfront and downtown dressing, glass/paint read.

### Round 8 — 2026-11-25 (traffic car and street dressing)

| criterion | art lens | tech lens | lead |
|---|---|---|---|
| vehicle geometry | 7 | 6 | 7 |
| materials | 6 | 6 | 6 |
| lighting | 6.5 | 6 | 7 |
| environment detail | 6 | 5 | 6 — 115 kit props placed (quay bollards, benches, bins, extra stacks and crane); parked Arden Civic sedans now read as cars along the quay; downtown sidewalks too narrow for more than 1 bus shelter; land-side stacks hidden behind the parking structures |
| camera | 6.5 | 6 | 7 |
| UI | 7 | 6 | 7 |
| effects | 6.5 | 6 | 7 |
| performance | 6 | 5 | 6 (desktop only) — race pack High 481 draw calls / 398k primitives (budgets 500 / 450k), Neon Strip unchanged at 300 / 213k |

Traffic car (lead fixes after the agent stopped): Blender 5.3 `materials.clear()` resets every
face's material index to 0 (verified with a probe), which had collapsed the whole sedan onto
M_Paint; slots are now reassigned in place (7 materials per LOD). Decimated LODs get the full
mesh's shading normals by data transfer. Remaining: shading streaks from the arch boolean near
the rear doors (visible only at LOD0, under 35 m).

Verdict: **not passed** (lead average 6.6; the art-lens reviewer now gives 7 on geometry and UI).

### Round 9 — 2026-11-25 (materials and environment)

Changes: wet facade shader (rain sheen and streaks on lower walls), car glass tint and specular,
downtown sidewalks widened (buildings pushed back to 3.3 m) with two bus shelters, land-side harbour
stacks and gantry crane moved into view, skyline card cut into procedural tower silhouettes
(`window_atlas.gdshader` `skyline_towers`), gradient night sky with a violet light-pollution glow and a
faint lit cloud deck (`world/materials/night_sky.gdshader`, replaces the flat background colour),
evidence races use the brief's candy red instead of the dev machine's saved paint.

Measurement fix: `PerfProbe` read draw calls and primitives from the last sampled frame only. The High
wet-road mirror renders every second frame, so a capture reported the cheap or the expensive frame by
parity (race pack: 294 one run, 481 the next). Counters are now the peak over the 60 sampled frames
(`draw_calls`, plus `draw_calls_min`). Earlier High race numbers in this file may be the cheap frame.

Peak numbers with the fixed probe (RTX 5060 Ti desktop, 1920x1080, not phone numbers):

| shot | preset | draw calls peak / min | primitives peak | budget |
|---|---|---|---|---|
| race_city grid | high | 486 / 281 | 483 020 | FAIL primitives (450k) |
| race_city countdown_2 | high | 488 / 283 | 483 024 | FAIL primitives |
| race_city pack | high | 497 / 284 | 409 075 | pass (3 draws spare) |
| race_city racing_10s | high | 497 / 296 | 424 398 | pass |
| race_city results | high | 646 / 386 | 422 811 | FAIL draws (500) |
| race_replay finish_orbit | high | — | 576 573 | FAIL primitives |
| race_city racing_10s | medium | 305 / 298 | 247 116 | pass (350) |
| race_city racing_10s | low | 303 / 295 | 245 632 | FAIL draws (250) |
| city_presets pack (120 frames) | low / medium / high | 280 / 283 / 484 max | — | Low FAIL, Medium and High pass |

Parked cars cost about 2 draws in the Low racing_10s view (measured with them switched off), so the
Low overrun comes from the rest of the round 7-8 world content; Low culls nothing extra today.

| criterion | art lens | tech lens | lead |
|---|---|---|---|
| vehicle geometry | 6.5 | 6 | 7 |
| materials | 6 | 6.5 | 6.5 |
| lighting | 6 | 5.5 | 6.5 — sky gradient gives silhouettes against the horizon; drift and tunnel frames still crush to black |
| environment detail | 6 | 5.5 | 6.5 — skyline reads as towers, harbour crane and stacks in view; tunnel walls bare |
| camera | 6.5 | 6.5 | 7 |
| UI | 7 | 6.5 | 7 — results panel lets the HUD show through |
| effects | 6 | 5 | 6 — rain streaks uniform, no splashes |
| performance | 4 | 4 | 5 (desktop only) — High over budget on grid, results and finish orbit; Low over 250 |

Both reviewers flagged: cars look like they hover in replay shots (no contact shadow), drift frame
almost black, rain reads as screen pinstripes, studio car shots lit by one strip light.

Verdict: **not passed** (lead average 6.4, art 6.0, tech 5.7). The drop against round 8 is mostly the
corrected performance measurement. Next: budgets (opponent LOD at the grid, results-screen draws, a
Low world-detail scale), car contact shadows, dark-frame floor, rain.

### Round 10 — 2026-11-25 (lighting and rain)

Root cause of the black tunnel and dark streets: Godot Mobile lights at most 8 omni + 8 spot per mesh
instance, and `CityLights.budget` dropped every light that pushed a 240 m road/sidewalk/structure chunk
over that. 64-68 lights were dropped, 14 of the 29 tunnel lights among them.

Changes:
- `MeshSplitter` (new): only meshes over the light budget are cut by triangle centroid into pieces
  that each see at most 8 + 8 lights (10 meshes into 21 pieces). Lights dropped 64 -> 4, all 29
  tunnel lights kept, tunnel light scale 3 -> 6. Prop MultiMeshes are "soft" volumes now (they
  never cause a drop; 120 of them see more than 8 lights and get an arbitrary 8, not checked visually).
- Downtown street lamps: the layout lit the Neon Strip only, so the downtown canyon and overpass
  (s 666-1008) had no lamp at all. The dressing pass adds cool white LED lamps there (11 placed,
  allowed on the deck sidewalks).
- Car rim light: warm directional on the car layer only, camera-relative from beyond the car, so the
  body edges catch light when the violet sky dominates the paint reflections.
- Rain rewritten: stops under cover (ray up from the camera, 0.3 s fade; no rain in the tunnel),
  splashes at the real road height (ray down), small double-ring ripples on the road, streaks vary in
  length/alpha and fade with distance (25-40 m) and near the lens (3-10 m), streak axis slants with
  the camera's speed (drops still fall straight down in the world), camera cuts reset the slant.
  3 draw calls for all rain.

Peak numbers (fixed probe, RTX 5060 Ti desktop, not phone):

| shot | preset | draw calls peak / min | primitives | budget |
|---|---|---|---|---|
| race_city pack | high | 501 / 298 | 420 880 | FAIL by 1 draw |
| race_city racing_10s | high | 501 / 301 | 430 557 | FAIL by 1 draw |
| race_city grid | high | 487 / 282 | 483 340 | FAIL primitives |
| race_city results | high | 646 / 388 | 447 458 | FAIL draws |
| race_city drift / underpass | high | 361 / 323 | 366 820 / 226 734 | pass |
| city_presets pack (120 frames) | low / high | 276 / 493 max | — | Low FAIL (250), High pass |

High race views moved from 497 to 501 (deck lamps and split pieces, within the ~±12 run-to-run spread
the lighting agent measured). Budgets are the next round.

| criterion | art lens | tech lens | lead |
|---|---|---|---|
| vehicle geometry | 5.5 | 6 | 7 |
| materials | 6 | 5.5 | 6.5 |
| lighting | 6.5 | 5.5 | 6.5 — tunnel road lit, deck and canyon lamps, rim on the car; studio shots still one hard bar, waterfront foreground crushed |
| environment detail | 5 | 6 | 6.5 |
| camera | 6.5 | 6 | 7 |
| UI | 5.5 | 6 | 6.5 — neon signs sit behind the top-right timers; results panel half empty |
| effects | 6 | 5 | 6.5 — rain stops under cover, ripples, depth falloff; no tyre smoke on the drift |
| performance | 5 | 5 | 5 (desktop only) |

Verdict: **not passed** (lead 6.4, art 5.75, tech 5.6). Haiku reviewer scores move by up to 1.5 on
criteria that did not change (environment, UI), so single-round deltas are noise; both now name the
rain and puddle rings as convincing in the waterfront and finish-orbit shots.

### Round 11 — 2026-11-26 (budgets, plus audio, career, showroom, drift FX, car mesh)

Breakdown first (`devtools/scenarios/draw_breakdown.gd`, `docs/perf/DRAW_BREAKDOWN.md`): the High
mirror pass cost ~194 draws, the HUD 52, rivals 70 (main pass), signs 60, FirstRow LOD2 buildings
20-32 draws for <1k primitives; lights cost no draws. Cuts: HUD and results batched into one canvas
item each (52 -> 17, 32 -> 7); FirstRow far LODs as MultiMeshes; the mirror draws cars one LOD lower
(LOD1 stand-in), skips small props/dressing/parked cars, far clip 80 m; results screen turns the
mirror and HUD off; rival LOD0 to 10 m (player keeps LOD0); Low: rivals LOD1 at 8 m, LOD2 at 25 m.

Peak numbers after the cuts (RTX 5060 Ti desktop, 1920x1080, fixed probe; not phone numbers):

| view | preset | draws (before) | draws now | primitives now | budget |
|---|---|---|---|---|---|
| race_city grid | high | 487 | 377 | 373 426 | pass (was 483k, FAIL) |
| race_city pack | high | 501 | 405 | 421 626 | pass |
| race_city racing_10s | high | 501 | 428 | 434 658 | pass |
| race_city results | high | 646 | 280 | 290 270 | pass |
| race_city drift / underpass / nitro | high | 361 / 323 / 483 | 275 / 204 / 353 | 322k / 191k / 332k | pass |
| race_city racing_10s | medium | 305 | 260 | 258 862 | pass (350) |
| race_city racing_10s | low | 303 | 249 | 235 537 | pass (250, 1 spare) |
| city_presets pack (120 frames) | low / medium / high | 276 / 283 / 493 | 225 / 239 / 422 | — | pass |
| race_replay grid_intro_mid | high | 517 | 422 | 421 776 | pass |
| race_replay finish_orbit | high | 437 | 392 | 468 572 | FAIL primitives (450k) |

Same round, other tracks merged: procedural audio (25 original sounds, engine/tyres/nitro/UI/music),
career ladder (6 events, stars, unlocks), showroom lighting for the garage, drift smoke + skid marks,
car mesh (straight window edges, arch liners), app icon and boot splash, Windows export.

## Time of day (day, sunset, night), tod_tracks scenario

Machine: RTX 5060 Ti desktop, Vulkan Mobile renderer, 1920x1061, 10 s after GO, 5 rivals. draw_calls and primitives are peaks.
Raw JSON per shot: evidence/screens/tod_tracks/<track>_<tod>[_preset].json.

| Track | Hour | High draws / prims | Medium | Low |
|---|---|---|---|---|
| City 01 | day | 311 / 375k | 311 / 376k | 248 / 236k |
| City 01 | sunset | 319 / 352k | 319 / 351k | 244 / 236k |
| City 01 | night | 404 / 401k | | 245 / 233k |
| Maslak | day | 227 / 313k | 227 / 313k | 201 / 241k |
| Maslak | sunset | 226 / 305k | 223 / 299k | 209 / 264k |
| Maslak | night | 356 / 403k | | 203 / 268k |
| Bogaz | day | 260 / 262k | 260 / 257k | 237 / 220k |
| Bogaz | sunset | 267 / 265k | 264 / 253k | 263 / 239k |
| Bogaz | night | 390 / 328k | | 266 / 244k |

All inside High 500 / 450k and Medium 350. Low budget is 250 draws: Bogaz is over at sunset (263) but Bogaz night Low was
already 266 with the same lamps, so this is not new; City 01 Low day is at 248.

## Reference target (owner's Ortakoy night key art) — lead decomposition, 2026-11-26

The reference is key-art quality (offline or AI render), not a phone frame; the car in it is a real production
car and is not reproduced. Layers, and what each needs in a real-time Mobile-renderer scene:

| layer | what makes it work in the reference | our real-time equivalent |
|---|---|---|
| car geometry | wide low coupe, deep rear diffuser, tall wing, round quad tail lamps, readable plate | own cars; needs widebody, diffuser, wing, plate, wheel/brake detail |
| car paint | dark metallic with clearcoat, wet beads, long specular streaks from street lamps | flake + clearcoat (in), rain bead normal layer (todo), probe/analytic reflections |
| glass, carbon | dark glass with sky/lamp reflections, carbon weave on the wing | glass fresnel (partly), carbon material (todo) |
| tyres, rims | spray plumes, dark wet rubber | wheel spray (running), contact shadow (in) |
| lamps | saturated red rings with bloom, headlight cones on the wet road | emissive + glow; headlight cones exist |
| wet asphalt | mirror-like with broken reflections, puddles, long vertical light streaks | planar mirror (High), puddles, GGX streaks; needs more warm sources to reflect |
| rain, spray | visible streaks, mist behind cars, drops on the lens | rain rewrite (in), spray + lens drops (running) |
| street lighting | warm sodium lamps in a regular rhythm, lit shop fronts, cafe glow | lamp grid exists; needs warmer, denser practicals and lit terraces (running) |
| architecture | recognisable Ortakoy: floodlit mosque, waterfront houses, cafes, trees | mosque (running), yali/rows (in), trees (in), terraces (running) |
| sea | dark water carrying the bridge colours as long reflections | wave shader (in), fake reflection quads under the bridge (running) |
| bridge | red-lit towers, blue-white necklace lights, deck lights | 3D bridge (running) |
| sky | full moon in broken cloud | moon + cloud night sky (running) |
| camera | low close chase, slight wide angle, motion blur at the frame edge | chase camera (in), PostFx radial blur + grade + vignette (in) |
| HUD | position + leaderboard with gaps, progress strip with skyline, round minimap, tachometer, nitro | HUD restyle (running) |
| grade | cool night with warm practicals, deep blacks kept, controlled bloom | PostFx grade per hour (in), glow tuning (todo) |

## Ortakoy benchmark (one car, first 100 m of the coast) — 2026-11-26

Scenario `ortakoy_benchmark` (`game/devtools/scenarios/ortakoy_benchmark.gd`): start grid to the mosque on the Bogaz
track, by day, sunset (blue hour) and night. Views: hero (low chase), car34, street, mosque (all without HUD) and
gameplay (HUD on, 3 s after GO). Shots and perf JSON in `evidence/screens/ortakoy_benchmark/`. The day shots are the
honest ones: nothing hides the geometry. Desktop numbers (RTX 5060 Ti), not iPhone numbers.

Method change (owner, 2026-11-26): stop building hero assets from crude procedural meshes; use licence-checked
ready-made models where they exist. First result: four CC BY 4.0 cars from vinish.dev (original designs, no makes),
turnarounds in `assets_src/third_party/vinish_cars/renders/`, being integrated as Kestrel Vanta and Arden Havoc.

### Gate score, lead, from the benchmark captures against the owner's Ortakoy reference (no fake points)
| criterion | max | before (8d5b787) | now (c191d50) | why |
|---|---:|---:|---:|---|
| car geometry | 15 | 7 | 7 | still the procedural Sable in these shots; the licensed car is not merged yet |
| car materials | 15 | 7 | 9 | crisp clearcoat highlights, Turkish-layout plate, tail lights bloom, underglow; no rain beads |
| Istanbul architecture | 20 | 5 | 11 | mosque with relief, drum, turrets, fluted minarets; 3D bridge, far shore, ferry; houses are still flat in daylight |
| lighting | 15 | 7 | 10 | warm lamps against a cool sky, moon and cloud, blue-hour preset, day contrast fixed; no AO or GI on Mobile |
| asphalt and reflections | 15 | 9 | 11 | planar mirror shows mosque, lamps and cars; photo-based asphalt; no puddle break-up |
| camera and effects | 10 | 5 | 7 | lower, closer chase camera, tyre spray, lens drops, speed blur kept off the skyline |
| HUD | 10 | 5 | 8 | reference layout with live data (leaderboard gaps, lap strip, round minimap, tachometer, nitro) |
| total | 100 | 45 | 63 | target 90 is not reached |

Open, in order: licensed cars in the race, house facades with depth, crowd figures (flat cards were removed as toy-like),
rain beads on paint, puddle break-up on the road.

### Gate score update, lead, b4cbbf3 (evening of 2026-11-26)
| criterion | max | c191d50 | b4cbbf3 | why |
|---|---:|---:|---:|---|
| car geometry | 15 | 7 | 12 | licensed models: panel gaps, interior, wheels, wing; LOD1 loses calipers and plate |
| car materials | 15 | 9 | 11 | paint keeps colour under lamps, per-car plates; no rain beads, amber lamps do not glow |
| Istanbul architecture | 20 | 11 | 13 | sandstone mosque with AO; houses have casings and shutters but simple fronts and roofs |
| lighting | 15 | 10 | 12 | baked AO, day sun and fill retuned, floodlit mosque; no GI |
| asphalt and reflections | 15 | 11 | 12 | rubber and oil on the road, mirror keeps lamps and mosque |
| camera and effects | 10 | 7 | 8 | spray, lens drops, underglow; trees are still dark cards |
| HUD | 10 | 8 | 8 | unchanged |
| total | 100 | 63 | 76 | target 90 is not reached |

### Gate score update, lead, morning build (night of 2026-11-26)
| criterion | max | b4cbbf3 | now | why |
|---|---:|---:|---:|---|
| car geometry | 15 | 12 | 12 | unchanged |
| car materials | 15 | 11 | 12 | rain beads on wet paint; amber lamps still do not glow |
| Istanbul architecture | 20 | 13 | 15 | mosque pass 3; licensed shop row with Turkish signs, but generic two-storey fronts, not Ottoman |
| lighting | 15 | 12 | 13 | lit shop glass and pavement pools at night; shop fronts in flat shade by day |
| asphalt and reflections | 15 | 12 | 12 | unchanged |
| camera and effects | 10 | 8 | 9 | 3D spectators, licensed trees; figures are faceless and idle |
| HUD | 10 | 8 | 8 | unchanged |
| total | 100 | 76 | 81 | target 90 is not reached |

Benchmark peaks after the merge: 422 draw calls, 421256 primitives (budget 500 / 450000), desktop RTX 5060 Ti.
The four independent Haiku reviews of the overnight parts did not approve them as final; their open findings are in PROGRESS.md.

## Mobile pass, 2026-11-29 (dev PC, Windows 11, RTX 5060 Ti; none of this is an iPhone number)

Scenarios: `draw_breakdown --track=bogaz --moments=grid,pack` (Medium, Low), `hitch_probe --length=30`, `garage`.
Other GPU jobs ran on the machine at the same time, so only counts are reported, no frame times.

| view | preset | draws | primitives | player car | 5 rivals |
|---|---|---:|---:|---|---|
| Bosphorus grid | Medium | 298 | 283304 | not at LOD0 in this camera | 63 draws, 127255 prims |
| Bosphorus pack (10 s after GO) | Medium | 312 | 350318 | 21 draws, 114078 prims | 63 draws, 86665 prims |
| Bosphorus grid | Low | 241 | 212735 | - | 47 draws, 64586 prims |
| Bosphorus pack | Low | 258 | 281873 | 18 draws, 89097 prims | 49 draws, 50444 prims |

- Cars in a race are inside the 20-draw target: the player costs 17 LOD0 draws (18 to 21 with FX and the mirror copy),
  a rival 10 to 13. The "39 objects per car" FAIL in docs/design/CAR_VALIDATION_2026-11-28.md is the studio and
  garage count, where the key light's shadow pass and the floor mirror draw LOD0 again.
- Changed: a car with `force_lod0` (garage, menu) casts its shadow from a shadows-only copy of LOD1
  (`CarLod.add_shadow_proxy`, the race's LOD2 proxy moved into CarLod). Garage overview 234 draws / 369878 prims ->
  232 / 267434; wheel close-up 230 / 418456 -> 228 / 291312. No visible change in the before/after frames
  (210 and 1364 pixels differ by more than 30 of 765, on shadow edges). The menu is unchanged at 113 / 219410.
- Not changed, measured: the garage floor mirror still draws LOD0 (about 22 draws and one LOD0 of triangles); HUD 33 to
  34 draws; road and start grid 68 to 82 draws; parked cars 14 to 19 draws and 41568 to 47872 prims.
- Start hitches: 23 draw-time pipeline compiles in the 30 s after GO (10 in the first 5 s, 9 in the next 10 s, 4 after),
  the same count in three runs. Drawing every car LOD and mirror copy on the grid did not move the count, and
  neither did stopping the planar mirror (`--no-mirror`), so the compiles are not car LODs and not the mirror pass:
  they are meshes of the track entering view for the first time. No warm-up was added, because the cause is not
  attributed to a material yet. 16 more happen during the countdown, 53 to 56 while the scene loads.
- Textures: `import_etc2_astc` is on. 109 textures are VRAM-compressed; 390 are imported lossless, and 115 of those
  are 1024x1024 or larger (photo fronts day and night, garage photos, crowd atlas): about 825 MB as RGBA8 with mipmaps
  if all were loaded at once. A race frame on this PC reports 890 MB of video memory. Moving the photo textures to
  VRAM compression is the largest memory step left for a 4 GB iPhone; it changes how the facades look up close and was
  not done here.


## Authoritative budget table (lane perf round 3, 2026-12-01; commit 6c8881e6 plus the warm-up change; dev PC only, not an iPhone number)

Machine: Windows 11, NVIDIA RTX 5060 Ti 8 GB, Godot 4.7.2, Forward Mobile, 1920x1080 window (viewport 1920x1061), `--audio-driver Dummy`,
other jobs sharing the PC. Method: `capture_boot.tscn -- --capture=tod_tracks --preset=high|low` (all 4 tracks x 3 hours in one run, real race
scene, autopilot player, 5 rivals, mixed catalog cars, shot 10 s after GO, chase camera). Raw: `evidence/perf_r3/tod_high.log.txt`,
`tod_low.log.txt` (stdout of the two runs, COUNTS lines; `.txt` because `*.log` is git-ignored), `evidence/perf_r3/*.json` (per-shot perf block), `evidence/screens/r3_perf/table.json`.
Frames looked at: `evidence/screens/r3_perf/bogaz_night.png` (High) and `galata_night_low.png` (Low), both valid races.

Two different counters exist and the numbers in older notes mix them:

- **COUNTS (the budget figure)**: the `tod_tracks: COUNTS` stdout line. Main viewport only (`viewport_get_render_info`, type VISIBLE),
  **one frame** read 2 frames after the settle. Budgets (High 500 draws / 450k primitives, Low 250 draws) are defined on it.
- **perf JSON**: the `perf` block of `<track>_<hour>.json`, from `PerfProbe`: `RENDERING_INFO_TOTAL_*`, i.e. all viewports and passes
  (shadow maps, the wet-road mirror camera), **peak over 60 frames**. The High mirror renders every second frame, so the peak is the
  mirror frame. This is why a reviewer saw Bogaz 618k and Galata 551k primitives on High and Low Bogaz at 257 to 263 draws: they read
  the JSON peak, which is always higher than COUNTS (High night primitives +31 % to +48 % on Galata and Bogaz, Low draws +20 to +30 %).

| track | hour | High COUNTS draws / prims | High JSON peak draws / prims | Low COUNTS draws / prims | Low JSON peak draws / prims |
|---|---|---|---|---|---|
| city | day | 238 / 296k | 375 / 374k | 183 / 221k | 223 / 242k |
| city | sunset | 247 / 294k | 396 / 371k | 182 / 220k | 219 / 239k |
| city | night | 251 / 297k | 423 / 434k | 183 / 217k | 223 / 239k |
| maslak | day | 177 / 253k | 292 / 299k | 157 / 188k | 198 / 215k |
| maslak | sunset | 186 / 251k | 309 / 304k | 155 / 186k | 196 / 212k |
| maslak | night | 190 / 254k | 323 / 352k | 157 / 187k | 198 / 213k |
| bogaz | day | 250 / 418k | 339 / 466k | 212 / 304k | 259 / 334k |
| bogaz | sunset | 266 / 418k | 358 / 467k | 211 / 299k | 258 / 333k |
| bogaz | night | 268 / 417k | 396 / 619k | 213 / 300k | 263 / 334k |
| galata | day | 272 / 418k | 382 / 458k | 201 / 320k | 238 / 336k |
| galata | sunset | 283 / 417k | 409 / 467k | 199 / 318k | 236 / 334k |
| galata | night | 286 / 419k | 445 / 549k | 201 / 319k | 238 / 334k |

On COUNTS the maxima are High 286 draws (Galata night) / 419.6k primitives (Galata night) and Low 213 draws (Bogaz night): every cell is
inside High 500 / 450k and Low 250, matching the lead's run at 0e4b854e (282 / 423k, 213). On the JSON peak the budget would read
differently: High primitives exceed 450k on Bogaz (467k to 619k) and Galata (458k to 549k), and Low draws exceed 250 on Bogaz (258 to
263). Whether the budget should be defined on the TOTAL peak (it includes the mirror and shadow passes the GPU really pays for) is a
decision for the lead (**open, not decided in this lane**: if the TOTAL peak defines the budget, Bogaz and Galata need a High primitive cut or a cheaper mirror there); both are listed so no reviewer has to guess. Not measured here: `--phone` (code read: it only switches the HUD
layout through `MSTheme.set_phone`, the 3D load is unchanged) and `--facade` (a separate close camera shot that prints no COUNTS line).
Single-frame COUNTS vary by a few draws between runs (rivals' positions); the three hours of one track differ by that and by lamps.

## Race-start pipeline compiles (lane agent/hitches, 2026-11-30; dev PC only, not an iPhone number)

Details and method: docs/design/HITCHES.md. Counter: pipeline SPECIALIZATION compiles in the 30 s after GO, real race, autopilot.

| track, user-data folder | baseline | with pre-race warm-up |
|---|---|---|
| Bogaz night, shared | 861 to 868 (4 runs) | 337, 354, 340 |
| City 01 night, shared | 770, 771 | 289 |
| Bogaz night, fresh folder | 477 | 95, 186 |

- Cause (A/B): the Mobile renderer compiles a pipeline per omni, spot and reflection probe count (each clamps at 2) of a mesh.
  The moving car lights are the biggest source (862 to 305 with them off), the 37 probes second (to 516), street lamps third.
  Particles, fade, light shadows: no effect.
- Fix: `RaceWarmup` flies the route in the main viewport behind a black card with a ghost rig (car meshes and the player's lamps
  in six light states). Target of 95 % fewer was not met (60 to 62 % in the shared-folder runs). Countdown starts 1.4 to 1.6 s
  later on Bogaz. Not measured on a phone, where the one-view-per-frame warm-up would be slower.

## Lane gpu-perf (2026-11-30): fewer car lights, perf modes, leak fix

Desktop only (Windows 11, RTX 5060 Ti, shared with other jobs). Full tables and caveats: docs/design/HITCHES.md.

- Compiles in the 30 s after GO (Bogaz night, cold cache): 478 without warm-up and old lights; 339 with the merged lights alone;
  about 150 with the warm-up (4 runs: 153, 144, 150, 154) against a 176 mean with the old lights. That is -69 %, not the -95 % target.
- Frame time 30 s after GO (1080p, 60 cap): spikes over 33 ms ranged 0 to 9 per run with either light rig; p99 31 to 33 ms in noisy
  runs, 17.8 ms in the one quiet run. Spikes do not line up with compiles. No before/after difference can be shown on this PC.
- Memory: the car mesh caches leaked 7.6 MB per race (216 to 271 MB over 8 races); now bounded (203 to 229 MB over 12 races).
- Perf modes: the 60 cap holds a 16.7 ms average at 4K with smoothed dynamic resolution; the 30 cap holds a 33.3 ms average but with
  uneven pacing (p95 47 ms) on this desktop.

## Warm-up coverage experiment (lane warmup, round 2, desktop only)

Details: docs/design/HITCHES.md, raw runs `evidence/warmup_cov/`. Compiles in the 30 s after GO, cold cache, 3 runs per cell:
Bogaz 134 mean with today's warm-up, 125 with a lane and class survey (12 extra views); City 162 against 141. The survey adds
0.6 to 0.8 s to the warm-up (budget was 0.5 s), and a dense 4x route pass that costs 3.5 s extra only reaches 128 and 123, so it
is not shipped (off by default). Frame time 30 s after GO: p95 about 30 ms, p99 31 to 33 ms, 4 to 18 frames over 33 ms per run in
every setup (pacing noise on a shared PC). The residual is mostly not route coverage; see the open question in HITCHES.md.

## Render-pass perf lane q85/perf, 2026-12-02 (dev PC: NVIDIA GeForce RTX 5060 Ti, Windows 11, Godot 4.7.2 Mobile; NOT an iPhone number)

Before: gpu_verify `20261202_001304` on `f2bfbd97`. After: gpu_verify `evidence/gpu_verify/20261202_041112` (chase view, every
track, day and night, High and Low) and 3 car_launch runs per launch cell, on `443dd9ca` (code identical to the head of this
lane). Budgets unchanged: Low 230k primitives / 230 draws, High 450k / 500 (all passes, PerfProbe peak).

Where the cost was (draw_breakdown knob and group rows, Bogaz night 10 s after GO):
- High: the 650 m+ far shore (BogazShore, 93k primitives) was drawn whole a second time by the 60 m wet-road mirror;
  the whole mirror pass was 157k. Galata night: mirror 130k of the 180k night extra.
- Mesh LOD knob: race viewport `mesh_lod_threshold` 2 px saved 37k (High), 4 px saved 34k (Low); mirror viewport 8 px 25k.
- Race start (car_launch attribution): three rivals at 13-37 m still on LOD1 on High (28-35k each); Low rivals on LOD2
  drew their four wheels as four draws each.
- Low Bogaz: parked cars 37.7k (50k at the start), mostly LOD0 cars; far-shore tree crowns 24k.
- Barcelona "grid" 1.13M / 776k was a measurement artefact: the frame was the black pre-race warm-up card (route
  fly-through). The scenario now waits for the warm-up; the real grid view is 281k (Eixample High), 153k (Low), 305k / 151k (Garraf).

Changes: FarShore on the props layer (the mirror skips it); `GraphicsPreset.race_mesh_lod_threshold` (Low 4, Medium/High 2;
menus and garage keep 1); mirror `mesh_lod_threshold` 8 on High; LOD2 wheels batched (CarWheelBatch); High rival LOD2 from
20 m (was 35); Low parked cars hard-switch, LOD0 to 14 m, LOD1 to 45 m; far-shore crowns without zero-area pole
triangles (Low 2 rings). Low single-active LOD rule kept (test_car_lod_single passes).

Chase view 10 s after GO, over-budget cells before (primitives / draws):
| cell | before | after | verdict |
|---|---|---|---|
| bogaz day low | 313 231 / 260 | 240 143 / 240 | FAIL (open) |
| bogaz night low | 309 392 / 267 | 240 495 / 246 | FAIL (open) |
| taksim day low | 175 580 / 256 | 148 175 / 240 | FAIL (open, draws) |
| taksim night low | 172 858 / 255 | 145 453 / 239 | FAIL (open, draws) |
| bogaz day high | 458 565 / 340 | 386 207 / 321 | PASS |
| bogaz night high | 599 063 / 396 | 408 191 / 365 | PASS |
| galata night high | 554 174 / 438 | 428 889 / 434 | PASS |
| dolapdere night high p99 | 192.6 ms | 4.755 ms | no hitch in this run |
Every other chase cell stays PASS (full table in the GPU_VERIFY.md above).

Race start peak, all passes (car_launch night, 5 rivals; after = worst of 3 runs, the 3 runs agree within 1.3 %):
| cell | before (1 run) | after (worst of 3) | verdict |
|---|---|---|---|
| city high | 509 464 / 304 | 392 113 / 305 | PASS |
| maslak high | 476 774 / 251 | 361 204 / 235 | PASS |
| dolapdere high | 466 536 / 359 | 400 966 / 355 | PASS |
| galata high | 601 936 / 241 | 462 689 / 251 | FAIL (open) |
| yildirim high | 521 943 / 200 | 494 555 / 214 | FAIL (open) |
| bogaz high | 735 129 / 353 | 521 538 / 345 | FAIL (open) |
| city low | 222 581 / 246 | 187 784 / 220 | PASS |
| galata low | 238 959 / 171 | 198 408 / 189 | PASS |
| dolapdere low | 189 927 / 285 | 169 082 / 268 | FAIL (open, draws) |
| taksim low | 192 762 / 271 | 170 405 / 248 | FAIL (open, draws) |
| bogaz low | 353 860 / 306 | 281 806 / 288 | FAIL (open) |

Barcelona: Montjuic line50 High p99 283.8 ms did not repeat (1.58 ms). Eixample grid High p99 342 ms: the first frames
after the warm-up card (warm-up held to its 4 s guard on the long route); open.
Hitch probe Dolapdere High night (`evidence/perf_q85/hitch_dolapdere_high_night.json`): one 541 ms frame at GO + 6.2 s
with 2 specialisation compiles and no node or resource load in that frame; one run only, cause not proven; open.

Looked at: before/after/diff sheets `evidence/perf_q85/ab_*.jpg` (Bogaz day/night High and Low, Galata night, Taksim Low,
Dolapdere night, City Low, Eixample grid) and both contact sheets of 20261202_041112: far shore, parked cars, rivals and
the hero car read the same; differences are frame timing and rain. The Taksim black road patch and white blob are in the
baseline too (not from this lane).


## City defect lane fq/city-defects, 2026-12-02 (dev PC: NVIDIA GeForce RTX 5060 Ti, Windows 11, Godot 4.7.2 Mobile; NOT an iPhone number)

Before `evidence/gpu_verify/20261202_083917` (branch base), after `20261202_090324` and `20261202_095647` (Bogaz). Chase view 10 s after GO, primitives / draws:

| cell | before | after | verdict |
|---|---|---|---|
| bogaz day low | 230 886 / 246 | 230 886 / 242 | FAIL (open, as base) |
| bogaz night low | 231 304 / 250 | 243 095 / 244 | FAIL (open, as base; frame variance) |
| taksim day low | 154 762 / 240 | 153 562 / 234 | FAIL (open, draws) |
| taksim night low | 152 130 / 236 | 150 930 / 233 | FAIL (open, draws) |
| nisantasi day / night low | 137 930 / 163, 136 503 / 163 | 136 426 / 163, 136 503 / 162 | PASS |
| bogaz day / night high | 383 605 / 324, 412 718 / 367 | 378 749 / 320, 413 685 / 366 | PASS |
| taksim day / night high | 314 796 / 374, 297 542 / 412 | 303 380 / 377, 293 528 / 414 | PASS |
| nisantasi day / night high | 290 661 / 268, 300 622 / 345 | 291 726 / 268, 301 358 / 352 | PASS |

Dolapdere, Yildirim and every Barcelona gameplay/street frame PASS before and after. Looked at: before/after sheets of Bogaz day and night,
Taksim day/night, Nisantasi day/night, Yildirim day (facade crop), Dolapdere day/night, Garraf and Eixample gameplay.

## Perf lane fx/perf, 2026-12-03 (dev PC: NVIDIA GeForce RTX 5060 Ti, Windows 11, Godot 4.7.2 Mobile; NOT an iPhone number)

Base: PR #14 head `ad6a026c`, its GPU run `evidence/gpu_verify/20261203_191912` (before). After: gpu_verify
`20261203_213032` (High: Bogaz, Galata, Yildirim, Taksim day), `20261203_220507` (Low, all 8 tracks), `20261203_221347`
(High: Taksim, City, Maslak, Dolapdere, Nisantasi), `20261203_222145` (Taksim and Bogaz, Low and High, 2 launch runs each,
final code). All budget passes on the phone detail profile (`--phone-profile`). Attribution: draw_breakdown at the launch
peak moment (`--at=<peak s> --mix`) and car_launch per-car rows, kept in `evidence/perf_fx/`.

Where the cost was (draw_breakdown, before):
- Bogaz Low launch: road pieces 125 draws (sidewalk 68, structure 25, road 22): the light splitter's pieces, most of them
  250-700 m ahead where every city light has faded; rivals 48 draws; player 68.7k primitives (LOD0, 29 % of the budget);
  HUD 10.2k primitives / 13 draws (counted by the gate; not this lane).
- Taksim Low launch: road 104 draws, SecondRow 36 draws (back-row impostor cells).
- High launches: rivals 129-259k (Yildirim: a rival 2.9 m from the camera on LOD0 and three on LOD1), player 97k, the
  road mirror 70-110k (a rival within 6 m was mirrored from LOD1), Bogaz far shore 84k (crowns 43.7k), Bogaz parked
  cars 41.6k at 1.56 s and 56.4k at 3.27 s, a 22 m grid rival drawing LOD1 and LOD2 together in the 2 m dither band.

Changes (all measured; parts of origin/fq/perf-wip that were taken are marked wip):
- MeshSplitter far HLOD: a split mesh keeps its whole mesh as a far LOD past the light fade end + 20 m + half its
  diagonal; the pieces draw only nearer (visibility_parent). Far source left out of the light budget volumes.
- MeshSplitter neighbour merge (wip): neighbours whose joint box is still under the light limit become one piece.
- Phone profile, Medium/High rivals: script LOD switching with hard switches (as on Low), mirror copies from LOD2 (near)
  and LOD3 (far) instead of LOD1/LOD2 (`CarLod.mirror_lod3`); road mirror far clip 50 m (desktop profile keeps 60).
- Low rivals: LOD3 from 28 m (was 140 m); LOD3 wheels batched like LOD0-2.
- Parked cars: phone Medium/High LOD ends 25/70/150 m (was 35/90/150, desktop unchanged); Low 14/40/120 (wip).
- Bogaz far shore: High/Medium crowns a 5-sided 15-triangle dome (35 before); far house walls without the buried bottom face.
- Taksim: back-row impostors per asset (no 300 m cells) and 300 m ground cells (wip). The wip's 90 m sign cells were
  tried and reverted: the ECZANE/SEFA sign next to the start camera disappeared (cell centre range).
- Tried and dropped (no measured gain): rival mesh_lod_bias 0.5 on phone High (0.8k in the main view), StreetFronts
  Low hard switch and 18 m LOD0 end (Bogaz Low launch 243 131 with and without).

Launch peaks (car_launch, night, 5 rivals, worst run; primitives / draws):
| cell | before (PR #14) | after | verdict |
|---|---|---|---|
| bogaz low | 254 063 / 285 | 243 131 / 224 | FAIL (primitives, open) |
| taksim low | 172 933 / 279 | 173 097 / 224 | PASS |
| bogaz high | 518 261 / 341 | 441 978 / 258 | PASS |
| galata high | 463 360 / 263 | 403 368 / 254 | PASS |
| yildirim high | 468 585 / 200 | 427 243 / 205 | PASS |
| taksim high | 373 751 / 341 | 335 328 / 286 | PASS |
| city / maslak / dolapdere / nisantasi high | 389 / 358 / 343 / 360k | 332 / 302 / 289 / 303k | PASS |
| city / maslak / galata / yildirim / dolapdere / nisantasi low | 183 / 173 / 192 / 169 / 146 / 149k | 176 / 166 / 187 / 167 / 142 / 141k | PASS |

Chase view 10 s after GO: Galata night High 470 992 / 423 -> 390 941 / 414 (PASS, was the one failing chase cell);
Bogaz night Low 209 210 / 228 -> 202 279 / 217; Bogaz night High 412 376 / 350 -> 368 851 / 344; every chase cell PASS.

Vehicle LOD gain (car_launch CAR_ATTR, per car, all passes): High player LOD0 88.7k; High rival LOD1 29-35k, LOD2
6.7-8.5k; Low player LOD0 68.2k; Low rival LOD2 1.2-3.7k -> LOD3 0.4-1.7k. test_car_lod_single PASS (gate in every run).

Bogaz Low launch (open): 243k at GO + 0.95-3.3 s, draws fine. What is left at 3.27 s: player 68.7k, road 28.3k,
far shore 25.7k, landmarks 21.7k, StreetFronts 21k, parked cars 17.7k, rivals 15.4k, bridge/mosque 13.1k, HUD 10.3k.
Main viewport mesh LOD threshold 6 would save 3.5k only. Not cut: the player car and the landmarks.

Frame times and hitches: Dolapdere High night hitch_probe (GO + 12 s, `evidence/perf_fx/hitch_dolapdere_high_night.json`):
no frame over 57 ms, 2 specialisation compiles at GO + 6.26 s with no spike; the earlier 541 ms frame did not repeat
(the probe's own per-frame scan costs about 38 ms of process time, so it hides small hitches). Eixample night grid High:
254k / 236 draws, p99 3.4 ms (no first-frame hitch in this run).

Environment finding: from about 21:30 every Taksim High night run (tod_tracks and car_launch) segfaulted at load in
this worktree, PR #14's own game tree included. With APPDATA pointed at an empty folder (own user data: shader and
pipeline caches) it ran; the shared `Godot/app_userdata/Midnight Syndicate` cache is the suspect (not deleted: other
lanes use it). The isolated runs start with default settings (HUD in English).

Looked at: before/after crops in `evidence/perf_fx/cmp_*.jpg` (Bogaz day/night High far shore, Bogaz/Taksim night Low,
Taksim night High, Yildirim night High) and the gpu_verify before/after sheets: far shore, road ends, reflections and
rivals read the same; differences are race timing (rival positions) and, in the isolated runs, slightly darker facades.

## Bogaz Low launch (fx/bogaz-low, 2026-12-03)

Machine as above (RTX 5060 Ti desktop, phone detail profile; not iPhone numbers). car_launch night, 5 rivals, 2 runs,
private APPDATA (copy of golden_raw/appdata) for before and after. Before: gpu_verify `20261203_234628`; after:
`20261203_235158`.

| cell | before | after | verdict |
|---|---|---|---|
| bogaz low launch, run 1 | 243 128 / 223 | 228 736 / 198 | PASS |
| bogaz low launch, run 2 | 243 194 / 224 | 228 736 / 198 | PASS |
| bogaz low chase day | 201 912 / 213 | 191 883 / 209 | PASS |
| bogaz low chase night | 202 328 / 217 | 192 371 / 214 | PASS |

draw_breakdown at GO + 3.27 s (`--mix`): FarShore 25 682 -> 16 160 (the back half behind z -200 is out of the start
camera's view and now culled; at the start the grid is at z -245..-285 driving +z), HUD 10 282 -> 5 382 (minimap
outline 551 one-pixel chords -> 3 px minimum; rpm arc 72 chords per sweep). Unchanged: player 68.7k, landmarks 21.7k
(the mosque is 50-90 m ahead of the grid, LOD0 is right there), StreetFronts 21k, parked cars 17.7k, rivals 15.4k.
The peak moved from GO + 3.3 s to GO + 1.56 s. Frames before/after: evidence/perf_fx/cmp_bogaz_low_start_night.jpg,
cmp_bogaz_low_start_hud.png, gpu_verify before_after_bogaz_{day,night}_low.jpg: same picture.

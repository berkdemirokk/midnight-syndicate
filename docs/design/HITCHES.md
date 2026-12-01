# Post-GO pipeline compiles (lane agent/hitches)

Machine: Windows 11 dev PC, NVIDIA RTX 5060 Ti 8 GB, Godot 4.7.2, Forward Mobile, rendered 1920x1080. Not a phone.
Other agents' Godot jobs shared the GPU during these runs, so frame times are not reported, only compile counters.
Earlier investigation (docs/perf/START_HITCH.md) found no frame spike it could tie to a compile on this PC. The counters
still matter: on a device with a cold pipeline cache every compile is a hitch candidate.

## What compiles, and why (measured)

Counter: `RenderingServer.get_rendering_info(RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION)`, read every frame by
`devtools/scenarios/compile_attrib.gd` (a real race: Bogaz, 8 cars, night, autopilot; City 01 the same). Window = 0 to
30 s after GO. Every run below used a fresh, empty user-data folder (cold pipeline cache), killed after the window.

The Mobile renderer builds a separate pipeline for every material and mesh format per light state. A micro test
(`devtools/scenarios/spec_probe.gd`: one box, lights added one by one) shows what the state is: each of the omni light
count, the spot light count and the reflection probe count adds a pipeline at 1 and at 2 and nothing at 3 or more
(SPEC counter 1, 2 with the sun, 3 and 4 with one and two omni lights, still 4 with five; 5 and 6 for one and two spots;
8 and 10 for one and two probes, still 10 with three). So a mesh has up to 27 pipelines (0..2 omni x 0..2 spot x 0..2
probes), and it meets a new one whenever a light or probe comes into reach of it. In a race the player's two headlights,
the underglow, the nitro lights and the car fill light move along the road, and 159 street lamps and 37 reflection
probes sit around it. That is the source of the compiles after GO.

A/B on Bogaz (baseline, one light group switched off at the countdown; count = compiles 0..30 s after GO):

| switched off | after GO | note |
|---|---:|---|
| nothing (baseline) | 862, 868, 861 | three runs |
| every non-directional light | 321 | |
| car lights only (headlights, underglow, nitro, 15 hidden) | 305 | biggest source |
| reflection probes only | 516 | second source |
| street lamps only | 1044 | worse: hiding them at the countdown is itself a state change |
| particles (smoke, sparks, nitro FX) | 853 | no effect |
| distance fade (visibility range fade) | 843 | no effect |
| light shadows | 866 | no effect (none of these lights cast shadows) |

Top three sources: (1) the car lights, the only lights that move: player headlights, underglow, nitro and the car fill
light change the omni and spot class of every mesh they pass; (2) the 37 reflection probes (probe class per mesh);
(3) the 159 street lamps (omni class per mesh, static, but a moving car meets every combination in turn). Material
duplicates per car, CarBadge decals, the wheel batch skin, MultiMesh tyres, LOD3 and fog do not show up as a source:
the pipeline is keyed by shader, not by Material instance, and removing them was not needed to explain the count.

## Fix: pre-race warm-up in the main viewport (`game/render/race_warmup.gd`)

`RaceScene._build_race` starts `RaceWarmup` after the grid is built (not in headless runs). Behind a black card and with
the grid timer held, the main camera flies the route, one view per frame, with a "ghost rig" riding along: copies of every
distinct car mesh and of the player's lamps, switched through six light states (player with and without nitro, no lamps,
a nitro rival, one headlight, one headlight plus two omni lights). Lamp ranges are doubled in the ghost: only the count of
lights on a mesh matters, so a longer reach covers more meshes per view. Every pipeline the race is likely to ask for is
compiled before the countdown. Frame cap and vsync are lifted during the warm-up (one view per frame) and restored.
The time is credited against the 1.5 s grid beat (at most 1.0 s), so the countdown starts about 1.2 s later, not 3 s.
A guard stops the warm-up after 4 s on a slow device (it then simply warms less).

Why the main viewport: the same fly-through in SubViewports (8 in parallel, then 1) compiled clearly fewer of the pipelines
the race later asked for (603 to 699 left after GO with 8 views and 647 with 1 view, against 301 to 454 in the main viewport). The SubViewport
pipelines are evidently not the ones the main window draws with. The cost is that the warm-up is serial, one view per
frame; on a phone with a 60 Hz lock that is about 0.017 s per view, so about 6 s for the 220 views of a 2.2 km route:
**not measured on a phone, and likely too long as it stands** (see Not done).

## Results (Bogaz and City 01, cold pipeline cache, compiles 0..30 s after GO)

| track, user-data folder | runs | baseline (`--nowarm`) | with warm-up | change |
|---|---|---|---|---|
| Bogaz, shared folder (the harness default; the 851 in the task came from this setup) | 4 base, 3 warm | 861, 867, 862, 868 | 337, 354, 340 | -60 to -61 % |
| City 01, shared folder | 2 base, 1 warm | 770, 771 | 289 | -62 % |
| Bogaz, fresh empty folder (cold pipeline cache) | 1 base, 2 warm | 477 | 95, 186 | -61 % and -80 % |

Countdown start (time from adding the race scene to the first countdown tick, from the same runs): baseline 1.98 s (Bogaz),
1.7 to 2.2 s (City); with the warm-up 3.3 to 3.6 s (Bogaz), 2.7 s (City). Growth about +1.4 to +1.6 s on Bogaz, about +0.5 to
+1.0 s on City. Compiles before GO rise from about 430 to about 1550 (Bogaz): the work moved into the warm-up.
Compiles in the first 5 s after GO: 119 to 130 (baseline) against 46 to 51 (warm-up). One earlier shared-folder run, right after
a clean exit had saved the disk pipeline cache, counted only 43 after GO: with a hot disk cache the counter mostly sees
cache misses, so the numbers above are only comparable inside one cache state. The shared and fresh folders differ
(861 against 477 baseline) for a reason that was not found.

Visual check: `evidence/hitches/racing_10s_base.jpg` against `racing_10s_warm.jpg` (Bogaz, night, 10 s after GO, High). Both
read by eye: same road, wet reflections, lamps, car, HUD. The frames differ by 0.02 s of race time (HUD clock 00:10.00 and
00:09.98), so rain streaks and the rival position differ. No visual change from the warm-up itself.
Tests: `--only=test_race_warmup` passes (4 tests, in `game/tests/test_race_warmup.gd`).

## Not done / honest limits

- The target "95 % fewer compiles after GO" is not met. Best verified result is a 60 to 62 % cut (80 % in one cold-folder run), not 95 %. A hot-cache run reached 95 % (43 left) but that state is not the one the target was measured in.
- Residual compiles come mostly from car meshes meeting a light class the ghost rig did not produce (the rig sits on the
  route centre line and the classes depend on exact lane, yaw and which rival is near), and from rival nitro FX.
- Loading time grows by about 1.4 to 1.6 s on Bogaz (measured), about 0.5 to 1.0 s on City. The 2 s limit holds on this PC; on a phone the serial, frame-locked warm-up would
  cost more. A parallel variant needs the SubViewport pipelines to match the main window's, which they do not today.
- Cold-cache first launch on a device was never measured on a phone. Warm pipeline cache (second launch) was not the
  subject: in one run a populated disk cache showed 43 compiles with the warm-up and the counter then mostly counts
  cache misses.
- `spec_probe.gd`, `compile_attrib.gd` (options `--off=lights|lamps|carlights|probes|fx|fade|shadows`, `--nowarm`, `--classify`,
  `--stepm=`, `--states=`, `--nocars`, `--guard=`, `--keepvsync`) are the measurement tools; none ships in the game.

## Lane gpu-perf: fewer moving lights, perf modes, leak check (desktop numbers only)

Machine: Windows 11 dev PC, RTX 5060 Ti 8 GB, Godot 4.7.2, Forward Mobile, 1920x1080, Bogaz night, 8 cars, autopilot, fresh empty
user-data folder (cold pipeline cache), `devtools/scenarios/compile_attrib.gd`. Other lanes shared the GPU and CPU during every run.
Not a phone.

Raw evidence is committed in `evidence/gpu_perf/`: `ca_{old,new}_{nowarm,warm_1..4}.json` (compile attribution, the compile count is
`frames[-1][2] - spec_at_go`; re-derived from these files: 478, 339, warm-up old 150/194/178/182, warm-up new 153/144/150/154),
`ca_p60_*` and `ca_q30_*` (perf-mode runs), `soak_sim_new.json` and `leak_probe_12_cycles.txt` (12 races after the cache fix).
Left out for size: the 13 MB `ca_q30_fixed.json` (a per-frame dump; its summary `ca_q30_fixed2.json` is kept) and the per-material
class dump `ca_cls_new.json`.

### Light changes (what moves, what was removed)
- Player headlights: two SpotLight3D became one centred spot (`Headlights.merged`, same total energy, cone x1.25). Removes the
  "2 spots" pipeline classes on every mesh the beam touches.
- Rival NitroFlame: no OmniLight (`NitroFlame.with_light`, set false by CarFx for pool-lamp rivals). The player keeps its nitro
  light. Rivals already had no spots (lamp pools).
- Warm-up: the light states follow the player's real spot count (`states_for(..., spot_count)`), so the ghost rig no longer
  switches a second spot.
- A/B switch: `compile_attrib --oldlights` restores the old rig (two spots, rival nitro lights).

### Compiles in the 30 s after GO (same folder state, same track)
| setup | runs | after GO | change |
|---|---|---|---|
| old lights, no warm-up | 1 | 478 | baseline |
| new lights, no warm-up | 1 | 339 | -29 % |
| old lights, warm-up | 4 | 150, 194, 178, 182 (mean 176) | -63 % |
| new lights, warm-up | 4 | 153, 144, 150, 154 (mean 150) | -69 % |

The -95 % target is **not met**: best is -69 % against the cold no-warm-up baseline (about 150 left). The remainder is
deterministic (33, 7, 24, 53, 21, 15 compiles per 5 s window, identical in both runs). `--classify` shows 291 of the 392 combinations
first seen after GO are car meshes (all four LODs, mirror copies, wheel batch, glow pools) under (omni, spot, probe) classes the
ghost rig does not produce, mostly the probe dimension (probes 0 vs 2) and omni 1 vs 2, which depend on the exact lane and
position.

### Frame-time telemetry, 30 s after GO (1080p, warm-up on, cap 60)
| setup | run | frames | p95 ms | p99 ms | max ms | over 33 ms | over 50 ms |
|---|---|---:|---:|---:|---:|---:|---:|
| old lights | 1 | 1796 | 29.8 | 31.3 | 51.5 | 6 | 2 |
| old lights | 2 | 1782 | 30.3 | 32.6 | 113.0 | 9 | 5 |
| old lights | 3 | 1800 | 30.1 | 31.4 | 50.9 | 2 | 1 |
| old lights | 4 | 1801 | 17.4 | 17.8 | 32.2 | 0 | 0 |
| new lights | 1 | 1791 | 30.0 | 31.1 | 79.6 | 7 | 6 |
| new lights | 2 | 1792 | 30.0 | 31.5 | 65.1 | 7 | 6 |
| new lights | 3 | 1801 | 29.8 | 31.3 | 32.3 | 0 | 0 |
| new lights | 4 | 1802 | 30.0 | 31.3 | 53.8 | 2 | 1 |

No-warm-up runs: 13 (old) and 11 (new) frames over 33 ms, none over 50 ms. Reading: the spikes are **not tied to compiles**
(in new-lights run 1, 5 of 7 spike frames had no compile at all and 2 had a single one; the 13 spikes of the old no-warm-up run: 11 with none, 2 with one) and the count varies from 0 to 9
between identical runs, so this PC cannot show a difference between old and new lights or with and without warm-up. The p95 of
about 30 ms is the 60 FPS cap's frame pacing (a bimodal 9-12 / 15-20 ms pattern; one quiet run shows p95 17.4) while other lanes were
using the machine, not a compile effect. Frame-time proof of a compile hitch would need a quiet machine or a device with a cold
cache; neither was available.

### Headlight look, merged spot against two spots (rendered, looked at)
`devtools/scenarios/headlight_ab.gd` (dark test road, stand-in block, real `Headlights` node, merged against
`Headlights.diag_two_spots`) and `gameplay_reel.gd --twospots` (real Bogaz night race, chase camera). Images in
`evidence/screens/headlight_ab/`.
- From above (`headlight_ab_*_high.png`): both beams reach the same distance and have the same brightness at the bumper. The merged
  footprint is about 25 percent wider (roughly 560 px against 450 px at its widest, the cone multiplier) and is one smooth teardrop;
  the two-spot rig is two overlapping lobes with a notch at the front. It is not flatter or hotter, just wider and rounder.
- Race frame (`race_bogaz_*_chase.png`, the two frames are a fraction of a second apart so the cars differ): on the wet Bogaz road
  the beam is dominated by the lamp-post reflections and the underglow, and no difference in lane coverage or shading can be seen.
- Low test view (`headlight_ab_*_low.png`) is almost black in both variants, so it says nothing either way.
- Verdict: kept the single spot. Not measured: a side by side with oncoming traffic or a tight corner at night.

### Memory over repeated races (headless, `devtools/soak.gd` sim and the new `leak_probe.gd`)
- Before: static memory +7.6 MB per 6-car race, monotonic (216 to 271 MB over 8 races, +99 objects); nodes and orphans flat.
- Bisect with `leak_probe.gd`: track scene alone 0.02 MB per build and free; 0 rivals 1.3 MB; 5 rivals 7.6 MB; 0.05 MB with the two
  caches cleared after each cycle. Cause: `CarWheelBatch._cache` and `CarDrawMerge._cache` key by mesh instance id and pin the
  source meshes; every race reloads the models, so entries never hit again (24 entries per race).
- Fix: both caches clear at 96 entries (`CACHE_MAX`). 12 races now sawtooth between 203 and 229 MB instead of climbing.
  Not verified: video memory (headless has none) and a 16-minute rendered soak.

### Perf modes and dynamic resolution
- `Settings.set_perf_mode("performance" | "quality")` maps onto the existing 60 / 30 FPS cap (nothing new is saved).
- Dynamic resolution now reacts to the measured GPU / CPU render time (`Settings.pressure_ms`, smoothed over 0.5 s) instead of the raw
  frame delta. Under a frame cap the delta never drops below the cap interval, so the old controller could step the scale down but
  never back up. Thresholds scale with the cap (30 FPS doubles them). It still runs only on a preset confirmed on a device
  (`scaling_confirmed_on_device`), so it is off in shipping builds until an iPhone measurement says otherwise; the desktop
  runs below simulate the confirmation.

### Perf mode runs (desktop, 3840x2160, Bogaz night, 30 s after GO, other lanes on the GPU)
| mode | dynamic resolution | scale (min..max, changes) | avg ms | p50 | p95 | p99 | max | over 33 ms |
|---|---|---|---:|---:|---:|---:|---:|---:|
| performance (60 cap), Medium | off | 0.85 fixed | 16.7 | 16.6 | 21.2 | 30.3 | 33.2 | 0 |
| performance (60 cap), High | on, before smoothing | 0.90..1.00, 9 changes | 16.7 | 16.7 | 19.6 | 31.1 | 53.2 | 11 |
| performance (60 cap), High | on, smoothed | 0.95..1.00, 3 changes | 16.8 | 16.7 | 17.3 | 17.7 | 94.3 | 9 (8 over 50) |
| quality (30 cap), Medium | off | 0.85 fixed | 33.3 | 31.4 | 47.1 | 48.8 | 66.6 | 135 of 902 |
| quality (30 cap), High | on, smoothed | 1.00, no change | 33.3 | 31.4 | 46.6 | 48.8 | 50.2 | 140 of 901 |

Reading, without over-claiming: the 60 FPS mode holds 16.7 ms on average at 4K and the smoothed scale controller settles (3 changes in
30 s against 9 before). The 8 frames over 50 ms in that run are unexplained (the run compiled 306 pipelines after GO, twice the
Medium runs, and the GPU was shared). The 30 FPS mode **does not give even pacing on this desktop**: the average is 33.3 ms
but frames alternate short and long (p50 31.4, p95 47 ms) because Godot's `max_fps` limiter sleeps without display sync here. That
is a desktop-window result; on iOS the display link paces a 30 FPS cap, which was not measured. So "stable 30" is not demonstrated
on this PC. No iPhone number is claimed anywhere in this section.

## Round 2 (lane city-layout): overlapping reflection probes (desktop numbers only)

Machine: Windows 11 dev PC, RTX 5060 Ti 8 GB, Godot 4.7.2, Forward Mobile, 1920x1080, night, 8 cars, autopilot, warm-up on, a fresh empty
user-data folder per run (cold pipeline cache), `devtools/scenarios/compile_attrib.gd`, compiles 0 to 30 s after GO. Other lanes shared the GPU
(and two of my own runs overlapped for a moment). Not a phone.

What the remaining ~150 compiles were: car meshes meeting an (omni, spot, probe) class the ghost rig did not produce, mostly the probe dimension.
The class clamps at 2 probes (spec_probe: 0, 1, 2). The 37 probes were 60 m boxes on a 60 m step, so a car-sized mesh on the road touched ONE
probe for about 90 percent of the lap and TWO only near a seam (plan view on the racing line, City 01: class 1 for 90.2 percent, class 2 for 9.7,
74 class changes per lap). The car and every static prop kept moving between probe class 1 and class 2.

Fix (`city_builder.gd` `probe_length_scale` 2.0 and `probe_width_scale` 1.6, applied at load on every track; the 37 probe centres and the count do not
move): the boxes overlap, so a car on the road touches two probes nearly everywhere. City 01: class 2 for about 90 percent of the lap, 26 class changes
per lap instead of 74 (what is left: hairpins, ramps and the tunnel, where a straight box cannot follow the road). Bogaz, Maslak and Galata (plan view,
height ignored): 99 percent at class 2, 4 changes per lap against 74, 76 and 50. Test: `test_city_wharf_yard::test_probes_overlap_so_a_car_sees_two`.
A/B switch: `-- --oldprobes` on the command line restores the 1x boxes (read by the builder, `compile_attrib.gd` is unchanged).

| track (night, High) | setup | runs, compiles 0 to 30 s after GO | mean | pipelines compiled before GO |
|---|---|---|---:|---:|
| Bogaz | old probes | 139, 146, 138 | 141 | 1000 to 1053 |
| Bogaz | overlapping probes | 96, 94, 94 | 95 | 769 to 790 |
| City 01 | old probes | 159, 157 | 158 | 1247, 1260 |
| City 01 | overlapping probes | 94, 92 | 93 | 1063, 1064 |

Bogaz -33 percent and City 01 -41 percent after GO, on top of the round 1 warm-up (about 150 left). Against the cold no-warm-up Bogaz baseline of 478 the
Bogaz number is about -80 percent; the 95 percent target is NOT met. About 23 percent fewer pipelines are also compiled during the warm-up itself.
Raw files: `evidence/r2_layout_hitches/{bogaz,city}/ca_{old,new}_*.json`. No frame time claim: this PC never tied a spike to a compile.

Look check, reflections: the boxes keep box projection and the capture centres, they are only longer and wider (120 x 34 m against 60 x 21 m), so a
reflected lamp or facade is projected onto a wall further away. Frames `evidence/screens/r2_layout/before` against `after` (same scenario and time):
see CITY_TOD_AUDIT.md revision 6 for the judgement.
## Round 2, lane warmup: more warm-up coverage (measured, no shippable gain)

Goal: the ~150 compiles left after GO (car meshes under light classes the ghost rig does not reach) cut further with at most
+0.5 s of warm-up. Same machine and method as above (Windows 11, RTX 5060 Ti, Godot 4.7.2, 1920x1080, Forward Mobile, a fresh
empty `APPDATA` per run = cold pipeline cache, `compile_attrib`, 30 s after GO, other lanes used the machine). Not a phone.
Raw per-run JSON (with the new `compiles_after_go`, `frame_stats` and `warmup` fields): `evidence/warmup_cov/` (`r1_*` baseline and
first survey, `r2_dense_*`, `r3_*`, `r4_*` final survey; `classify/` the two `--classify` runs).

What was built (`RaceWarmup`, off by default, `compile_attrib --extra` turns it on): a class survey. Before the warm-up it walks the
route every 8 m in three lanes (-3.5, 0, +3.5 m), computes for a car placed there which (omni, spot, probe) class its big meshes
and its small parts fall in (street omni and spot lamps and the 37 probes, counts clamped at 2), packs that into a pattern, drops
the patterns the regular centre-line pass already produces and adds the most frequent of the rest as extra views (route offset
plus lane offset), each under all six light states. 19 to 22 ms of planning on Bogaz, 26 to 30 ms on City.
Unit test: `test_plan_extra_finds_classes_off_the_centre_line`.

Compiles in the 30 s after GO (cold cache, count = `compiles_after_go`):

| setup | Bogaz runs | mean | City runs | mean | warm-up elapsed |
|---|---|---:|---|---:|---:|
| baseline, today's warm-up (`--noextra`) | 135, 129, 138 | 134 | 163, 161, 161 | 162 | 1.9 to 2.3 s |
| survey v1 (omni+probe, 5 points, 14 views) | 131, 135, 129 | 132 | 142, 148, 141 | 144 | 2.1 to 2.8 s |
| survey v2 (+spots, 6 points, 12 views) | 147, 140, 136 | 141 | 134, 146, 137 | 139 | 2.6 to 2.9 s |
| survey v3, final (+spots, 2 points, 12 views) | 125, 125, 126 | 125 | 144, 138, 141 | 141 | 2.6 to 2.8 s |
| dense: base route every 15 m instead of 60 m (888 jobs) | 128 | 128 | 123 | 123 | 5.6 s |

Reading: even 4x the views (dense) removes only 5 % (Bogaz) and 24 % (City) of the residual and costs 3.5 s, so the residual is
mostly **not** a matter of visiting more positions. The survey is -7 % on Bogaz and -13 % on City for +0.6 to 0.8 s: over the
+0.5 s budget and too small, so it ships off (`extra_enabled = false`); nothing changes in the game. The patterns also do not fit
the view budget: with six points 105 distinct patterns were missed on Bogaz (175 on City), with two points 19 (45).
(The baseline and dense rows were measured with the survey code absent or disabled; v1 ran with 5 points, the CarFx lamps and
spots were not yet in the survey. The 0.6 to 0.8 s includes the compile work that moved into the warm-up.)

What the `--classify` runs say (`evidence/warmup_cov/classify/`, run with a raised guard so the warm-up finished): after GO most new
(mesh, class) combinations are the real cars (LOD0 to LOD3, mirror copies, wheel batch, lamp pools, contact shadow). On Bogaz 65 of
them are in class (2 omni, 0 spot, 2 probes), a class the ghost rig never produced in any view; the rest are classes the ghost did
produce but for other meshes. On City the missing classes involve the street-lamp spot count (the City lamps are spot lights; the
first survey ignored them, v2 and v3 include them). Open question for the next round: the warm-up rig's own lamps sit inside its
own meshes (doubled reach and cone), the real player's body is outside its own headlight cone, and rivals meet the player's lamps from
outside; the six states may be missing "own spot does not reach own body" and "rival under player's spot and underglow". Not tested.

### Frame-time telemetry (30 s after GO, same runs; `frame_stats` in each JSON)

| setup | track | runs | p95 ms | p99 ms | frames over 33 ms per run | over 50 ms per run |
|---|---|---|---|---|---|---|
| baseline | Bogaz | 3 | 30.2 to 30.5 | 31.4 to 32.2 | 6, 5, 10 | 2, 2, 0 |
| baseline | City | 3 | 30.3 to 30.7 | 32.0 to 33.0 | 18, 10, 10 | 3, 4, 6 |
| survey v3 | Bogaz | 3 | 30.2 to 30.5 | 31.4 to 32.8 | 4, 6, 18 | 2, 3, 2 |
| survey v3 | City | 3 | 30.3 to 30.5 | 31.9 to 32.4 | 10, 8, 12 | 5, 5, 3 |

Same reading as in the gpu-perf lane: p95 of about 30 ms is the 60 FPS cap's pacing on this PC with other jobs running, spikes per
run vary from 4 to 18 between identical runs, and no setup differs from another beyond that noise. This desktop cannot show a
compile hitch in frame time; it needs a cold-cache device.

## Round 3 (lane perf, 2026-12-01, desktop only, not an iPhone number)

Machine: Windows 11, RTX 5060 Ti 8 GB, Godot 4.7.2, Forward Mobile, 1920x1080. Raw files: `evidence/perf_r3/` (`before_*`, `after_*`,
`twice_*`, `bis_*` are `compile_attrib` JSONs). Every run: fresh empty user-data folder (cold pipeline cache) unless noted, night,
8 cars, autopilot, compiles in the 30 s after GO (`compiles_after_go`). Another job (a career bot) shared the PC.

### The user:// error in the exported build (not a code bug)

`final_build/win_smoke.log` shows `Can't create shader cache folder ... user://`. Reproduced: the message appears only when `APPDATA`
is **unset** (Godot cannot build `%APPDATA%\Godot\app_userdata\Midnight Syndicate`). With an empty `APPDATA` folder, with a
non-existent one, and with one that has `Godot\` but no `app_userdata\`, the export (`godot --main-pack StreetEmpire.exe`) creates the
whole path itself (`logs/`, `shader_cache/` with about 30 renderer shader folders, `vulkan/`, `settings.cfg`) and logs no error.
(The stdout of these reproduction runs was not kept; the statements above are observations of the lane, not files in the repo.)
Windows always sets `APPDATA`, so a real install gets a working `user://` and cache. The error is raised in the renderer constructor,
before any autoload runs, so an autoload fix could not help; nothing was changed in code for this. Two runs on one folder left 110 and
111 files, 124 MB, in the user dir.

Second launch on the same folder (Bogaz night): `compiles_after_go` 100 then 99, but the countdown starts at 2.1 s instead of 3.4 s.
The counter counts compile calls; a populated cache makes each call cheap, so a second launch is about 1.3 s faster without compiling
fewer pipelines by this counter. The earlier "43 after GO" hot-cache figure was not reproduced.

### Warm-up hypothesis: a second ghost set ahead of the rig

The rig's lamps sit inside its own meshes and the real player's body is behind its own headlight, so the rig never showed a mesh under
"one spot plus the underglow" (a rival ahead of the player). `RaceWarmup` now adds a second copy of the ghost car meshes
`AHEAD_M = 5 m` in front of the rig (inside the cone and inside the 2x underglow reach). `--noahead` in `compile_attrib` turns it off.

| track (night, cold cache) | before (3 runs) | after (3 runs) | warm-up elapsed before / after | countdown start before / after |
|---|---|---|---|---|
| Bogaz | 100, 98, 100 (mean 99.3) | 99, 99, 100 (mean 99.3) | 2.12 s / 2.29 s (+0.17) | 3.26 s / 3.39 s |
| City 01 | 91, 93, 92 (mean 92.0) | 84, 86, 88 (mean 86.0) | 2.22 s / 2.32 s (+0.10) | 3.01 s / 3.12 s |

Reading: Bogaz unchanged, City -7 %. Time cost +0.1 to +0.2 s (limit +0.5 s). The -95 % target is **not met**; the hypothesis
explains at most a few percent.

Same-commit cold re-measure (lead, after the lane; this commit, Bogaz night, fresh empty `APPDATA` per run, 3 runs per cell,
`evidence/perf_r3/cold_bogaz_{nowarm,warm}_N.json`): no warm-up 225, 225, 225; warm-up 100, 99, 100. That is **-56 %** after GO
for the warm-up today, not -79 % (the old 478 baseline was measured at an older commit with older lights and probes, which have
since cut the no-warm-up count by themselves). Countdown starts 3.4 to 3.5 s with the warm-up against 2.0 s without. A same-session `--noahead` run on Bogaz gave 100.

One bisect (Bogaz, a group switched off at the countdown): fx 95, fade 95, car lights off 59, probes off 175, street lamps off 211.
The last two rise because switching them changes every light class at once, so they are not attributions. With the car lamps off 59
of the 100 remain, so over half of the residual is not car-lamp driven. Compiles trickle in over the whole 30 s (70 events on Bogaz)
and many line up with a rival's car LOD changing (the `events` signature in the JSONs): LOD meshes meeting a light class, not a
missing route position. Next lead: LOD2 and LOD3 meshes and mirror copies placed in the ghost rig at rival distances.

A first "after" batch ran with a typed-array error in the rig builder (the rig had no lamps: 154 to 181 compiles, 437 before GO). It was
discarded and re-run after the fix; `test_race_warmup` now has two tests: `test_rig_has_a_second_ghost_set_ahead` (set count and offset) and
`test_rig_duplicates_lamps_with_kind_and_scaled_reach` (a real player node, one omni and one spot: 2 ghost sets plus 2 lamp copies, `warm_kind`
meta, reach scaled), which is the one that fails when the builder drops the lamps.

## Round 4 (lane D, 2026-12-01, desktop only, not an iPhone number)

Machine: Windows 11, RTX 5060 Ti 8 GB, Godot 4.7.2, Forward Mobile, 1920x1080, High preset, Bogaz night, 8 cars, autopilot. Same commit for every cell,
a fresh empty `APPDATA` per run (cold pipeline cache), `compile_attrib`, 30 s after GO, other jobs shared the GPU (lock folder). Raw JSON:
`evidence/perf_r4/` (`base*`, `far*`, `mirror*`). The 60 FPS cap paces at 16.7 ms here (round 2 saw 30 ms with other jobs running).

Hypothesis from round 3: the residual follows rival LOD changes meeting light classes, so ghost car sets at rival distances (and the mirror-only LOD copies) in
the warm-up rig should cover them. Built as devtools options only (`RaceWarmup.far_sets`, `--far=30,70`; `RaceWarmup.mirror_ghosts`, `--mirror`), off by default.
The rig already draws every LOD mesh (the ghost copies take all LOD0 to LOD3 meshes of the 8 cars, without visibility ranges); what the far sets add is the same
meshes under the lamps of other route positions at 12 to 140 m.

| cell | compiles after GO | mean | warm-up elapsed | countdown start | frames over 33 ms / over 50 ms per run | max frame ms |
|---|---|---:|---:|---:|---|---|
| base (today's warm-up), 3 runs | 98, 98, 100 | 98.7 | 2.27 to 2.43 s | 3.38 to 3.50 s | 2, 3, 3 / 0, 0, 1 | 36.8 to 67.4 |
| far 30 m + 70 m, 3 runs | 91, 92, 91 | 91.3 (-7.5 %) | 2.66 to 2.73 s (+0.4 s) | 3.81 to 3.85 s | 3, 1, 3 / 0, 0, 0 | 35.2 to 43.4 |
| far 12 + 45 + 100 m, 2 runs | 93, 96 | 94.5 | 2.69 to 2.95 s | 3.80 to 4.04 s | 3, 4 / 0, 0 | 45.0, 48.0 |
| far 100 + 140 m, 2 runs | 98, 92 | 95 | 2.18 to 2.66 s | 3.28 to 3.75 s | 4, 4 / 1, 0 | 52.4, 41.8 |
| mirror-only copies drawn by the rig, 2 runs | 97, 100 | 98.5 | 2.36 to 2.38 s | 3.45 s | 3, 1 / 0, 0 | 38.0, 40.6 |
| mirror copies + far 30 + 70, 2 runs | 91, 91 | 91 | 2.74 to 2.85 s | 3.81 to 4.00 s | 3, 3 / 0, 0 | 39.2, 39.8 |

Reading: the best cell removes 7 to 8 compiles of about 99 (-7.5 %; against the 225 without a warm-up that is -59 % instead of -56 %) for +0.4 s of warm-up,
inside the +0.5 s limit but not worth it: it is the same few percent as the round 3 "ahead" set, and only the 30/70 m pair does it (12/45/100 and 100/140 are within the
spread of the base). The mirror copies change nothing (they share mesh and materials with the LOD1 and LOD2 the rig already draws; the mirror camera would only matter if its
viewport had its own pipeline format, which these numbers do not show). So the residual is not a missing mesh, LOD or route position: it is combinations the rig cannot name
(the real cars' lights and probes at the moment a rival passes a lamp zone). Nothing shipped: `far_sets` is empty and `mirror_ghosts` is false by default; the game is unchanged.

Frame-time spikes (`frame_stats`, separate from the compile count): 1 to 4 frames over 33 ms and 0 to 1 over 50 ms in 30 s in every cell, p95 17.1 to 17.3 ms, p99 17.5 to 17.8 ms,
max 35 to 67 ms. No cell differs from another beyond that spread, so this desktop cannot show a compile hitch in frame time (as in rounds 1 to 3): the compile count is a counter and the
hitch it causes needs a cold-cache phone. The numbers say nothing about iPhone.

Open: about 99 compiles over 30 s remain; knowing how many are visible needs an iPhone cold-cache run. No further warm-up change is worth its time cost on this evidence.

## RC check (head 424442c9 + this fix, 2026-12-01): night Neon Wharf, desktop only, not an iPhone number

Machine: Windows 11, RTX 5060 Ti 8 GB, Godot 4.7.2, Forward Mobile, 1920x1080, High preset, City 01 (the Neon Wharf track) at night, 8 cars,
autopilot, warm-up on, a fresh empty `APPDATA` per run (cold pipeline cache), `compile_attrib --track=res://world/city_01/city_01.tscn --length=60`
(60 s after GO, so the player drives the whole port stretch: race arc length 0 to 1813 m, the yard is s 1012 to 1392 and is shown while the camera is
within 430 m of its middle). GPU lock folder held; no other Godot process was running when each batch started (other agents may have used the CPU). Raw JSON: `evidence/rc_wharf_hitch/` (the run logs stay local: `*.log` is git-ignored).
Compiles are split by the player's arc length at the moment the counter moved (`events[*][4]`): "wharf" = s 950 to 1450 (reached 34 to 48 s after GO).
The forward direction was measured; `wharf_duel` runs the same layout in reverse and was not measured.

Question: are the port's three mast `SpotLight3D` (night only, `wharf_port.gd _place_masts`) warmed? The warm-up draws the world as it is when the
camera passes; the port hid or showed itself on a 0.25 s poll, while the warm-up moves the camera one route step (60 m) per frame at about 90 views
per second, so the yard was shown about 4 steps late (and hidden 4 steps late). `race_warmup.gd _world_spots` skips hidden lights, but it only feeds the
lane survey, which is off (`extra_enabled = false`), so it does not decide what is warmed.

Fix: `WharfPort._process` checks the camera distance every frame (no 0.25 s timer), so the yard and its mast spots follow the warm-up camera view by
view. Test: `test_wharf_port::test_yard_shows_on_the_first_frame_the_camera_is_near` (fails on the old 0.25 s poll, passes now).

| cell | runs | compiles 0 to 60 s after GO | wharf s 950-1450 | before s 950 | after s 1450 | pipelines compiled before GO | warm-up elapsed | countdown start |
|---|---|---|---|---|---|---|---|---|
| old poll (head 424442c9) | 2 | 195, 195 | 31, 31 | 97, 95 | 67, 69 | 1153, 1150 | 2.39, 2.41 s | 3.16, 3.18 s |
| port not built (`--no-port`, A/B) | 2 | 194, 193 | 29, 27 | 96, 99 | 69, 67 | 1141, 1132 | 2.46, 2.17 s | 3.22, 2.97 s |
| per-frame check (this fix) | 3 | 195, 196, 194 | 30, 31, 31 | 98, 96, 96 | 67, 69, 67 | 1153, 1154, 1155 | 2.38 to 2.43 s | 3.16 to 3.22 s |

Two 45 s runs on the old poll (`base_1`, `base_2`: 119 and 123 after GO, 27 and 25 in the wharf window up to s 1297) are kept for reference.

Reading: the whole port costs 2 to 4 compiles after GO in the wharf window (31 against 27 to 29 without it) and 10 to 20 more before GO. The
per-frame check does not change either number beyond the run spread (30 to 31 in the wharf window, 1153 to 1155 before GO): the 0.25 s lag was real but
the yard was already visible for most of the warm-up views near it, so its mast-spot pipelines were already compiled. The fix is kept because it is
correct for the warm-up and costs one distance check per frame, but it is **not** a measured gain. The 2 to 4 port compiles that remain are of the same
kind as the rest (car meshes under a light class the rig does not produce). Frame times (`frame_stats`, 60 s): p95 17.0 to 17.1 ms, p99 17.5 to 17.6 ms,
8 to 9 frames over 33 ms and 2 to 5 over 50 ms per run in every cell, no cell differs from another: as in rounds 1 to 4 this desktop cannot show a
compile hitch in frame time. Nothing here says anything about an iPhone.

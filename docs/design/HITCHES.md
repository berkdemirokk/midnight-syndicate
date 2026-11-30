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

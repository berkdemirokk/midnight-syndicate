# Post-GO hitches: measurement and status (session 19 worker)

Status: NOT FIXED. Measurement tooling added, one contaminated baseline. No game behaviour changed.
Machine: Windows 11 dev PC, AMD Ryzen 5 7600, NVIDIA RTX 5060 Ti 8 GB, Godot 4.7.2, Forward Mobile. Desktop only, never phone numbers.

## What is known before this session (see docs/perf/START_HITCH.md, four attempts)

- Warm-cache runs: race start window (0 to 5 s after GO) was clean in 15 of 15 runs in attempt 2, but not in the contaminated batch of attempt 4.
- Specialisation compiles: about 120 in the grid beat, then about 10 to 20 per second after GO. No ubershader setting exists in this build.
- The 40 s spike (26 to 54 ms, 8 of 15 runs) is not explained. Lamps, rain, mirror and resource loads were ruled out or not reproduced.
- The loading-screen warm-up (game/core/pipeline_warmup.gd, called from game/ui/menus/loading_screen.gd) covers FX billboards, petals, sparks, tyre smoke, one neon material and HUD fonts. It does not cover car paint, because a built car is needed.

## Measured in this session

Probe: `game/devtools/scenarios/hitch_probe_run.gd` (existing) and the new `game/devtools/scenarios/compile_attrib_run.gd`. Both drive the real race scene: bogaz track, noctra_sable, 8 cars, night, autopilot, rendered, window 30 s after GO. Neither goes through the loading screen, so `PipelineWarmup.run` was NOT called in these runs.

| run | file (scratchpad, not in repo) | grid to GO compiles spec / surf / draw | 0 to 30 s after GO spec | per 5 s after GO (spec) |
|---|---|---|---|---|
| hitch_probe, base_warm_1 | `hitch/base_warm_1.json` | 433 / 112 / 71 | 844 (draw 24, surf 0) | 137, 140, 422 (10 to 20 s), 145 |
| compile_attrib_1 | `hitch/attrib_1.json` | not split | 851 | 116, 151, 152, 281, 107, 44 |

Validity: both runs are contaminated. About 8 to 10 other Godot processes from other sessions were running on the same GPU. Median frame was about 35 ms, with 104 to 261 frames over 25 ms per 5 s segment, so frame times and spike counts from these runs are NOT usable. The compile counters are cumulative engine counters and are the usable part. The hitch_probe run also called `_log_nearby` on almost every frame (dt over 25 ms), which adds its own cost. The process also stayed alive for several minutes after writing its JSON (quit hang, not investigated).

Attribution (compile_attrib, coarse key = material class plus shader path or resource name): 40 keys were first seen in the whole race, and none was first seen after GO. So the post-GO compiles are not from materials that appear for the first time after GO. They come from variants of materials that are already on screen. The key is too coarse to say more: unnamed StandardMaterial3D instances collapse into one key.

## Not known

- Which variant changes cause the post-GO specialisation compiles (light state, shadow pass, per-instance shader parameters are all candidates; none is tested).
- Frame-time effect of the compiles in a clean run.
- Cold-cache first-launch numbers (needs a separate APPDATA folder; not run).
- Effect of the existing loading-screen warm-up on these counts (not measured; the probe skips the loading screen).
- Any phone number.

## Next steps, in order

1. Key the attribution by instance id and material id, not by class. Log each frame's light visibility and shadow-enable state next to the compile delta, and count visible lights per frame.
2. Run on a quiet machine (no other Godot process), 3 runs each, cold and warm cache, with the loading screen on, so the existing PipelineWarmup is in the measured path.
3. Only then add a warm-up for the variants that compile late. Shape: a hidden copy of the player car (paint, LOD0 to LOD3, FX, lights on and off) rendered in PipelineWarmup's private SubViewport during loading. Accept it only if the post-GO spec count drops in 3 of 3 runs and the worst frame in 0 to 5 s drops.
4. Ubershader or pipeline settings: none proposed. `rendering/rendering_device/pipeline_cache/enable` and `rendering/shader_compiler/shader_cache/enabled` are already on in this build (checked in docs/perf/START_HITCH.md). No project.godot change is needed for the measurement above.

## Files

- `game/devtools/scenarios/compile_attrib.gd` (new, launcher) and `game/devtools/scenarios/compile_attrib_run.gd` (new, probe).
- This file (new).
- No game code, no test, no project settings, no shader changed.

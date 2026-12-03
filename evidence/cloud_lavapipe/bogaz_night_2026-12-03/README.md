# Bogaz night, bridge and far mosque lighting (2026-12-03)

Real frames from the capture harness (`zz_road_ab` scratch scenario: one race, frozen 6 s after GO, same camera),
Bogaz, night, `--preset=low`, 960x540, desktop detail profile. CPU in the cloud (Mesa llvmpipe, LLVM 20.1.2,
`GALLIVM_PERF=nopt`). The after run printed
`[CAPTURE] run preset=low profile=desktop adapter_type=cpu lighting_valid=true adapter=llvmpipe (LLVM 20.1.2, 256 bits)`;
the before run (worktree at `dd3d99ea`) used the same adapter, its older harness does not print that line.
Look only, no frame time here is a GPU or iPhone number. Bogaz High does not fit the cloud's memory (OOM at 13.5 GB),
so High is the owner's GPU step.

| file | what |
|---|---|
| `bogaz_night_low_before_after.jpg` | left = `dd3d99ea`, right = `49992635` |
| `bogaz_night_low_distance_crop.jpg` | the distance region (bridge, mosque) x2; top = before, bottom = after |

Target: the owner's reference night frame (red-lit bridge, violet cable light line, floodlit golden mosque).
Change (`game/world/landmarks/far_scenery.gd`): tower floodlight red instead of warm white, cable necklace violet and
larger (2.2 m), far mosque stone/dome/glass lifted to a floodlit gold. Verdict by picture: the tower now reads red and
the necklace reads as a violet dotted line across the strait; the mosque is lighter. Kept.

Still weak at Low/960x540: the necklace dots are small and sparse, the second tower hides behind the mosque, and the
near mosque on the shore is a flat tan mass with no floodlight falloff.

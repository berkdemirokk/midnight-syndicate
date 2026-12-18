# Shader warm-up: before/after soak analysis, 2026-12-11

Data: the lead's GPU soak runs, read only, no new run.
- before = `r7/soak/*.json`, 14:00. That is before 0ebfb9e2 "Warm-up covers LOD crossfade, skinned wheels, traffic, skids and spray".
- after = `r9/soak/*.json`, 15:13-15:18. Both runs are in the integ-r4 session scratchpad.

Machine: Windows 11 dev PC, RTX 5060 Ti 8 GB, Ryzen 5 7600, Godot 4.7.2, Mobile renderer. Low preset, night, 1.5 min per track, frame cap 60 (run/max_fps). These are desktop numbers. They are not iPhone numbers.

## Numbers (race phase)

| Track | Compiles after GO, before -> after | p95 ms | p99 ms | Frames > 33 ms | Peak static memory MB | Worst warm-up frame ms |
|---|---|---|---|---|---|---|
| Dolapdere | 12 -> 11 | 17.31 -> 26.75 | 17.67 -> 30.45 | 1 -> 0 | 1723 -> 1523 | 460 -> 1206 |
| Galata | 3 -> 4 | 17.14 -> 22.42 | 17.39 -> 29.06 | 0 -> 1 | 1246 -> 1531 | 205 -> 159 |
| Nisantasi | 25 -> 21 | 17.19 -> 27.50 | 17.41 -> 30.85 | 0 -> 0 | 1200 -> 1482 | 366 -> 491 |
| Yildirim | 16 -> 17 | 17.16 -> 17.10 | 17.40 -> 17.39 | 0 -> 0 | 1223 -> 1498 | 461 -> 434 |
| Bogaz, Maslak, Taksim | 9, 12, 12 -> no after run | | | | | |

Load time is not recorded in either data set. `soak.gd` writes no load field. Add one before the next comparison.

## Findings

1. The extended warm-up did not measurably cut the compiles after GO. The totals are 56 before and 53 after on the four tracks that have both runs. What remains is mostly single pipeline specialisations, which hold the frame for 16-24 ms (`wall_ms` of the compile events). That stays under the 33 ms line.
2. The largest post-GO batch is on Nisantasi: 12 compiles (6 draw, 6 specialisation) at race time 13.05 s in HOOD camera. A smaller one is on Yildirim: 4 compiles at 12.08 s. Neither run had a hit, a drift or nitro at that moment. The batch most likely comes from a LOD or material variant first seen at that point of the lap. The sidecar `lod_changes` field can tell which. Once found, that variant should be added to `race_warmup.gd`.
3. p95/p99 got worse in the after runs on three of four tracks: 17 ms to 22-28 ms p95, and 30 ms p99. At a 60 fps cap, a p95 of 27 ms means frames are being dropped to 30 fps in bursts. Yildirim stayed at 17 ms in the same batch.
   - It is not the warm-up. The warm-up only runs before GO, and the race-phase compiles stayed level.
   - It is not this session's headless probes. They started at 17:09, and the after runs finished by 15:18.
   - The likely cause is other load on the PC at 15:13-15:18, or a content change between 14:00 and 15:13. The per-minute data is flat at about 27 ms over the whole run, which points to steady load rather than hitches.
   - This finding is unproven until a quiet re-run of the before and after commits.
4. Static memory rose by 250-330 MB on three tracks and fell by 200 MB on Dolapdere. This is consistent with the warm-up keeping more materials and meshes resident. On a 4 GB iPhone that is a real cost and needs the device test (B2).

## What would prove an improvement

Run each district once on the before commit and once on 0ebfb9e2, back to back. Use gpu.lock. Allow no other Godot or Blender process; the janitor log shows this. Record:
- compiles after GO
- race p95/p99
- frames over 33 ms
- peak static memory
- load time

The warm-up counts as an improvement only if the compiles after GO fall and p99 does not rise. The memory rise also has to stay under the phone budget.

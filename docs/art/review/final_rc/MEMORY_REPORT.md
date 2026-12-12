# Memory report: final RC (2026-12-12)

All numbers come from the desktop dev PC (Windows 11, RTX 5060 Ti 8 GB). **None of this is an iPhone measurement**: the iPhone result is NOT RUN.

## Probe
`game/devtools/scenarios/race_mem_probe.gd` is a windowed GPU run through the locked runner. For each race it builds the real race scene (autopilot player, 5 rivals), waits for GO plus 5 s, then frees the scene and waits 60 frames. It prints video, texture, buffer and static memory, the object, resource and node counts, and the load and unload times. The process peak working set comes from the runner's watchdog.

## Before the fix (a9326ab2)
| Run | Result |
|---|---|
| Same track (City 01 day) x10 | **Plateau.** Loaded video 736–738 MB; after free 600–613 MB, back to 600 at race 7. Objects after free 2314–2591 (wheel cache cycling). Peak working set 3.74 GB. `mem_same_track_x10.txt` |
| 10 different tracks/TOD | **Build-up.** Texture after free 494 → 504 → 517 → 554 → 609 → 632 → 655 → 676 → 678 → 678 MB; video after free 602 → 794 MB; static +430 MB at Taksim. Peak working set 5.80 GB. `mem_cross_track_x10.txt` |
| Headless leak_probe (CPU side), Bogaz and City x6 | Static memory 192–206 and 207–221 MB, flat object counts: no CPU-side leak. |

**Root cause:** two static caches were never cleared after a race:
- `MaterialLibrary._shared` and `_per_building` (`game/world/materials/material_library.gd`);
- the `Greenery` photo/leaf mesh and material caches (`game/world/greenery/greenery.gd`).

They kept every visited track's materials and textures resident.

**Fix (407e987e):** both caches get a `clear_cache()`, which `RaceScene._exit_tree` calls deferred. The caches used within a race and the shared caches (wheels, traffic, cars) are untouched. Regression test: `test_track_release.gd`.

## After the fix
| Run | Result |
|---|---|
| 10 different tracks/TOD | Texture after free 416.5 → 428.7 MB (one 11 MB step at Taksim); video after free 524 → 545 MB. `mem_cross_track_x10_after.txt` |
| 8 tracks x day+night, one process each | 16 races, 0 errors; peak working set 4.47–5.52 GB per process (taksim 5.49, nisantasi 5.52). `item6_districts_daynight/runs.txt` |
| city_districts (failed twice at the 600 s timeout before) | rc=0 in 33 s, 10 shots, 0 errors |

## Remaining (documented, not fixed)
- About 416 MB of texture memory stays resident after the first race is freed. This is shared, non-track data; not investigated further.
- The resource count drifts by about +40 per race, and static memory jumped once, to 1590 MB, on race 10 of the after run. Not investigated.
- The 4.5–5.5 GB desktop working set includes the NVIDIA driver and Vulkan heaps. It says nothing about the iPhone footprint. Getting a real iOS number needs Xcode Instruments on a device: **NOT RUN**.

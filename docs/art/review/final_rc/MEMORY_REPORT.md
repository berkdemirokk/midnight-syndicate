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

**Fix (2501869e, replacing the first attempt 407e987e):** `MaterialLibrary`, `Greenery` and `RailPanels` get a `clear_cache()`. `RaceScene.release_track_caches_for()` calls it from `_load_track()` **only when a different track is built**. Same-track races, retry and day-to-night keep their materials. The first attempt cleared on race exit; that broke the time-of-day restore contract and produced a null-material engine error in `test_flow_e2e`, so it was replaced. Regression tests: `test_track_release.gd` (bogaz, city, bogaz equals bogaz alone; same-track reuse), and it fails with the clear disabled.

## After the fix
| Run | Result |
|---|---|
| 10 different tracks/TOD (final approach) | Texture after free 494, 479, 478, 521, 534, 518, 516, 528 MB: bounded to one track's set, no growth. **The runner stopped it at race 8 (rc=91, peak 6.02 GB working set)**. `mem_cross_track_x10_after.txt` |
| City, then Bogaz, x2 processes | Identical numbers both times; City freed 494.4 MB texture, same as the pre-fix baseline (cb8f92dd); start static 1565.8 MB in both builds |
| 8 tracks x day+night, one process each | 16 races, 0 errors; peak working set 4.47–5.52 GB per process (taksim 5.49, nisantasi 5.52). `item6_districts_daynight/runs.txt` |
| city_districts (failed twice at the 600 s timeout before) | rc=0 in 33 s, 10 shots, 0 errors |

## Remaining (documented, not fixed)
- **Open risk:** the process working set still reaches 6.0 GB on a long run of ten different tracks in one process on this desktop. Per-track texture memory is now bounded, so the remaining growth is outside the per-track caches (driver heaps, static memory +30 MB over seven races). One process per track stays under 5.6 GB. The iPhone budget is unknown until a device test.
- The last track's textures stay resident in the menus until a different track is built (cost of the final approach).
- About 416 MB of texture memory stays resident after the first race is freed. This is shared, non-track data; not investigated further.
- The resource count drifts by about +40 per race, and static memory jumped once, to 1590 MB, on race 10 of the after run. Not investigated.
- The 4.5–5.5 GB desktop working set includes the NVIDIA driver and Vulkan heaps. It says nothing about the iPhone footprint. Getting a real iOS number needs Xcode Instruments on a device: **NOT RUN**.

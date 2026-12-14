# Known issues: final production candidate (2026-12-14)

Work in progress during the day; the final pack completes this file. Severity as in the red team reports: P0 blocks
the release, P1 must be fixed before release, P2 can ship documented.

## Not verified (outside our reach)
- **Physical iPhone test: NOT RUN.** No device was available to the team today. No iPhone frame rate, memory or
  thermal figure exists, every measurement in this pack is from the development PC, and the App Store release stays
  blocked until a device test is done.

## Engine behaviour on desktop (not game code)
- **Shutdown warning `7 RIDs of type "Texture" were leaked.`** Every windowed run on Windows ends with it. It is
  reproduced by an empty Godot 4.7.2 Mobile project with one `ReflectionProbe` and by no other element that was
  tried (decal, sub-viewport, shadowed lights, glow): see `probes/README.md`. In the game the count is 7 after 7
  race loads and after 10 race loads alike, and the exit lists no leaked object and no resource in use. Recorded as verified
  engine-internal shutdown behaviour. Not claimed: a driver bug, or that it is harmless everywhere. The engine was
  not patched and the reflection probes stay.
- **Windows keeps Godot's driver pipeline cache in memory, and the file grew on every session** (0.4 GiB per session
  of seven loads). The cache is switched off for Windows builds only (`rendering_device/pipeline_cache/enable.windows`);
  measurements in MEMORY_REPORT.md. The iOS Metal driver never had this cache.
- **Frame-time percentiles from hidden-window runs are not valid** (Windows 11 gives a hidden process a 15.6 ms
  timer; `probes/README.md`). Percentiles in this pack come from visible, on-top windows only.
- With `--verbose`, each windowed run on this PC prints two Vulkan loader errors about Steam layer files that are
  registered on the PC but missing. PC configuration, not the game.

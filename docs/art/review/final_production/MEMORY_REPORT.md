# Memory report: final production candidate (2026-12-14)

Machine: the development PC (Windows 11, 6 cores / 12 threads, 31 GB RAM, RTX 5060 Ti 8 GB), Godot 4.7.2, Mobile
renderer on Vulkan, preset High. **None of this is an iPhone measurement. The iPhone result is NOT RUN.**

## Eight races in a row on 5be37f7d8: peak 3776 MiB (not repeated on the final code)

One process, seven districts, eight races of 62 seconds each (PERFORMANCE_REPORT.md has the places). The highest working set was 3,866,836 KB =
**3776 MiB**, below the limit of 4096 MiB but with little room. Static memory after a race was freed grew from 184 to 214 MB while new districts
were visited and stayed at 214 MB for the last three. Texture memory after a race was 480 MB at first and 492 MB at the end.

## Method of the 20-load suite

`race_mem_probe` builds the real race scene (autopilot player, rivals, traffic), waits for GO plus 5 s, frees the scene,
waits 60 frames and loads the next track, ten times in one process. Each case starts with an empty profile folder. The
window is visible and on top (a hidden window falsifies frame times on Windows 11, see `probes/README.md`). The working
set (RSS) is sampled every 250 ms from outside the process. The runner's 6 GB kill line is unchanged; no run touched it.

## Result on 60473fdeb, the code of the morning (not repeated on the final code)

| Run | loads | peak RSS MiB | samples | sampled for s | texture after free MB, first / last | static after free MB, first / last | exit code | errors in the log | texture RIDs reported at exit |
|---|---|---|---|---|---|---|---|---|---|
| same track (city, day) x10 | 10 | 1776.8 | 699 | 184 | 494.4 / 494.4 | 175.3 / 181.5 | 0 | 2 | 7 Texture |
| eight tracks, ten loads, day | 10 | 2430.2 | 762 | 199 | 494.4 / 490.0 | 176.1 / 206.9 | 0 | 2 | 7 Texture |

The two error lines in each log come from the Vulkan loader of this PC, before the game starts: the registry names two Steam
overlay layers whose files are gone (`SteamOverlayVulkanLayer64.json`, `SteamFossilizeVulkanLayer64.json`). The game itself
logged no error. The seven texture RIDs at exit are explained in `probes/README.md`.

Target from Issue #33: desktop RSS below 4096 MiB. **Met: the highest working set of the 20 loads is 2430.2 MiB.**

Resource trend (least-squares slope over the ten freed states):

| Run | texture MB per load | video MB per load | static MB per load | objects per load | resources per load |
|---|---|---|---|---|---|
| same track (city, day) x10 | +0.00 | +0.00 | +0.64 | +0.6 | +0.6 |
| eight tracks, ten loads, day | +2.24 | +2.24 | +4.03 | +5.4 | +4.4 |

The slopes do not describe a leak. On one track the freed state grows from 175.3 to 181.1 MB during the first six loads and
stays at 181.2 to 181.5 MB for the last four, with the same object count (2308). On mixed tracks it grows while new districts
are visited for the first time and stays at 206.7 to 207.4 MB once all eight have been loaded.

## The same suite earlier today, for comparison (15a390d9f, before the car, garage and city work was merged)

| Run | loads | peak RSS MiB | texture after free MB, first / last | static after free MB, first / last | slope static MB per load |
|---|---|---|---|---|---|
| same track x10 | 10 | 1816.7 | 494.4 / 494.4 | 174.8 / 181.1 | 0.63 |
| eight tracks, ten loads | 10 | 2243.1 | 494.4 / 490.0 | 175.2 / 206.5 | 4.13 |

## Why the numbers fell from 4.2-4.6 GiB to about 2 GiB today

Godot's Vulkan driver pipeline cache was loaded whole into memory at start, and its file grew on every session. Same
commit, same seven race loads on the Bosphorus, only the cache switch differs:

| Run | cache | launch | peak RSS MiB | worst p95 / p99 ms | longest frame ms | frames over 40 ms | load total s | cache file |
|---|---|---|---|---|---|---|---|---|
| off_1st | off | first | 2851.5 | 17.33 / 17.81 | 29.4 | 0 of 2107 | 104.6 | not created |
| off_2nd | off | second | 2808.5 | 17.60 / 17.84 | 24.1 | 0 of 2107 | 111.2 | not created |
| on_1st | on | first | 3855.6 | 18.11 / 19.06 | 140.4 | 3 of 2098 | 121.1 | 0 -> 360.8 MiB |
| on_2nd | on | second | 4487.0 | 18.73 / 21.86 | 292.1 | 4 of 2063 | 127.5 | 360.8 -> 745.7 MiB |

Pictures with the cache on and off are equal within run-to-run noise (mean absolute difference 0.02 to 0.55 of 255). The
cache is off for Windows builds only (15a390d9f); iOS uses Metal and never had this file. ChatGPT accepted the change and
closed the topic (directives #033 and #034).

## Not shown by these numbers

- What an iPhone needs. The desktop working set contains the driver's own heaps; a phone shares its memory with the
  system and kills an app at a limit that depends on the model. This needs Xcode Instruments on a device.
- Sessions longer than ten loads or about ten minutes of driving.
- About 490 MB of texture memory stays after a race is freed: shared data and the last track's textures, kept until a
  different track is built.

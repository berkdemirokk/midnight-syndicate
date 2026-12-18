## 13 December 2026 · Production update through 8aa02f5d

Branch production/asta3-2026-12-13 from 96e98e38. This entry supersedes earlier status below. No main or RC changes. No TestFlight upload.

Workshop camera and signs now clear seven HUD panels across three sizes. The garage suite passed 14 tests and the strict check passed. Revised Aurelion satin, Kagero trim, Lumessa shoulder across four LODs, wet shore reflections, facade brightness and nitro onset. Bounds unchanged and no inverted faces in the shoulder check. Vehicle suite 20/20, mobile 57/57, asset audit 1779/1779.

A five-minute traffic capture exposed 405 typed-array errors during warm-up. 9248ad2b classifies by source range. 69e02733 frees a temporary reflection node that leaked in the landmark test. Shore rerun 51/51 with no leaked instance. 8aa02f5d excludes static LOD slots and the warm-up camera from physics interpolation, city and warm-up 28/28. Desktop measurements cannot establish a mobile gain. See EVIDENCE_INDEX and BLOCKERS.

---

## 13 December 2026 · ASTA 3 follow-up

Base 96e98e38. Runtime changes through 85442ec7 passed CI, Blender, Career Bot and both builds. GitHub branch production/asta3-2026-12-13 now points to 23f206e5 with the warm-up capture fix. Ten day/night views verified in docs/art/review/asta3/Ortakoy.jpg. Local 500c1415 drains audio before the test and capture runners quit. Three 46-test runs passed without audio leak diagnostics. No changes to player driving or audio mixing. TestFlight disabled. The original Chrome coordination tab was unavailable at follow-up.

Desktop RTX 5060 Ti High, Vulkan Mobile, verbose logging. Five seconds after GO, 60 settle frames, 250 ms RSS samples, unchanged 6 GiB watchdog. GPU-5s.csv contains all 20 loads. The two processes started at different stages of the shutdown fix. These numbers do not establish a RAM improvement vs the previous RC.
- Mixed, eight tracks across ten loads before audio fix. Peak RSS 3693.3 MiB, 60.01 FPS, maximum race p95/p99 17.147/17.807 ms, final freed video 594.7 MiB. Exit reported 4 audio objects and 2 resources.
- City ten times during shutdown fix. Peak RSS 3235.7 MiB, 60.04 FPS, maximum race p95/p99 17.191/17.660 ms. Freed resources 433 to 439, stable across final six, video 599.6 MiB, textures 494.4 MiB.
- City then Bogaz after fix, no audio objects reported. Both long probes and this follow-up exited 0. Initial two-frame audio release alone failed. Allowing the mixer 150 ms at runner shutdown resolved the reproduced audio diagnostics.

Seven texture RIDs still reported on garage and race shutdown, absent in flat, box, sky, single-car and empty controls. Origin unresolved. Verbose Vulkan logs note missing Steam layer manifests. Physical iPhone not tested. Garage board overlaps remain diagnostic issues. Static road reflections and orange lighting, Kagero sill, Lumessa body and bright Aurelion splitter need review. No release approval.

1. Check all 23f206e5 runs before pushing 500c1415 and handoff. Verify CI, Career Bot and both builds on the new head with upload=false.
2. Isolate shared garage/race render passes and reflection textures. Repeat both 10-load tests and garage swaps on a real device.
3. Review HUD overlap and flagship geometry, run sustained driving, audio, pursuit, traffic and multilingual UI checks. Obtain Berk approval before TestFlight.

- [career-bot](https://github.com/berkdemirokk/midnight-syndicate/actions/runs/49089171449) in_progress
- [build-windows](https://github.com/berkdemirokk/midnight-syndicate/actions/runs/49089169085) in_progress
- [ci](https://github.com/berkdemirokk/midnight-syndicate/actions/runs/49089167696) in_progress
- [build-ios (manual, macOS)](https://github.com/berkdemirokk/midnight-syndicate/actions/runs/49089166842) success

<!-- prior checkpoint -->
## ASTA 3 · 2026-12-13 · production/asta3-2026-12-13

Base 96e98e38 (game matches b0a3134a). Integration 85442ec75772d0cbb75a7a62ad19d4f05ad083d2.

4ba17a7d releases wheel mesh pins, samples frame times and applies the selected finish in races. ff2248c8 adds 24 triangles per Aurelion LOD 0–2 for splitter supports. 85442ec7 adjusts the garage camera and lens, Bosphorus wet asphalt and daylight nitro. Blocked free poses 37 → 0. Local tests 37 product, 18 gap, 25 FX passed. Asset validation 1779/0.

Windows 11, RTX 5060 Ti, Vulkan Mobile High desktop, 2 s after GO per race, 60 settle frames, 250 ms working-set samples, 6 GiB guard. First GPU baseline recorded 467 → 510 resources but exited 1 (zero screenshots and shader-cache setup error). The new probe saves a final shot after sampling. Headless City x3 freed resources 458/501/538 → 424/426/428. Wheel cache grew by 14 entries per grid and now clears at scene exit.
- City x10, 431 → 437 resources, 2010.3 MiB sampled peak RSS, 60.12 fps, worst per-race p95/p99 17.376/17.579 ms.
- City, Bogaz, Maslak, Galata, Yildirim, Dolapdere, Taksim, Nisantasi, City, Bogaz. 3081.1 MiB sampled peak RSS, 60.13 fps, worst p95/p99 17.372/17.626 ms. Both runs exited 0. These are development measurements during integration, with concurrent headless tests and shorter sampling than the previous RC. No percentage RAM gain inferred.

No iPhone test. No TestFlight upload. Desktop shutdown reported 7 texture RIDs, plus 4 ObjectDB instances and 2 resources after the mixed series. City freed textures 494.4 → 506.2 MiB on revisit. Initial lens compensation failed 236 collection views. The revised solver passed the targeted sweep. Board diagnostics still list HUD overlaps. No release sign-off.

- garage_fixed — == 14 tests, 0 failed ==
- pregarage — [CAPTURE] scenario=garage_aaa shots=15 errors=0 exit=0
- postgarage — [CAPTURE] scenario=garage_aaa shots=15 errors=0 exit=0
- precoast — [CAPTURE] scenario=ortakoy_benchmark shots=5 errors=0 exit=0
- postcoast — [CAPTURE] scenario=ortakoy_benchmark shots=5 errors=0 exit=0
- reel — CityBuilder: roadside { "bollard": 687, "delineator": 24 }
- [build-windows](https://github.com/berkdemirokk/midnight-syndicate/actions/runs/49032100648) in_progress
- [ci](https://github.com/berkdemirokk/midnight-syndicate/actions/runs/49032098058) in_progress
- [blender-assets](https://github.com/berkdemirokk/midnight-syndicate/actions/runs/49032097948) in_progress
- [build-ios (manual, macOS)](https://github.com/berkdemirokk/midnight-syndicate/actions/runs/49032097643) in_progress
- [career-bot](https://github.com/berkdemirokk/midnight-syndicate/actions/runs/49032097945) in_progress

1. Repeat both 10-load runs on the integrated SHA with --hold=5 and --verbose. Check cross-track exit references and compare City on visits 1 and 9. Trace texture owners and shared menu retention before changing compression.
2. Exercise garage → race → garage and wheel swaps. Recheck HUD overlaps on modify, upgrades, paint and rims. Review the three flagships on device, especially Kagero sill and Lumessa shoulder and rear lamps. Rebuild Aurelion from Blender and compare against the edited GLBs.
3. Complete driving, sound, collision, traffic and pursuit review, sustained device profiling and TR/EN/ES/CA checks. Keep TestFlight gated by Berk.

<!-- earlier -->
## Verified integration 85442ec7

[Main CI](https://github.com/berkdemirokk/midnight-syndicate/actions/runs/49032098058) passed all four logic shards, six city jobs and asset validation. Windows 49032100648, iOS 49032097643 (upload disabled), Career Bot 49032097945 and Blender 49032097948 all passed. These results cover the runtime changes through 85442ec7 only.

The benchmark now waits for RaceWarmup to leave the scene before settling the review camera. The day/night rerun produced ten inspected views with no loading curtain. See docs/art/review/asta3/Ortakoy.jpg. The earlier invalid static frames remain excluded. Night road reflections, strong lighting on the mosque and the bright splitter remain art issues. The gameplay reel captured 677 frames without audio. No device testing or publication.

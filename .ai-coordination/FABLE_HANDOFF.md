## ASTA 3 · 2026-12-13 · production/asta3-2026-12-13

Base 96e98e38 (game matches b0a3134a). Integration 85442ec75772d0cbb75a7a62ad19d4f05ad083d2.

4ba17a7d releases wheel mesh pins, samples frame times and applies the selected finish in races. ff2248c8 adds 24 triangles per Aurelion LOD 0–2 for splitter supports. 85442ec7 adjusts the garage camera and lens, Bosphorus wet asphalt and daylight nitro. Blocked free poses 37 → 0. Local tests 37 product, 18 gap, 25 FX passed. Asset validation 1779/0.

No iPhone test. No TestFlight upload. Desktop shutdown reported 7 texture RIDs, plus 4 ObjectDB instances and 2 resources after the mixed series. City freed textures 494.4 → 506.2 MiB on revisit. Initial lens compensation failed 236 collection views. The revised solver passed the targeted sweep. Board diagnostics still list HUD overlaps. No release sign-off.

1. Repeat both 10-load runs on the integrated SHA with --hold=5 and --verbose. Check cross-track exit references and compare City on visits 1 and 9. Trace texture owners and shared menu retention before changing compression.
2. Exercise garage → race → garage and wheel swaps. Recheck HUD overlaps on modify, upgrades, paint and rims. Review the three flagships on device, especially Kagero sill and Lumessa shoulder and rear lamps. Rebuild Aurelion from Blender and compare against the edited GLBs.
3. Complete driving, sound, collision, traffic and pursuit review, sustained device profiling and TR/EN/ES/CA checks. Keep TestFlight gated by Berk.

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

<!-- earlier -->

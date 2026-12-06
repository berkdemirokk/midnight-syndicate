# Wave 9 remaining work — blockers and plan

## Audio

### V6 turbo real-recording loops (BLOCKED)
- Game has a `v6` engine family in `audio/engine_layers.gd` (ENGINE_NAMES = i4, v6, v8, hy).
- Synthesised V6 loops exist in `game/assets/audio/engine/` as fallback.
- No downloadable CC0/CC-BY V6 turbo recording found on Freesound (searches for "v6 turbo", "v6 engine", "turbo engine car" all return 0 results via the public page).
- `sc_755999` (EvanBoyerman, CC BY 4.0) noted in source.json as "V12 and V6 high-rev character" but requires Freesound login to download. Login wall confirmed via webfetch.
- Plan: obtain a V6 turbo recording via a licensed source or Freesound login, then run `tools/audio_synth/engine_real.py --family v6` to generate loops and add `eng_v6_b*` to `REAL_OVERRIDES` in `audio_lib.gd`.

### V8 high-RPM improvement (IDENTIFIED, BLOCKED on download)
- `egomassive/RedLine` (Freesound 536754, CC0) — high-RPM dyno recording. Identified as suitable for V8 bands 4-6 which currently need pitch multipliers 1.464, 2.011, 2.622.
- Requires Freesound login to download (confirmed). 
- Plan: download RedLine, add high-RPM V8 bands, reduce excessive pitch shifting.

### I4 loops ✅ DONE
- Generated from Mihacappy CC0 '412_revup_exh.wav' (Freesound 871323).
- Added to REAL_OVERRIDES as `eng_i4_b*`. Synthesised loops remain as fallback.

## Performance — Low profile toward 207,000 primitives
- Current Bogaz Low peak: 228,306/230,000 (0.74% free). Target: ≥10% headroom (~≤207,000).
- Completed: parked cars LOD2 at 14-40 m (LOW_LOD_SOURCE [1,1,2]→[1,2,2]), saves ~1.7k primitives per parked car in that range.
- Remaining candidates (from code review):
  - `PARKED_LOD_END_LOW_M = [14.0, 40.0, 120.0]` — could reduce LOD0 end from 14 m to ~10 m.
  - `race_mesh_lod_threshold = 4.0` on Low — could raise to 5-6 for more LOD culling.
  - `PARKED_LOD_END_PHONE_M = [25.0, 70.0, 150.0]` — phone profile parked car LOD distances.
  - Street props, dressing, far shore crowns/cypresses already optimised in wave 7.

## Per-district visual identity (NOT STARTED)
- Wave 8 enabled shared `facade_depth` on Galata, Maslak, city_01.
- Remaining: each district needs distinct architectural character (balconies, window depth, storefronts, asphalt, lighting, skyline). Not merely enabling shared facade depth.
- Tracks: Taksim, Nisantasi, Dolapdere, Yildirim (via city_01 set), plus Galata/Maslak refinement.

## Driving feel / speed perception / camera (OWNER PLAY-TEST PENDING)
- Human approval still needed. Not claimed as done.

## Verification
- Regression: 1110 tests, 0 failed (re-run green after perf test fix, commit 1216f56b).
- Asset validation: 1514 records, 0 failing.
- PR #16 updated at https://github.com/berkdemirokk/midnight-syndicate/pull/16

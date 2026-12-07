# Wet road reflection, 2026-12-07 (plan Task 6)

Before (left): fixed 7 vertical + 4 sideways taps, comb and stair-step streaks. After (right): 12-tap roughness-driven
disk blur plus a 3-tap streak only for lights above `reflection_streak_threshold` (0.8). Crops of real captures:
`tod_tracks --tracks=bogaz,taksim --tods=night`, preset high, profile desktop, RTX 5060 Ti, lighting_valid true.

Desktop frame time (60 frames, noisy): Bogaz 4.27 -> 4.85 ms avg, Taksim 7.47 -> 6.72 ms avg. Not iPhone numbers.
Low preset has no planar mirror, so it is unchanged.

Golden compare (bogaz_night, galata_night): road_near RANGE_BROKEN both before and after this change (the golden is
from 2026-12-02 and the city lighting changed since); Bogaz moved toward the golden (luma_mean 0.182 -> 0.167).
A first try with an 8-tap disk was rejected: the mirror's own pixels showed as hard blocks.

Capture note: the first runs segfaulted while compiling pipelines. Cause: a stale user shader cache; moved aside to
`shader_cache.bak_20261207` / `vulkan.bak_20261207` under the user data dir, then captures ran clean.

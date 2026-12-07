# Road reflection and night report, 2026-12-07

Done (commits 939d4cfc, 35f0d862):
- Wet road planar mirror: fixed 7 vertical + 4 sideways taps (comb, stair-steps) replaced by a 12-tap roughness-driven
  disk blur and a 3-tap streak only for lights above reflection_streak_threshold 0.8. Before/after crops:
  evidence/road_wet/. Desktop frame time noisy (Bogaz 4.27 -> 4.85 ms, Taksim 7.47 -> 6.72 ms; 60 frames).
- Underglow: night pool 2.7 -> 2.4 m, light range 4.5 -> 3.0 m; the violet lane sheet is gone (evidence/underglow/).
- Tests: test_road_look (roughness blur, threshold), test_wet_fx (footprint) green.

District frames High and Low, day/sunset/night: evidence/final_premium/districts/ (24 frames, lighting_valid).
Golden compare: bogaz_night and galata_night road_near RANGE_BROKEN before and after the change (golden 2026-12-02).

Open: Maslak High night road reflection dominated by orange/violet storefront light; Bogaz Low sunset washed and
without the barrier banners; tyre contact detail and road markings not reviewed.

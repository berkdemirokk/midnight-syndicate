# Dry day asphalt, before / after (2026-12-03)

Real frames from the capture harness (`zz_road_ab` A/B scene, the race camera at the same spot), Bogaz, day, `--preset=low`,
960x540, cloud CPU renderer (llvmpipe, `GALLIVM_PERF=nopt`; Low draws no sun shadows, so the frames are lit correctly).
Not performance evidence.

- `bogaz_day_low_before_after.jpg`: left the old look (sRGB tint 1.2 = x1.52 linear, the asphalt_02 scan with its
  straight crack every 3 m, markings 0.42, kerb 0.7), right the shipped values (TimeOfDay.ROAD_TONE day/low 0.6, crack
  painted out, markings 0.72, kerb 0.55). The road reads as dark grey asphalt; lane lines and arrows are readable.
- `bogaz_day_low_variants.jpg`: 0.5, 0.6 (kept), 0.75, and day road specular 0.3 vs 0.75 (no visible difference on a
  dry Low road; 0.75 kept).

Not checked in the cloud: High and Medium (sun shadows). Rendering the Bogaz High scene on llvmpipe went past the
container's 14 GB memory limit twice (13.5 GB RSS). The High rows of ROAD_TONE are on the owner's GPU checklist.

## Round 2 (same day, after the owner's "bozmus gibisin" on the first after frame)
On the 0.6 road the white arrows and lane lines glared and the road read too dark. `bogaz_day_low_variants_v2.jpg`:
a 0.6/paint 0.72 (round 1), b paint 0.55, c road 0.75/paint 0.58, d the same with the old cracked scan, e road 0.9/paint
0.6. Kept: c (`bogaz_day_low_before_after_v2.jpg`). Low day rows x1.25 (default 0.75, Taksim 0.625, Dolapdere and
Yildirim 0.8), day paint 0.58 (sunset 0.58 too, not looked at). The old scan's straight crack (d) still reads as fake.

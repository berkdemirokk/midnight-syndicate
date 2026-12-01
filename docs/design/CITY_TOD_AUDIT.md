# City time-of-day audit (day, sunset, night per track)

Scope: the four race tracks (City 01 "Arden Bay", Maslak, Bogaz "Ortakoy Sahil", Galata "Karakoy - Galata").
Capture: `tod_tracks` scenario, real race scene, autopilot player, 5 rivals, chase view 10 s after GO,
1920x1080, Forward Mobile renderer, desktop only (Windows 11, RTX 5060 Ti 8 GB). These are desktop
frames, not iPhone frames.

Revision 3 (city lane, 2026-11-30): fixes applied and every frame recaptured and looked at (High and Low, day, sunset, night,
all four tracks; High also with the `--facade` close-up). The PASS/FAIL table below is the after state.

Rule: FAIL when a frame shows one of the listed defect classes (blown sky, black facade, missing street light, flat colour,
fog banding, unreadable road, floating props, aliasing) in the main view. A note that names such a class is a FAIL.

## Per-district PASS/FAIL after the fixes (chase view, High unless noted)

Before (revision 2): City 4/4 FAIL, Galata 4/4 FAIL, Bogaz sunset, night and night Low FAIL, Maslak sunset FAIL.

| Track | Day | Sunset | Night | Night Low | Remaining reason for each FAIL |
|---|---|---|---|---|---|
| City 01 (Arden Bay) | PASS | PASS | PASS | FAIL (foreground road near black) | Blade signs now carry their lettering on both faces (session 19 lead fix, see below). Night Low (revision 5): the sheen barely changes the frame; the foreground road and the area under the car still read near black, which is the original FAIL reason. Sheen 1.1 only adds square tile patches. Needs lamp light on the road (not a shader-only fix). |
| Maslak | PASS | PASS | PASS | PASS (dark, borderline) | Sunset road now reads as asphalt on High and Low. Night Low (revision 5 frame): crosswalk, lane lines and wet streaks are readable; the near foreground is still very dark. |
| Bogaz (Ortakoy Sahil) | PASS | PASS | PASS | PASS | Night sky is dusk blue with cloud, bridge lights read as lit strands, sunset road is asphalt, Low sea and road read. |
| Galata (Karakoy) | PASS | PASS | PASS | PASS | The blade at the left edge now shows NAR MEYHANE in every hour. Cobbles PASS (warm, textured, far moire gone). Night Low (revision 5 frame): road is warm lit cobble, readable. This is the paving shader, not wet_asphalt, so the sheen did not cause this PASS. |

**Session 19 lead fix, blade sign backs:** `CityBuilder._print_blade_back` adds the neon lettering of every `prop_sign_blade_*`
(near and LOD1) a second time, turned 180 degrees about the vertical axis, so it reads the right way round from the other side.
`test_city_01::test_blade_sign_lettering_on_both_faces`. Captures `evidence/screens/tod_tracks/{city,galata}_{day,sunset,night}.png`
(High, desktop RTX 5060 Ti) looked at: no blank slab left. Cost: City draws 259 → 265 (day), 268 → 276 (sunset).

## What changed (all desktop-measured, no iPhone claim)

1. Sunset road ripple (`game/shaders/wet_asphalt.gdshader`, `time_of_day.gd`): the normal map and grain tilt were not scaled by
   wetness, so the 6 degree sun glinted on every texel (worst on Low, where no shadow breaks the sun). New uniform
   `normal_strength` (default 1.0), set absolute by `TimeOfDay.road_normal` (sunset 0.1, other hours 1.0).
   Before: Maslak, Bogaz, City sunset roads read as rippled orange water. After: asphalt with a warm sheen.
2. Night sky (`night_sky.gdshader` defaults, `istanbul_bogaz.tscn`, `istanbul_galata.tscn` mid colour): zenith, mid colour and
   glow height lifted. Before: near black. After: dusk blue gradient with the cloud deck visible.
3. Galata cobbles (`material_library.gd`, `M_Cobble`): warm albedo multiplier, normal scale 0.35, anisotropic filter,
   lower specular. Before: flat navy with moire and glitter. After: warm textured pavers, far moire gone at day and sunset.
4. Flat facades and far models:
   - `wet_facade.gdshader`: `bay_variation` gives every roughly 11 m stretch of wall its own tone and warmth.
   - `window_atlas.gdshader`: per-window brightness and a few cool windows (was one flat warm value per atlas cell); `shade_lift`
     (set by `TimeOfDay.impostor_lift`, 0 by day) keeps the shaded side of far impostor towers a dark blue volume instead of pure black.
   - `M_SignBox`: albedo 0.3 to 0.38/0.40/0.46 plus a faint emission (scaled by the hour's neon factor). The unprinted side of a
     blade sign was pure black at dusk; it is now dark metal. It is still a blank slab (see remaining FAILs).
5. Contact shadow where cars meet the road: already present (`game/fx/contact_shadow.gd`), not changed.

Closer view (facade frames, High): `evidence/screens/city_tod/after_facade/` against `before_facade/` (City, Maslak, Bogaz at the
audit; Galata facade has no before). City and Galata show the new per-building tone variation, lit windows with varied brightness.

## Cost (Low preset, draw calls / primitives at the shot, desktop)

Measured with the `COUNTS` line added to `tod_tracks` (`draws_before_low.txt`, `draws_after_low.txt`, `draws_after_high.txt`).
No mesh, light or MultiMesh was added; changes are shader arithmetic and parameters.

| Low | before draws / prims | after draws / prims |
|---|---|---|
| City day / sunset / night | 183 / 221354, 181 / 218786, 182 / 219212 | identical |
| Maslak | 171 / 190186, 169 / 187568, 170 / 190064 | 170 / 190156, 169 / 187568, 169 / 190034 |
| Bogaz | 188 / 224215, 190 / 223549, 191 / 224419 | 188 / 224459, 190 / 223305, 191 / 224419 |
| Galata | 184 / 228995, 182 / 227087, 183 / 227521 | identical |

Per-pixel cost is not measured: the window shader gained one hash and a multiply, the facade shader one hash.

## Not fixed, with root cause

- Blade signs (City day/sunset, Galata every hour): `prop_sign_blade_*` has its text plate on one side only; seen from the
  other side the slab is blank. A proper fix needs the plate mirrored onto the other face, which adds a MultiMesh surface (more
  draws on Low) or an asset edit. Not done in this pass. The earlier suspicion (kit vertex colour) was only part of it:
  `M_SignBox` is a plain 0.3 grey material, which simply renders black under dusk ambient.
- City night on Low: foreground road reads near black without the planar mirror. Preset design, recorded.
- Bridge cable lights on Bogaz night now read as lit strands; no aliasing seen in the frame, but not checked in motion.
- Maslak night Low not reviewed. Besiktas and Levent out of scope.
- Dev-track and iPhone numbers: none. CI result is in the lane report.

## Evidence

- After, High chase frames (12): `evidence/screens/city_tod/high/`; facade close-ups (12): `evidence/screens/city_tod/after_facade/`
- After, Low chase frames (12): `evidence/screens/city_tod/low/`
- Before: High `evidence/screens/city_tod/before/`, Low `evidence/screens/city_tod/before_low/`, facade `before_facade/`
- Captures: `tod_tracks` with `--preset=high --facade` and `--preset=low`; `after/city_sunset_*.jpg` is the earlier lead fix pair.

## Revision 4 (materials-lighting lane, 2026-11-30): Low night road

Root cause: on Low the planar mirror is off, and the night road is wet-darkened (albedo x0.3), so only headlights and lamp pools
lit it. Fix: `wet_asphalt.gdshader` gained `sheen_strength` / `sheen_color`, a cheap fake sky sheen in EMISSION used only when
`planar_enabled` is off (no texture read, no light, no draw call). `TimeOfDay.road_sheen` = 0.6 at night, 0 at day and sunset
(set absolutely every hour). Two earlier strengths were rejected after looking: 0.9 and 1.8 with a saturated blue colour read
as blue plastic with square patches. Final: neutral cool grey-blue, soft noise, grazing-angle weighted.
Frames (Low, desktop RTX 5060 Ti): before `evidence/screens/mat_light/low_before_night_nosheen/` (same build, `-- --sheen=0`),
after `evidence/screens/mat_light/low_after/sdef/`.
Revision 5 (review fix): all four night Low frames retaken with the final shader, `evidence/screens/mat_light/fix/s06/`
(sheen 0.6), plus City/Maslak/Bogaz at sheen 1.1 in `fix/s11/`. Verdicts: City FAIL (foreground still near black; sheen 1.1 adds
square tile patches, not light, so 0.6 stays). Maslak PASS borderline (markings readable, foreground very dark). Galata PASS
from cobbles (paving shader, not affected by the sheen). Bogaz PASS: lamp reflections light the road and markings read; this
is the first Bogaz frame taken with the final shader. The earlier "City, Maslak, Galata PASS" was a lowered bar and is withdrawn
for City. Remaining City fix: lamp pools on the Low road (a light or baked decal), outside this lane's shader scope.
Day and sunset Low: shader branch is off (strength 0), frames in `low_after/sdef/` unchanged in look. High: not recaptured;
High night keeps the planar mirror (sheen branch inactive), so the High frames above stand. Not done in this lane: new CC0
texture downloads, a PBR rework of the other surfaces, and High before/after captures (GPU queue shared by 7 lanes).
Test: `test_road_sheen.gd`.

## Revision 6 (city-layout lane, round 2): City night Low lamp pools, thinner Neon Strip, probe look check
Desktop RTX 5060 Ti frames, `evidence/screens/r2_layout/` (before = the merged round 1 build in a detached worktree, after = this lane).

- Lamp pools (`CityBuilder._build_lamp_pools`, Low and Medium night only, every track that uses the builder): one flat additive quad under each street lamp
  head, the existing `glow_pool.gdshader` (unshaded, no light, no shadow), 2 draws for the whole lap (61 pools on City 01: 25 warm sodium, 36 cool LED).
  First tries read wrong and were rejected after looking: radius 7 at 0.2 did nothing, because a MultiMesh visibility range is measured to the centre of the
  whole lap-long MultiMesh and hid every pool (fixed: no range); radius 11 at 0.3 made a pale flat slab on the right lane (`pool3`). Final radius 15 m, strength 0.22
  (`pool4/city_night_low_t8.png`, `after/maslak_night_low_t10.png`): the road around the car and the lane under the next lamps now read as lit asphalt, where the
  before frame (`before/city_night_low_t8.png`) was black. Honest verdict: City night Low is better but NOT a clean PASS yet, the strip of road right
  behind the bumper and the left lane far from a lamp are still near black. Maslak night Low gets the same soft lift (road readable, no patches); High is
  unchanged (the pools are off there, the planar mirror is on). The City day and sunset frames are not affected (night only).
- Neon Strip signs: 64 of 128 blade signs removed (`blade_keep` 0.4), the start frame (`before/city_night_low_t8.png` against `after/...`) shows about half
  the hanging blades on the left wall; the fascia boxes were already thinned by `apply_wharf.py`.
- Probes: City night High t10 `before/city_night_t10.png` against `after/city_night_t10.png`, Maslak night High t10: car paint, the wet road reflections and the lamp
  streaks read the same by eye (single frames, not a motion test). The probe boxes are longer and wider; no visible degradation seen, a parallax shift of a
  reflected lamp of a few metres would not show at this size.
- Cost: draws and prims at the shots are in the `COUNTS` lines of `evidence/screens/r2_layout/*/log_*.txt` (`before/log_*`, `after/log_*`).
- Counts (draws / primitives, High unless noted): wharf night 37 s 171 / 261 972 to 176 / 275 832, night 43 s 164 / 379 251 to 167 / 380 535, day 43 s 151 to 154,
  Low night 43 s 125 to 128; City Low night start (8 s) 187 / 200 437 to 200 / 209 067 (the 2 pool draws and a different rival grouping), High night start (10 s)
  266 to 251 (fewer signs). Draw counts move by a few with the rivals, they are one frame each.

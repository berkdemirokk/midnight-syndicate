# City look, final production: Bogaz / Ortakoy (branch final/citylook)

Date 2026-12-14. Machine: Windows 11, RTX 5060 Ti 8 GB, Godot 4.7.2, Mobile renderer, 1920x1061.
The look was judged on the High preset (the capture commands of the task). One extra pass shows the phone presets.
Every capture is from this desktop GPU: nothing here is an iPhone measurement.

## Where the frames come from

- Before: captured in this session with the serial GPU runner from an unmodified copy of the lane tree at a0d0a2bfb (the
  branch point). Exception: the five Ortakoy sunset "before" frames are the lead's baseline files
  (final_production/baseline_de0cae95/bench_sunset_*.png).
- After: the code of this commit. Day and sunset: the last capture pass (pass 9). Night, Galata, Taksim, Nisantasi: pass 8
  and later. Maslak: pass 7 (its row and the shader path it uses were not changed after that pass; not captured again).
  Two comment-only edits were made after the night pass (headlights.gd header, a doc comment in time_of_day.gd).
- Raw PNGs are not in git (scratch folder of the session). The sheets here are JPG, 880 px per cell, under 600 KB each.
- Capture passes: eight look passes, one confirmation pass with the final code, seven repeats of one Nisantasi frame, and
  one pass on the phone presets.

Sheets (left before, right after, same scenario and frame name):
day_drive, day_place, sunset_drive, sunset_place, night_drive, night_place (`*_before_after.jpg`),
`other_tracks_night_before_after.jpg` (Galata, Maslak, Taksim), `untouched_track_nisantasi_night.jpg`,
`phone_presets_day_before_after.jpg`, `phone_presets_sunset_night_after.jpg` (after only: see "Phone presets").
"drive" = tod_tracks low camera, benchmark gameplay, benchmark street. "place" = benchmark hero, car34, mosque.

## Verdict per target (judged on the full-size frames)

1. Sunset: met in the main, three points only partly.
   The sky runs from blue-violet overhead (143, 146, 199) to pale gold at the sun, with a visible disc (35 px) and a soft glow;
   the far hill is blue-grey with readable houses and trees; sunlit fronts are warm, shade is cool; the road is dark grey
   with one warm streak under the sun. Frame pixels at the clip point: 20 to 26 % before, 1.9 to 5.2 % after.
   Partly: (a) the red channel is still at 255 in the glow within about 140 px of the disc (255, 234, 187), and the far end
   of the road streak reads 255, 250, 227: so "nothing clipped but the disc" is not fully true (road half 0.74 % of pixels
   in the gameplay frame, 0.06 % in the tod_tracks frame). (b) The asphalt beside the streak is cool blue-grey (about 48, 48,
   62: blue 1.1 to 1.4 times red), not strictly neutral. (c) The clouds are thin and pale: warm near the sun and blue-grey
   away from it, but not clearly "warm underneath, cool on top". Long shadows: not judged, these views look into the
   sun and the road lies mostly in the shade of the row.
2. Night road: met in the main. Aggregate and lane paint show under the lamps, the reflections are dim and broken, the
   road is no longer black (mosque frame: road median 22 -> 28) nor a white disc (tod_tracks frame: road median 112 -> 48).
   Partly: the lamp highlights keep small bright cores in the street and mosque frames (road half at the clip point 3.3 -> 1.1 %
   and 3.7 -> 1.7 %, those halves also hold the cars' lamps and the quay base). The reflections are not always vertical: see
   "Mirror shear" below (not from this change).
3. Headlight pool: met. Pool centre in the low view 246, 231, 187 -> 106, 95, 76; beam 35 % of the stock energy at night,
   7 % at sunset (not visible on the sunset road), narrower, warmer, softer edge.
4. Night buildings: met for the mosque and the bridge, partly for the restaurants.
   Mosque wall 203, 136, 61 -> 166, 146, 119 (mid) and 174, 115, 60 -> 112, 98, 85 (upper): warm white with a fall-off
   and darker recesses, amber windows (255, 221, 156). Hall area saturation 0.67 -> 0.30, clipped 16.5 -> 8.2 %.
   Restaurant row saturation 0.70 to 0.77 -> 0.41 to 0.51. Partly: 7 to 8 % of the restaurant block is still at the clip
   point in the gameplay and street frames, and the quay steps under the wall lights still read 241, 227, 203.
5. Day asphalt: met. Road half 131, 130, 103 -> 103, 102, 102 (tod_tracks), 117, 116, 95 -> 98, 97, 98 (gameplay): neutral
   grey, patching and paint clear. The day sky and the facades were not changed (the "slightly richer sky" was not done).
6. Gameplay, camera, speed feel, nitro, collision, driving line: no file of those areas was edited. The only car-side
   change is the light energy, cone and colour of the headlight beam.

Optional part (Galata, Maslak, Taksim night), table changes only: the white headlight disc is gone on Galata and
Taksim and the Maslak road shows its aggregate. The fronts of these three tracks are as orange as before (upper half
saturation 0.76 -> 0.75, 0.58 -> 0.56, 0.68 -> 0.69): "less orange" was not reached there. On Galata the long thin streak
lines that the disc used to hide are still visible, fainter (streak gain 1.4 -> 0.7).

## Counters (tod_tracks "COUNTS", draws / prims)

| hour | task baseline | before, this session | after | after vs task baseline |
|---|---|---|---|---|
| day | 172 / 365464 | 167 / 359286 | 174 / 365864 | +1.2 % / +0.1 % |
| sunset | 184 / 359292 | 183 / 359244 | 183 / 362106 | -0.5 % / +0.8 % |
| night | 187 / 362546 | 189 / 366322 | 189 / 365112 | +1.1 % / +0.7 % |

All within +3 %. The prims counter is not stable from run to run: earlier passes of this lane printed 315140 (sunset)
and 318394 (night) with the same geometry. No mesh, light or pass was added; the 512 px procedural crown texture that
the day hill already used is now also built at sunset.
Other tracks, before -> after: Galata night 241 / 207148 -> 241 / 204792; Maslak night 156 / 178140 -> 158 / 183298;
Taksim night at 4 s 276 / 283407 -> 276 / 284219; Nisantasi night at 4 s: baseline 303 / 339562 to 339572 (4 runs),
this branch 302 to 303 / 338596 to 339562 (5 runs).

## Measured figures (before -> after)

Clipped = share of pixels with any channel at 254 or more. Road half = lower 501 rows of the frame (it also holds cars).

| frame | clipped | mean RGB | road half RGB | mean saturation |
|---|---|---|---|---|
| day tod_tracks | 3.41 -> 2.87 % | 138, 132, 121 -> 118, 113, 119 | 131, 130, 103 -> 103, 102, 102 | 0.34 -> 0.24 |
| day gameplay | 5.70 -> 5.26 % | 129, 123, 113 -> 119, 113, 113 | 117, 116, 95 -> 98, 97, 98 | 0.33 -> 0.25 |
| day street | 7.18 -> 7.17 % | 132, 128, 123 -> 126, 122, 124 | 120, 117, 102 -> 108, 105, 105 | 0.38 -> 0.33 |
| day hero | 7.05 -> 7.03 % | 137, 128, 126 -> 132, 122, 128 | 123, 106, 87 -> 111, 94, 91 | 0.39 -> 0.33 |
| day car34 | 4.80 -> 4.81 % | 123, 107, 100 -> 117, 101, 102 | 122, 102, 85 -> 110, 90, 88 | 0.38 -> 0.30 |
| day mosque | 2.03 -> 2.03 % | 126, 129, 131 -> 120, 123, 133 | 114, 110, 88 -> 102, 97, 92 | 0.37 -> 0.32 |
| sunset tod_tracks | 19.84 -> 2.35 % | 175, 134, 107 -> 122, 102, 98 | 174, 153, 129 -> 97, 82, 83 | 0.46 -> 0.31 |
| sunset gameplay | 22.00 -> 4.39 % | 189, 145, 108 -> 109, 94, 94 | 182, 154, 123 -> 65, 62, 72 | 0.48 -> 0.33 |
| sunset street | 25.63 -> 5.20 % | 178, 129, 91 -> 115, 99, 98 | 147, 107, 77 -> 83, 72, 77 | 0.56 -> 0.37 |
| sunset hero | 24.43 -> 3.67 % | 177, 119, 85 -> 113, 97, 101 | 145, 88, 57 -> 91, 71, 72 | 0.58 -> 0.36 |
| sunset car34 | 25.86 -> 1.90 % | 178, 128, 92 -> 104, 86, 96 | 167, 112, 79 -> 94, 75, 83 | 0.54 -> 0.35 |
| sunset mosque | 21.58 -> 2.97 % | 179, 129, 96 -> 111, 106, 118 | 136, 93, 60 -> 82, 73, 78 | 0.52 -> 0.31 |
| night tod_tracks | 5.27 -> 0.68 % | 88, 71, 64 -> 54, 46, 48 | 119, 108, 88 -> 54, 49, 48 | 0.55 -> 0.41 |
| night gameplay | 3.55 -> 1.37 % | 99, 79, 61 -> 65, 56, 55 | 95, 86, 68 -> 33, 31, 34 | 0.55 -> 0.45 |
| night street | 4.99 -> 1.83 % | 79, 58, 49 -> 74, 63, 60 | 63, 50, 46 -> 60, 52, 51 | 0.63 -> 0.47 |
| night hero | 3.89 -> 1.94 % | 61, 42, 39 -> 57, 48, 50 | 40, 26, 27 -> 47, 36, 39 | 0.69 -> 0.48 |
| night car34 | 1.72 -> 0.93 % | 46, 32, 38 -> 53, 43, 47 | 38, 31, 39 -> 51, 44, 50 | 0.63 -> 0.49 |
| night mosque | 3.09 -> 1.49 % | 57, 46, 46 -> 50, 48, 55 | 41, 33, 30 -> 43, 40, 43 | 0.68 -> 0.48 |

Night road half at the clip point: tod_tracks 6.77 -> 0.00 %, gameplay 1.52 -> 0.14 %, street 3.33 -> 1.06 %,
mosque 3.68 -> 1.70 %, hero 4.03 -> 1.96 %, car34 1.51 -> 1.02 %. Road half at level 180 or more: tod_tracks
34.26 -> 0.74 %, gameplay 20.53 -> 1.12 %.
Sunset, final gameplay frame: sky 300 px above the disc 169, 167, 202; 120 px above 236, 221, 209; beside the disc
255, 234, 187; road streak 253, 236, 203 (mid road) and 171, 141, 108 (near); all three channels at 250 or more: 0.18 % of
the frame (tod_tracks frame 0.04 %).

Other tracks, night:

| frame | mean RGB | road half RGB | road half clipped | road half at 230 or more | upper half saturation |
|---|---|---|---|---|---|
| Galata, 10 s | 101, 76, 59 -> 66, 42, 31 | 145, 124, 94 -> 74, 51, 36 | 24.14 -> 0.12 % | 33.21 -> 1.66 % | 0.76 -> 0.75 |
| Maslak, 10 s | 50, 39, 32 -> 49, 39, 33 | 47, 44, 40 -> 50, 47, 43 | 0.27 -> 0.16 % | 1.20 -> 0.82 % | 0.58 -> 0.56 |
| Taksim, 4 s | 100, 73, 53 -> 80, 53, 37 | 116, 93, 69 -> 76, 55, 39 | 1.58 -> 0.87 % | 8.89 -> 3.23 % | 0.68 -> 0.69 |

## Shared shaders: proof on a track whose row was not touched (Nisantasi night)

Every new uniform has a neutral default, and TimeOfDay writes that default on every other track. Nine frames of
Nisantasi night at 4 s after GO: four from the unmodified tree, five from this branch. Within the same mirror state the
two trees agree: whole frame 63.1, 45.4, 34.5 against 63.1, 45.4, 34.7; road half 56.8, 47.0, 40.9 against 56.8, 47.0, 41.0;
mean absolute difference 13.8 between the trees against 12.8 between two runs of one tree (the camera is not at exactly
the same place from run to run, so the frames are never pixel-equal). Fronts 122 to 125, 77 to 78, 34 to 36 and the
headlight pool 93 to 98, 83 to 86, 57 to 60 in all nine.

### Mirror shear (found here, not caused by this change, not fixed)

The road mirror comes out in two states at the same race moment: reflections straight down, or sheared into a fan
away from the screen centre. Nisantasi: 3 of 4 baseline runs and 1 of 5 runs of this branch were sheared. Bogaz night
gameplay frame of this branch: pass 5 straight, passes 7 and 8 sheared. Likely cause, read in the code and not tested:
the race renders the mirror on every second frame (race_scene.gd sets every_second_frame), so on the other frames the
picture is one frame of travel old. Files of other owners: reported, not edited.

## What changed, file by file

All edits are in this lane's files. No test file was edited. No new mesh, light, pass or texture file.

`game/world/time_of_day/time_of_day.gd`
- New per-track fields, all neutral by default: road_desat, road_dry_cast, road_sun_neutral, road_damp_albedo (0.3),
  road_damp_rough (0.2), road_pool_bias, road_reflection_spread, road_reflection_grain, road_lamp_glint (1),
  road_lamp_rough_min (0), lamp_tint (off), headlights ({} = stock beam). New static track_headlights(scene, hour).
- ROAD_TONE Bogaz: day 0.72 -> 0.58; sunset 1.0 -> 1.15.
- In the rows below an arrow gives the old value; a value without an arrow is a new entry of the row (the generic preset
  of the hour applied before).
- Bogaz day: road_desat 0.85, road_dry_cast 0.978 / 1.0 / 1.03, road_sun_neutral 0.75 -> 0.9, scan contrast 1.6 -> 1.3.
  The Low row of ROAD_TONE (0.72) was left as it was.
- Bogaz sunset: sun elevation 16 -> 8 deg, azimuth -70, sun colour 1.0 / 0.82 / 0.58, energy 3.4 -> 3.2; ambient 1.45 ->
  1.2 of 0.64 / 0.70 / 0.86 (was 0.70 / 0.70 / 0.74), sky mix 0.5 -> 0.3; fog 0.86 / 0.74 / 0.66 -> 0.70 / 0.72 / 0.80, aerial 0.7;
  fog density 0.25 -> 0.3; exposure 1.06 -> 1.0, tonemap white 5.0, contrast 1.1 -> 1.08, saturation 1.08 -> 1.0; glow
  bloom 0.03; window and neon scale 0.3;
  road: desat 0.85, dry cast 0.97 / 1.01 / 0.97, sun neutral 1.6, wetness 0.4, specular 0.12, normal 0.25, damp albedo 0.55,
  damp rough 0.24; headlights 7 % of stock; its own sky: zenith 0.19 / 0.27 / 0.56, horizon 0.60 / 0.67 / 0.82, disc
  energy 20, tight glow 0.35 at power 700, halo 0.1, warm sector on the sun's side only (0.9 / 0.57 / 0.27 low,
  0.9 / 0.67 / 0.38 mid, 0.92 / 0.84 / 0.62 top, width 4, height 0.3), haze 0.25, clouds lit 1.0 / 0.86 / 0.58 over
  shade 0.42 / 0.47 / 0.58, cloud sun add 0.5 -> 0.12.
- Bogaz night: saturation 1.06 -> 0.94; lamps energy 2.4 -> 2.6, attenuation 2.0 -> 1.6, range 0.8 -> 0.95, tint
  1.0 / 0.85 / 0.68; road reflection 1.25 -> 0.8, damp reflect 0.34 -> 0.3, smear 0.024 -> 0.03, damp albedo 0.3 -> 0.55,
  damp rough 0.2 -> 0.4, pool bias 0.08, lamp glint 0.3, lamp rough min 0.4, reflection spread 0.012, grain 0.05;
  headlights 35 % of stock, range 26 m, cone 24 deg (30 as the merged beam), edge 1.8, colour 1.0 / 0.9 / 0.74.
- Taksim night: headlights 55 %, 24 m, 28 deg, edge 1.5; saturation 1.12 -> 1.04.
- Galata night: headlights 45 %, 24 m, 26 deg, edge 1.6; saturation 1.0 -> 0.92; streak gain 1.4 -> 0.7.
- Maslak night: road reflection 1.3 -> 1.0, damp albedo 0.3 -> 0.5, damp rough 0.2 -> 0.32 (stock beam kept: the weaker
  beam left this road black in passes 3 and 4).

`game/world/time_of_day/track_grade.gd` (key "bogaz" only; no other track maps to it)
- sunset: ambient 1.04 / 1.0 / 0.96 -> 0.97 / 1.0 / 1.05, fog 0.92 / 0.60 / 0.40 at 0.15 -> 0.72 / 0.72 / 0.80 at 0.1.
- night: saturation 1.04 -> 0.98, ambient 1.06 / 1.0 / 0.94 -> white, fog 0.50 / 0.42 / 0.34 at 0.2 -> 0.40 / 0.42 / 0.46 at 0.1.

`game/world/time_of_day/day_sky.gdshader`: sunside_colour / _low / _top / _amount (0 = off) / _width / _height,
glow_power, glow_energy (0), cloud_sun_add (0.5 = as before). Only the Bogaz sunset sets them.

`game/shaders/wet_asphalt.gdshader` (shared): albedo_desat (0), damp_albedo (0.3), damp_rough (0.2), pool_bias (0),
reflection_spread (0), lamp_glint (1), lamp_rough_min (0): the defaults are the old constants. sun_neutral times the
dry share is capped at 1 (no other track reaches it: the largest value before was 0.75).

`game/shaders/post_grade.gdshader` (shared): track_tone (0), track_shadow, track_highlight, track_saturation (1).

`game/world/street_fronts/photo_facade.gdshader`, `storefront_glass.gdshader` (shared): emit_gain (1), emit_warmth (1),
emit_white.

`game/fx/headlights.gd`: the beam reads the track's "headlights" entry (energy share, range, cone, edge, colour); the
rival pools scale with it. No entry, the garage and the tests: the stock beam (80 over 40 deg, 22 m), unchanged.

`game/world/landmarks/landmarks.gd`, `landmark.gdshader` (quay mosque only; the Galata tower has its own setup):
flood colour 1.0 / 0.76 / 0.5 -> 1.0 / 0.88 / 0.72, stone flood 1.5 -> 2.2 with fall-off 12 m / 0.3 -> 8 m / 0.12 and the baked
occlusion to the power 1.6 (new uniform flood_ao, default 1), night tint 1.0 / 0.8 / 0.58 -> 1.0 / 0.93 / 0.84, windows
2.6 of 1.0 / 0.6 / 0.24 -> 1.0 of 1.0 / 0.72 / 0.42, paving flood 0.25 -> 0.15, real lights 0.8 of 1.0 / 0.87 / 0.72.

`game/world/landmarks/far_scenery.gd`: sunset light level 0.6 -> 0.2 and the day shore picture (cooled) instead of the
night one; bridge night gain 1.15 -> 0.95, flood 1.0 / 0.07 / 0.09 -> 1.0 / 0.1 / 0.1, necklace 2.6 -> 2.0; far mosque night
0.95 / 0.5 / 0.14 -> 0.92 / 0.66 / 0.36.

`game/world/istanbul_bogaz/bogaz_shore.gd`: sunset haze 0.55 / 0.38 / 0.34 -> 0.6 / 0.62 / 0.7, tree level 0.5 -> 0.9, tree
haze share 0.3 -> 0.8, haze floor 0.22 at the water line, canopy gain 2.0 and the crown texture also at sunset, night glow
at sunset 0.5 -> 0.2.

`game/world/istanbul_bogaz/bogaz_waterfront.gd`: sunset share of the night wash 0.5 -> 0.2; lamp wash colour
1.0 / 0.86 / 0.68; sunset water retuned (horizon 0.98 / 0.7 / 0.44 -> 0.7 / 0.66 / 0.68, streak 0.5 -> 0.15); mosque glints
warm white. It also sets, on this track only, the street fronts' night light (gain / warmth: sunset 0.22 / 0.6,
night 0.7 / 0.5) and the PostFx split tone (sunset shadows 0.96 / 0.99 / 1.06, saturation 0.95; night shadows
0.9 / 0.95 / 1.12, saturation 0.9), and hands the grade back when the track leaves the tree.

## Phone presets (phone profile on the desktop GPU: look only, not iPhone numbers)

A fresh install on an iPhone starts on Balanced (medium) or Performance (low), never on High, so one tod_tracks pass was
run with `--preset=medium --phone-profile` and `--preset=low --phone-profile`. The baseline runs of sunset and night were
killed by the runner (see "Runner notes"), so only the day frames have a before.

| frame | clipped | road half RGB | note |
|---|---|---|---|
| day, medium | 3.12 -> 2.79 % | 133, 132, 105 -> 105, 104, 104 | as High: neutral mid-dark grey |
| day, low | 2.09 -> 1.97 % | 133, 133, 111 -> 128, 127, 128 | neutral now, but pale (Low road tone 0.72 kept) |
| sunset, medium (after) | 2.13 % | 99, 85, 86 | reads as the High frame |
| sunset, low (after) | 1.03 % | 94, 81, 80 | a little flatter: Low has no post pass, so no split tone |
| night, medium (after) | 0.62 % | 62, 57, 58 | damp asphalt, soft warm pool 122, 108, 89, no mirror, nothing clipped on the road |
| night, low (after) | 0.57 % | 67, 57, 52 | bright lamp reflections on the road (road half 0.39 % clipped, 3.4 % at 180 or more) |

Not judged: night on Low against target 2 (the bright lamp reflections are the Low preset's own path and there is no
baseline frame to compare with), and sunset on both presets against a before frame.

## Tests

Headless, final code: 45 test files that reference the touched files, in three runs: 72 + 92 + 79 = 243 tests,
0 failed, exit code 0 each. Baseline before the work (44 files): 238 tests, 0 failed. The full suite was not run locally.
One pin was respected rather than changed: test_road_tone asserts the night road specular scale (0.75), so the lamp
highlight got its own uniform instead.
Two scratch self-checks (not in the repo: this lane may not add tests) pass on the final code: the beam per track
(Bogaz night 28 / 26 m / 30 deg / edge 1.8, Bogaz sunset 5.6, Taksim night 44 / 24 m / 35 deg, Galata night 36 / 24 m / 32.5 deg,
Maslak, Bogaz day, Taksim sunset and "no race" stock 80 / 22 m / 40 deg) and the Bogaz front and grade uniforms per hour.

## What still looks wrong

- Sunset: red channel clipped in the sun's glow and at the far end of the road streak; asphalt slightly blue.
- Night: quay steps under the mosque still near white; small clipped lamp cores on the road; restaurant awnings and
  window panes still clip in places.
- Lamp halo sprites are large at night and orange at sunset; the cars' headlight flare is a white bloom at sunset and
  at night; a purple glow lies under the car in the car34 view. Other owners' files.
- Mirror shear (above).
- Galata, Maslak, Taksim fronts are as orange as before.
- Performance (low) preset: the day road is neutral but pale, the night road carries bright lamp reflections, and the
  Bogaz split tone is not applied there (the post pass is hidden on Low).
- The 10 s tod_tracks frame is taken on the wall clock: car positions and the speed readout differ between runs
  (Bogaz night 179 and 174 km/h). Pairs at 4 s land closer (Taksim 181 and 181).

## Runner notes

- Peak working set on the High preset: Bogaz one hour per run 3.7 to 4.7 GB, Bogaz day and sunset in one run 5.1 GB,
  Nisantasi night 5.2 to 5.65 GB on both trees. The runner's kill cap is 6.0 GB.
- Kills (rc=91, memory): several runs in passes 1 to 3, and four runs of the phone-preset pass (09:48, 09:49, 09:50 and
  10:02; peaks 6.0 to 6.8 GB, the unmodified tree included). A kill ends every Godot on the PC, so runs of other lanes at
  those minutes may have died. The phone-profile captures do not fit under the cap on this PC: no further run was started.
  Three hours in one process also grow toward the cap: one hour per run is the safe form.
- Waits for the shared lock were up to about 20 minutes.

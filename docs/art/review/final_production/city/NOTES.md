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

## Fine tune (2026-12-14, after the supervisor's review of the look pass)

Three fixes from the supervisor and four review findings. Before = HEAD 4c84c4fa4 (the merged look pass), captured again
in this session; after = the code of these commits (sunset frames: capture pass C, night frames: pass B; the one change
between the two acts at sunset only). Same machine and settings as above; desktop GPU numbers only. RGB figures are sRGB code values, medians unless a mean is named.

Sheets (left before, right after): `sunset_fill_before_after.jpg`, `lamp_glare_before_after.jpg`,
`night_asphalt_before_after.jpg`, `fine_tune_low_night_before_after.jpg` (Low preset),
`fine_tune_regression_before_after.jpg` (tod_tracks Bogaz day, sunset, night and Taksim night). In the last two, and in the
last row of the asphalt sheet, the left frame is the look pass's own frame of the HEAD code (pass 8, 9 or the phone pass),
not a new capture.

### 1. Sunset: warm fill on the mosque and the shore houses (met, one point partly)

No light was added. The fill is emission in materials that were already drawn: albedo x bounce colour x a shape term.

| value | before | after |
|---|---|---|
| landmark.gdshader `bounce`, `bounce_level`, `bounce_height_m` | did not exist | defaults 0, 0, 10 m (off) |
| Landmarks, quay mosque stone (M_Stone) `bounce` | none | 0.58, 0.57, 0.30 (linear) |
| Landmarks `bounce_level` by night level | none | 1 at 0.3 (a sunset race), 0 by day and from 0.6 up (night) |
| bogaz_waterfront.gdshader `bounce` | did not exist | default 0 (off) |
| BogazWaterfront `SUNSET_BOUNCE` (sunset only) | none | 0.25, 0.21, 0.10 (linear) |
| the same on painted boards | none | x the paint factor of the night wash: oxblood 2.5, blue-grey 0.93, ochre 0.74, off-white 0.5 |
| TrackGrade Bogaz sunset ambient multiplier | 0.97, 1.0, 1.05 | 1.0, 1.0, 1.02 |

Shape: stone = undersides 1, walls 0.78, tops 0.55; x 1.0 at the ground falling to 0.3 (1/e height 10 m); x the baked
occlusion. Houses: painted walls 0.55 to 1.0 by facing, photo fronts 0.78, glass panes 0.08 of the bounce colour (not times the paint).
The dome material and the Galata tower get none.

| box | before | after |
|---|---|---|
| mosque frame, shaded wall, arch band | 59, 57, 71 | 104, 91, 80 |
| mosque frame, shaded wall, low | 32, 28, 41 | 69, 59, 51 |
| mosque frame, shaded cornice | 51, 52, 66 | 89, 79, 73 |
| mosque frame, sunlit wall, arch band | 141, 94, 70 | 157, 110, 76 |
| mosque frame, sunlit wall, low | 134, 86, 61 | 151, 105, 68 |
| mosque frame, minaret shaft | 78, 79, 100 | 119, 109, 106 |
| mosque frame, minaret base | 18, 19, 32 | 50, 43, 40 |
| mosque frame, road in shade | 66, 59, 70 | 67, 59, 67 |
| hero frame, minaret | 75, 77, 96 | 114, 105, 102 |
| hero frame, mosque wall, lower | 67, 60, 71 | 116, 97, 81 |
| hero frame, plinth | 16, 16, 29 | 46, 41, 36 |
| hero frame, whole frame (mean) | 112.9, 96.4, 100.4 | 116.9, 99.2, 100.2 |
| car34 frame, shore house, shaded bay panes | 133, 121, 116 | 154, 132, 120 |
| car34 frame, shore house, white pilaster | 218, 182, 156 | 232, 204, 172 |
| car34 frame, shore house, shaded boards | 29, 0, 0 | 47, 0, 0 |
| car34 frame, shore house, sunlit boards | 110, 42, 23 | 124, 44, 24 |
| tod_tracks frame, shore house front, darkest 30 % of the box | 3, 0, 0 | 22, 0, 0 |

Sunlit to shaded wall, luma of the two arch bands: 1.81 -> 1.37. Hero frame clipped 3.56 -> 3.58 %. Sky and road are as
before (sky box mean 122.6, 133.5, 184.4 -> 124.5, 134.9, 184.6: the box holds the minaret top).
At night the bounce is off: the mosque wall boxes of the night frames are equal to the last digit (138.0, 120.2, 98.3).

First try (pass A): stone 0.70, 0.60, 0.28 with a 0.45 floor over 12 m, houses 0.55, 0.47, 0.22. The wall ratio fell to
1.31 and the white trim of the houses went pale: too flat, taken back to the values above.
Pass B had the plain share on the painted boards too: the oxblood house front stayed near black in the tod_tracks
frame (darkest 30 %: 3, 0, 0 -> 13, 0, 0). Pass C scales the boards' share to their paint, as the night wash already does.

Partly, said plainly:
- The fill has no sun side. It comes from below and from all around: a wrap from the sun's side would have missed
  exactly the faces that needed it. So the sunlit faces rise too (arch band red 141 -> 157).
- The shore house's oxblood boards are still dark in shade (47, 0, 0 against 124, 44, 24 in the sun; 22, 0, 0 at the
  distance of the tod_tracks frame, where 27 % of the front box is still under luma 12, 32 % before). The paint itself is
  dark and the fill is a share of the paint. Trim, panes and the board lines read: a dark red house, no longer a black one.
- Grade finding: only the ambient multiplier moved (shade on the road 66, 59, 70 -> 67, 59, 67). The split tone of the
  sunset (shadows 0.96, 0.99, 1.06) and the sky were left alone, as the supervisor asked. The clouds are still not
  clearly warm underneath.

### 2. Head lamp glare (met)

lamp_glow.gdshader, head lamp only (one shared shader: every race car, every track):

| value | before | after |
|---|---|---|
| quad half size `front_size_m` | 0.42 m | 0.34 m |
| hot core | gain 1.6, 1/e radius 9 cm | gain 1.2, 1/e radius 3.4 cm (`front_core`, `front_core_tight`) |
| halo | gain 0.35, 1/e radius 21 cm, out to 0.42 m | gain 0.07, 1/e radius 14 cm, gone at 0.34 m (`front_halo`) |
| head halo gain by hour (Headlights `LENS_GAIN`, read in CarVisual._update_lamp_glow) | 1.0 always | sunset 0.45, night 1.0 |

Tail lamp formula and gains: unchanged.

car34 frames, box around the front end (1150, 480 to 1750, 760; 168000 px):

| | before | after |
|---|---|---|
| night, pixels with all channels at 250 or more | 7353 | 2264 |
| night, all channels at 235 or more | 14850 | 2870 |
| night, near lamp box at the clip point | 41.9 % | 6.1 % |
| sunset, all channels at 250 or more | 5891 | 2476 |
| sunset, all channels at 235 or more | 13380 | 4651 |
| sunset, near lamp box at the clip point | 54.1 % | 9.1 % |
| whole frame at the clip point, night / sunset | 1.24 % / 2.17 % | 0.76 % / 1.59 % |

What is still white is the lamp unit's own emission (the LED strips and the projector: car_materials.gd, not this lane)
and, at sunset, the sunlit paint. The lamp unit's shape reads in both close views. The core sits at the mean position of
the lamp mesh: in the close view it is a few centimetres beside the LED strip. In the gameplay view the rivals are seen
from behind: their tail lamps are as before (red, lamp shape readable), so they were kept.

### 3. Night asphalt (met in the close and low views, no change in the street frame)

| value | before | after |
|---|---|---|
| wet_asphalt.gdshader `dry_micro` | did not exist | default 0 (off) |
| TimeOfDay `road_dry_micro`, Bogaz night | none | 0.4 |
| TimeOfDay `road_damp_patchiness`, Bogaz night (shader `damp_patchiness`) | 0.45 (the shader's own) | 0.62 |

Between the wet patches the film is thinner (0.60 -> 0.44 of the wet patches' film: rougher and lighter), the mirror share
is lower (0.55 -> 0.38 of theirs) and the scan's grain contrast, its normal tilt and the fine grain tilt are x 1.4. The wet
patches, the pools, the mirror strength (0.8) and the film roughness (0.4) are untouched. TimeOfDay now writes
`damp_patchiness` and `dry_micro` on every asphalt: 0.45 and 0 on every other track, the values the shader had.

Grain = standard deviation of the luma minus its 9 px mean.

| frame, box | luma | grain |
|---|---|---|
| hero night, near road left | 27.7 -> 29.4 | 6.92 -> 9.44 (+36 %) |
| hero night, near road right | 16.5 -> 17.5 | 6.22 -> 7.88 (+27 %) |
| mosque night, near road left | 21.0 -> 22.7 | 4.86 -> 6.94 (+43 %) |
| mosque night, near road right | 18.2 -> 19.4 | 4.26 -> 6.08 (+43 %) |
| car34 night, near road left | 13.3 -> 14.7 | 7.71 -> 9.98 (+29 %) |
| gameplay night, headlight pool (3 s after GO, motion blur) | 57.2 -> 55.5 | 19.79 -> 21.54 (+9 %) |
| tod_tracks night, headlight pool (low camera) | 74.2 -> 77.1 | 22.95 -> 31.99 (+39 %) |
| street night, sheen under the restaurant lamps | 92.2 -> 92.4 | 2.71 -> 2.72 |

Road half at the clip point: street 1.06 -> 0.98 %, gameplay 0.15 -> 0.14 %, mosque 1.70 -> 1.69 %, hero 1.80 -> 1.76 %.
No mirror came back.
Partly: in the street frame nothing changes. The road under the restaurant lamps there is a smooth warm sheen 10 to
20 m from the camera; its film did not move with the new values (which is what a wet patch does) and at that distance
the scan's grain is below a pixel. In the gameplay frame the step is small because the frame is motion-blurred.
Not checked: the grain in motion at racing speed (captures are stills).

### Review findings

- Night restaurant row (partly): BogazWaterfront `FRONT_LIGHT` night, gain / warmth 0.7 / 0.5 -> 0.6 / 0.3. Gameplay
  frame block: saturation 0.438 -> 0.413, at the clip point 11.15 -> 10.93 %, mean 126, 97, 77 -> 127, 101, 82. Street frame
  block: saturation 0.491 -> 0.481, at the clip point 12.65 -> 11.41 %. The step is small because this table reaches the
  lit windows only. The amber that is left is lamp light on awnings, umbrellas and wood: the shop lights of
  street_fronts.gd (WARM 1.0, 0.66, 0.36), another owner's file.
- Low preset, night road (done for the lamp streaks): the Low road's own lamp streaks now take the track's `lamp_glint`
  share too (one shader line; Bogaz night 0.3, every other track 1 = as before). tod_tracks night with
  `--preset=low --phone-profile`: road half at the clip point 0.39 -> 0.00 %, at luma 180 or more 2.46 -> 0.88 %, 99th
  percentile of the luma 234 -> 171, road half mean 67, 57, 52 -> 54, 49, 47. Not done: the split tone on Low (the post
  pass is hidden there: post_fx.gd, another owner's file) and the pale Low day road (not looked at in this fine tune).
- Pins: new `game/tests/test_bogaz_look_pins.gd` (6 tests): TimeOfDay.track_headlights rows, the beam a race builds per
  track, the lens glare by hour, the neutral defaults of the uniforms the look added (wet_asphalt, post_grade,
  photo_facade, storefront_glass, landmark, bogaz_waterfront, day_sky, lamp_glow), the plain asphalt values every other
  track gets, and the sunset-only bounce level.
- Mirror shear and the rc=91 note: nothing done (not this lane's file; the runs of this session peaked at 1.75 to 2.97 GB).

### Counters after the fine tune (tod_tracks "COUNTS", draws / prims)

| frame | look pass (table above) | fine tune | change |
|---|---|---|---|
| Bogaz day | 174 / 365864 | 174 / 365010 | 0 % / -0.2 % |
| Bogaz sunset | 183 / 362106 | 183 / 314286 | 0 % / -13.2 % |
| Bogaz night | 189 / 365112 | 188 / 317940 | -0.5 % / -12.9 % |
| Taksim night, 4 s | 276 / 284219 | 276 / 283407 | 0 % / -0.3 % |
| Taksim night, 10 s | 260 / 318094 (pass 7) | 262 / 320496 | +0.8 % / +0.8 % |
| Bogaz night, Low, phone profile | 141 / 233312 | 140 / 229242 | -0.7 % / -1.7 % |

All within +3 %. The prims counter has two states from run to run on the same geometry (the look pass printed 315140
and 318394 as well): the -13 % is that, not a saving. Nothing was added to the scene.
Whole-frame means, look pass frame -> fine tune: Bogaz day 118.1, 113.1, 118.5 -> 118.0, 112.9, 118.4; sunset
121.9, 102.0, 98.4 -> 121.7, 102.3, 97.6; night 53.5, 45.8, 47.7 -> 53.7, 46.7, 47.6; Taksim night at 4 s
79.9, 53.3, 36.9 -> 80.9, 54.2, 37.7 (not darker; its fronts and road are as before).

### Captures and tests of the fine tune

Capture passes: 4 of the 6 allowed (before, A, B: benchmark sunset + night; C: benchmark sunset only, its change acts at
sunset only). Plus the regression runs (tod_tracks Bogaz three hours, the sunset hour again after pass C, Taksim night at
10 s and at 4 s) and one Low frame. Every run rc=0, errors=0. Peak working set 1.75 to 2.97 GB.
Tests, headless, final code: every test file that references the touched areas (the 85 files the task's keyword grep
finds, the new pins file among them, plus 8 car and perf files of the earlier list: 93 files), two runs:
280 + 232 = 512 tests, 0 failed, exit code 0 each. Baseline on the untouched HEAD before the work (the 40 files of the earlier list): 233 tests, 0 failed. No
existing test was edited: none pinned a value that changed. After the last change (the boards' share, one expression
in bogaz_waterfront.gd) the 43 files that reference the Bogaz track ran again, the pins file among them: 224 tests,
0 failed, exit code 0.

Commits: b452bc175 head lamp glare, 6d71503fa sunset fill and grade, 457bc2f95 its boards follow-up, 39ed77cc5 night
asphalt, e7920633a restaurant row, cda612fd5 Low lamp streaks, a865f6dc5 pins test.

Of "What still looks wrong" above: the white headlight flare of the cars is fixed (2), the Low night road's lamp
reflections are dimmer, the sunset asphalt in shade is less blue (66, 59, 70 -> 67, 59, 67). Still open: the clouds at sunset, the amber of
the restaurant awnings (shop light colour, street_fronts.gd), the split tone and the pale day road on Low, the lamp post
halo sprites, the purple glow under the car, the mirror shear, the quay steps under the mosque at night.

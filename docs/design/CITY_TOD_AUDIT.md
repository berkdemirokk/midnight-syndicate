# City time-of-day audit (day, sunset, night per track)

Scope: the four race tracks (City 01 "Arden Bay", Maslak, Bogaz "Ortakoy Sahil", Galata "Karakoy - Galata").
Capture: `tod_tracks` scenario, real race scene, autopilot player, 5 rivals, chase view 10 s after GO,
1920x1080, Forward Mobile renderer, desktop only (Windows 11, RTX 5060 Ti 8 GB). These are desktop
frames, not iPhone frames.

## Revision 4 (lighting lane R3, 2026-12-01): day contrast, wet-road mirror, night colour grade

Desktop only (Windows 11, RTX 5060 Ti 8 GB), `tod_tracks` scenario, 1920x1080, 4 tracks x 3 hours x High and Low, all 24 frames captured; only the frames listed under "Viewed at full size" below were looked at one by one, the other cells are judged from the contact sheets only and are marked unverified
(sheets `evidence/screens/r3_lighting/sheet_after_{high,low}.jpg`, singles in `after/`, before in `before/`, probes in `probes/`).
Review fix pass (same day): final frames in `evidence/screens/r3_lighting/fix2/` (24 jpg). The `after/` frames are the first pass, superseded by `fix2/`.
Not iPhone numbers.

What changed (values only, no geometry, no new light, no new draw):
- Day (`time_of_day.gd`): sun 3.0 to 3.3 (first pass 3.6 clipped the Bogaz barrier wall), ambient 1.15 to 0.95, zenith deeper, exposure 1.2 to 1.08, grade contrast
  1.1 to 1.12, saturation 1.12 to 1.08, fog density 0.5 to 0.6. Same values on High and Low. Shadows and sky read with more contrast, sky is no
  longer a flat pale blue; Clipped share (luma 250 or more) of the day frame, before / first pass / now: Bogaz 0.98 / 2.78 / 1.0-1.1 %, City 0.55 / 0.89 / 0.57 %, Maslak 0.66 / 1.21 / 0.66 %,
  Galata 0.84 % now. The Bogaz barrier wall is a pale slab again but no longer clipped beyond the before frame; it is still plain, a wall albedo/texture job outside this lane.
  Still a game look, not photographic.
- Night mirror (`wet_asphalt.gdshader`): reflection strength 2.4 to 1.8 (first pass 1.35 left the road a near-black void), damp reflectivity 0.55 to 0.42, vertical smear 0.012 to 0.007,
  grain 0.012 to 0.022, new sideways blur (`reflection_blur_x`, 4 taps blended 30 % (first pass 50 %), High only, mirror pass only), night road specular x0.75
  (`road_specular`, first pass 0.5). Maslak night High reads as dark wet asphalt with lane lines, soft reflections and lamp streaks. City night High is still very dark with
  only faint lamp streaks and almost no visible asphalt grain: better than the first pass and less glassy than before, not a clean PASS look; the milky blob beside the rival
  seen in the first pass is gone.
- Night grade: neon fill lights 0.5 to 0.3, lamp colour pull toward sodium 0.6 to 0.4 and the sodium colours less orange. Galata night: the
  magenta wash on the cobbles is gone and the orange is lower, but it is still a warm street (lit windows plus lamps).
- Sunset: sun colour (1.0, 0.70, 0.46) to (1.0, 0.76, 0.58), road tint x0.8, std specular 0.6 to 0.4, sign fill 0.35. Low sunset roads now read as dark
  asphalt with a warm light, not an orange sheet; still warm.
- Low night road: sheen 0.6 to 0.35 and its colour halved. The first pass also had an asphalt tint x0.55 on Low night; it was reverted because the grey patch is not the asphalt and it only made the black wedge harder. `M_Cobble` albedo a little less warm.
- Test updated, not loosened: `test_time_of_day.test_lights_toggle` night fill scale 0.5 to 0.3 (the value changed on purpose).

Budgets (COUNTS line, chase frame): High max 288 draws (Galata night, 283 after; before 288), 421k primitives, under 500 / 450k. Low max 215 draws
(Bogaz night), under 250. Differences before/after (a few draws either way) come from rival mix and traffic, nothing was added.

| Track | Day High/Low | Sunset High/Low | Night High | Night Low | Reason for each FAIL |
|---|---|---|---|---|---|
| City 01 | PASS / PASS | PASS / PASS | PASS (very dark road) | FAIL | Night Low: the road still shows a near-white grey patch left of the car and a hard dark wedge under it (see below). |
| Maslak | PASS / PASS | PASS / PASS | PASS | FAIL (borderline) | Same grey-patch / dark-wedge pattern on the Low road, weaker than City. |
| Bogaz | PASS / PASS | PASS / PASS | PASS | FAIL | Night Low road reads orange-brown where the lamps hit it (sodium cast), not dark wet asphalt with lamp pools. |
| Galata | PASS / PASS | PASS / PASS (warm) | PASS (warm) | PASS (warm) | Cobbles stay warm under the lamps; magenta wash fixed. |

Not fixed, with the cause I found:
- City/Maslak night Low grey patch: setting the asphalt tint to 0, the specular to 0 or the sheen to 0 does not remove it, so it is not the
  `wet_asphalt` shader. Hiding every `M_Asphalt` mesh shows the same flat light grey (`M_Ground` plane at about -0.3 m under the road), so the
  grey is that ground plane showing through where the asphalt does not cover or sits below it (builder comment at `city_builder._build_road`:
  the road drops below the ground plane at the underpass approach), or a per-mesh light limit; it needs a geometry/builder fix, not a shader
  value. A `M_Ground` albedo x0.35 night try did not change the Low frame and was removed. Probes: `probes/`.
- No lamp pools on the Low road: that needs a light or a decal, outside this lane.
- Day is better but not photographic: no film-style grade, textured large planes (asphalt, ground) still read plain.

## Revision 3 (history)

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
## Revision 6 (materials lane, round 2, 2026-12-01): CC0 PBR sets, toned neon, lamp colour temperature

Desktop RTX 5060 Ti only, no iPhone claim. Frames: `evidence/screens/r2_materials/before_high|before_low` (round-1 build cb6994b3)
and `after2_high|after2_low` (final build), 12 frames each (4 tracks x day/sunset/night). Looked at as 3x4 contact sheets, not only single frames.
`after_high|after_low` is an intermediate pass (road brightness 1.35, brighter cobble tint) kept for comparison.

Changes: five new Poly Haven CC0 sets (2K cobble, 1K others, 15.3 MB total, recorded in ASSET_MANIFEST.json and THIRD_PARTY_LICENSES.md,
`py -3.10 tools/asset_factory.py validate` 0 failing): `cobblestone_floor_08` (M_Cobble, 2.0 m), `clay_roof_tiles_03` (M_Roof_Tile, 2.6 m),
`large_sandstone_blocks_01` (M_Stone_Plinth, 3.0 m), `painted_worn_brick` (M_Brick_Painted, 1.8 m), `plastered_wall_02` (five M_Plaster_* tints, 2.2 m).
Tile sizes are the real scan sizes; asphalt tile 4.0 to 3.0 m (asphalt_02 is 3.0 m). Colour spaces: albedo sRGB, normal OpenGL, roughness linear (existing pipeline).
Neon: `neon_energy_scale` 1.0 to 0.6, night and sunset `sign_light_scale` 0.5, sunset `neon_scale` 0.6. Lamp light colour pulled 60 % toward a
per-kind temperature (`LAMP_TEMPS`: sodium street heads, warm plaza and string lights, cooler floodlights). Day road brightness 1.2 (was 1.0, near black).
No mesh, light or draw call added. Tests changed to encode the new behaviour: `test_stone_plinth_is_textured_sandstone` (new set), `test_lights_toggle` (night fill 0.5).

| Track | Day High | Sunset High | Night High | Day Low | Sunset Low | Night Low |
|---|---|---|---|---|---|---|
| City | PASS, road now grey asphalt (was near black) | FAIL, purple glow on road | FAIL, still heavy neon and purple reflection | PASS | PASS | FAIL, foreground road dark, unchanged |
| Maslak | PASS | FAIL, purple road glow | FAIL, neon still strong on glass and road | PASS | PASS | PASS borderline |
| Bogaz | PASS | FAIL, orange cast on road at High | FAIL, wet mirror road with magenta streaks | PASS, road a little pale | PASS | PASS |
| Galata | PASS, real granite setts (was brick-like) | PASS, warm lit setts but purple under car | FAIL, magenta sign wash | PASS, setts bright | PASS | PASS |

Verdict: the Galata cobbles and the day roads are clearly better. Night and sunset at High are NOT fixed: the purple road wash is the car underglow
(vehicle lane) plus the planar mirror of neon signs, and the mirror road still reads as wet glass. The tone-down of neon is visible but small; not 90/100.
Not done: new wet asphalt set (none on Poly Haven fits; the shader darkening stays), glass and metal rework, sea water per hour, road markings (kept),
a per-track sky change, and any change to city_builder lamp colours (other lane). Roof tile and plinth sets are bound but not isolated in a close-up frame.

## Revision 7: fix pass on the round-2 review

- Real defect found: the five new CC0 sets were imported lossless with no mipmaps (compress/mode 0, mipmaps off, normal map flag off). On iPhone that is uncompressed RGBA, and no mips means shimmer. All 15 .import files now use VRAM compression (mode 2), mipmaps on, normal-map flag on, like the older sets.
- Cobble set downscaled from 2048 to 1024 (3 files, 7.9 MB to 1.2 MB on disk; scan tile is 2.0 m so about 512 px per metre). ASSET_MANIFEST.json re-registered.
- Night: neon_scale 1.0 to 0.65 (class default is the night preset), City night saturation 1.1 to 0.96 and the blue ambient multiplier reduced. City day shade ambient (0.84, 1.0, 1.14) to (0.94, 1.0, 1.06) so the sidewalk stops reading blue-grey. Two test assertions updated to encode night neon 0.65.
- Not fixed here: the purple underglow under the car (vehicle lane) and the wet planar mirror at night. No iPhone numbers exist for any of this; desktop only.


## Revision 4 review fix pass: viewed at full size (`evidence/screens/r3_lighting/fix2/`)

Viewed one by one: bogaz_day, city_day, city_night, maslak_night (High); bogaz_sunset_low, city_sunset_low, maslak_sunset_low, galata_night_low, city_night_low (Low).
- Low sunset (City, Maslak, Bogaz): dark asphalt with a warm sheen near the car and a few lamp patches; no large bright warm-brown road sheet in these three frames. PASS (warm).
- Galata night Low: warm lit cobbles, readable, PASS (warm).
- City night Low: grey patch and black wedge unchanged. FAIL stays; needs the builder/geometry lane (road mesh does not cover M_Ground there).

Not viewed at full size, so unverified: every other cell (galata_day/sunset/night High, maslak_day/sunset High, bogaz_sunset/night High, all Low day frames, bogaz_night_low, maslak_night_low, galata sunset Low).
The PASS marks for those cells in the table above come from the contact sheets and the first pass, not from a full-size look.

Budgets in the fix pass (COUNTS, chase frame): High max 284 draws (Galata sunset/night), 421k primitives; Low max 213 draws (Bogaz night). Under 500 / 450k and 250.

## Revision 8 (round 4, lane sunset-low): golden-hour sunset, City night Low patch, Bogaz night Low road, night skies

Desktop RTX 5060 Ti only, no iPhone claim. Before frames are the round 3 build a9efe9ee (`evidence/screens/r4_sunset_low/before/`), after frames the final
build (`after/`), 1920x1080 chase view 10 s after GO. Side by side: `sbs_<track>_<high|low>.jpg` (before row on top, day / sunset / night), and
`sbs_bogaz_night_low.jpg`, `sbs_bogaz_sunset_*`, `sbs_galata_sunset_*` (before left, after right). All looked at with the image viewer, not only the metrics.

Causes found and what changed:
- **Sunset read as night (City, Maslak, both presets).** Sun 6 degrees and almost behind the camera's gaze (azimuth 28), blue-violet ambient, windows and neon
  near night strength: the street canyon sat in blue shade. `TimeOfDay._make_sunset`: sun 13 degrees, azimuth 100 (from behind and the side, so the facades the
  driver looks at are lit gold), energy 3.0, warm sun colour, warm-neutral ambient (energy 1.2), hotter horizon and gold fog, ACES white 4, windows 0.45,
  neon 0.35, far skyline tint 2.2 and impostor 1.1 (far towers catch the light instead of standing as dark cut-outs), road brightness 1.2 (was 0.8). Sky shader unchanged.
- **City night Low pale patch and black wedge (the "ground plane showing through" guess was wrong).** Hiding `Road/ground` did not isolate it; hiding
  `LampPools` removed the patch completely. Cause: `CityBuilder._build_lamp_pools` put a flat 36 m additive quad at the centreline height under each lamp. On the
  climb after the start (centreline y 0 to 3 m) the road rose through the quad: the quad showed only where it was above the asphalt (pale, hard edged), the road
  showed black where it was above the quad. Fix in the builder: each pool quad is tilted to the road pitch (8 samples = 16 m span), lifted 0.10 m, radius 18 to 10 m,
  strength 0.3 to 0.17, tint toned (warm 1.0,0.64,0.34 to 0.95,0.70,0.48; cool 0.86,0.9,1.0 to 0.78,0.76,0.74). Two intermediate tries were rejected after looking:
  tilt alone with strength 0.3 gave a flat lavender sheet with the same wedge; a 0.4 m lift gave the sheet without the wedge; a warm tint at 0.28 gave an orange-brown sheet.
  Pools stay 2 draws for the lap (City Low night 185 draws / 219k prims in `tod_tracks` COUNTS, round 3 was 181 / 217k range).
- **Bogaz night Low orange sheet.** Same code (the Bogaz scene uses CityBuilder): the 18 m warm pools overlapped into an orange-brown sheet. The smaller, weaker, less
  saturated pools give dark asphalt with soft lamp pools (`sbs_bogaz_night_low.jpg`). Maslak night Low gets the same change: road readable, no patches.
- **Night skies purple.** Blue mid colour plus orange glow mixes to mauve. `night_sky.gdshader`: new `sky_saturation` 0.62 applied before the moon, default glow
  colour from violet (0.20,0.09,0.25) to warm (0.24,0.15,0.09) (Maslak had no override). City and Bogaz now read slate-navy.
- **Maslak day road dark and flat.** `TimeOfDay.ROAD_LIFT` (new, keyed by track scene file and hour): Maslak day asphalt x1.5 on top of the day 1.2. The asphalt texture and cracks now read. (Superseded 2026-12-03: ROAD_LIFT and the sRGB road tint are gone; `TimeOfDay.ROAD_TONE` is the one linear table, the old x1.5 on top of 1.2 had become x3.87 in linear light.)

Clipping check (share of pixels with luma >= 250, whole frame incl. HUD, round 3 / now): City day High 0.66 / 0.61, Low 1.13 / 1.24, Maslak day High 0.66 / 0.67, Low 0.90 / 0.90,
sunset and night frames of City and Maslak equal or lower (e.g. City sunset High 0.25 / 0.20, Maslak sunset Low 0.10 / 0.05). City day Low +0.1 points is frame noise (rivals and HUD digits
differ, the day preset is unchanged). Day presets were not touched except the Maslak road lift. Bogaz sunset High 0.12 / 0.23 (still far below day).

Verdicts (full-size look): City sunset High and Low PASS (golden hour, lit right-hand facades, readable road; High keeps dark cast shadows on the road), Maslak sunset High and Low (partial in Rev 8, fixed in Rev 9),
City night Low PASS (patch and wedge gone, asphalt readable, foreground still dark by design), Bogaz night Low PASS, Maslak day High PASS, night skies PASS (not purple).
Bogaz and Galata sunset share the preset and were re-shot: both stay warm and readable (Galata sunset clipping 0.73 / 0.13 High).

Not fixed: the violet car underglow patch under the player car at sunset High (vehicle lane); High sunset road in tower shade is still very dark under shadows (shadow lift not
tuned to avoid flattening the sun); pools are still a flat additive card (no light on the wet texture), so lamp pools do not mirror neon; Medium preset not shot.
Galata route files untouched; its sunset and night frames change only through the shared preset and the night sky shader.

## Revision 9 (round 4 fix stage, lane sunset-low)

Review of Rev 8 answered. Desktop RTX 5060 Ti only. Frames: `evidence/screens/r4_sunset_low/after/` (re-shot, 1280x720 JPG) and `sbs_*.jpg`; the `before/` folder was removed (it duplicated round 3 frames already under `evidence/screens/tod_tracks`; the sheets carry the before row).
- **Maslak sunset (was wrongly PASS in Rev 8).** Cause: far towers use `M_ImpostorAtlas`, whose window glow followed `window_scale` (0.45), not `skyline_scale`. New `TimeOfDay.impostor_glow` (sunset 0.04; negative = follow `window_scale`, so day and night are unchanged). `ROAD_LIFT` now also has Maslak sunset x1.5. Re-shot and looked at full size: far towers no longer show night window grids, the road is mid grey with texture, near facades are lit warm. Verdict: Maslak sunset High and Low PASS (golden hour). Remaining: far towers are plain grey cut-outs and some left-hand near facades are in shade.
- **City Low before/after not the same moment (review finding).** Before re-shot at a9efe9ee (`sbs_city_low.jpg`). The moments are still not identical: before 10.03 s and 146 km/h, after 9.85 s and 155 km/h (the shot is taken 10 s of wall clock after GO and the autopilot speed differs run to run), about the same stretch of the climb. The night patch and wedge are clearly present before and absent after. Clipping share luma>=250 on this re-shot pair (before / after): City Low day 1.24 / 1.21, sunset 0.23 / 0.16, night 0.55 / 0.46. The Rev 8 "1.13 / 1.24, frame noise" claim is withdrawn: the round 3 figure came from other frames; like for like the Low day share did not rise.
- Other pairs (before from round 3 JPG, after from PNG, so about +-0.03 noise): City High day 0.62 / 0.58, Maslak High day 0.64 / 0.66, Maslak Low day 0.91 / 0.91. Maslak night High 0.43 / 0.50 (night only, small lit signs; the day grade is untouched).
- **Night sky.** `sky_saturation` 0.62 lowered to 0.45. Bogaz night High re-shot: slate navy with a warm horizon, no indigo-violet seen. The claim is limited to the City, Maslak and Bogaz High frames looked at.
- Tests: `test_time_of_day` gained asserts for impostor_glow at sunset and the Maslak road lift (sunset x1.5, night x1.0). The `city_builder.gd` comment is corrected (warm sodium default).
- Not fixed: Maslak far towers read as grey blocks at sunset; Bogaz sunset and Galata not re-judged beyond the shared preset; no iPhone numbers.

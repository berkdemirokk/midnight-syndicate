# Race paint: white bonnets by day, beige bonnets at night

Final production 2026-12-14, branch `final/racepaint` on top of `95197dfb`.
Every frame here came from the capture harness on the development PC (Windows 11, RTX 5060 Ti, Godot 4.7.2,
Mobile renderer, 1920x1061, preset High unless Low is named). Paint in every frame: the race default candy red
`#8E0F1E`. Track: Ortakoy / Bogaz, the `car34` and `hero` cameras of the `ortakoy_benchmark` scenario.

## Sheets (left = HEAD 95197dfb, right = this branch; same camera, same frozen frame, same size)

| file | what it shows |
|---|---|
| `day_car34_aurelion.jpg`, `day_car34_lumessa.jpg`, `day_car34_kagero.jpg`, `day_car34_vantaro.jpg` | the four cars, race day, car34 close-up at full size (1:1 crop) |
| `aurelion_hero_sunset_night.jpg` | Aurelion: day chase view, sunset car34, night car34 (half size, whole frame) |
| `day_hero_four_cars.jpg` | the four cars, day chase view (top row HEAD, bottom row this branch): next to no difference |
| `sunset_hero_full_size.jpg` | Aurelion, sunset chase view at full size: the clipped patch on the left haunch |
| `night_car34_full_size.jpg` | Aurelion and Lumessa, night car34 at full size |
| `garage_pair.jpg` | garage, Aurelion front and Lumessa close-up: no difference |
| `diagnosis_which_term_floods.jpg` | HEAD only, one term switched off per frame (day row, night row) |

## The cause, as measured

The working theory in the brief was that the street mirror (the panorama added as emission) floods the top panels.
That is true at night and false by day. Each row below is the same frozen frame at HEAD with one term switched off.

Day, Aurelion, car34, bonnet patch 60x40 px at (1250,520); display values 0-255:

| frame | R / G / B | share of the patch at white |
|---|---|---|
| HEAD | 255 / 252 / 246 | 75 % |
| street mirror off (`strength` 0) | 255 / 251 / 246 | 74 % |
| clear coat off | 255 / 252 / 247 | 77 % |
| sky reflection off | 255 / 252 / 247 | 75 % |
| all three off | 255 / 252 / 246 | 76 % |
| the scene's rim light off | 255 / 252 / 246 | 75 % |
| **sun hidden** | **129 / 45 / 68** | **0 %** |

By day the sheet is the sun's own specular highlight, nothing else. The mirror's emission on that bonnet is small:
picture (sky band 0.14 to 0.50 linear, p95 0.7 to 0.97) x (1 + highlight 0.35) x strength 0.32 x Fresnel weight gives
about 0.05 to 0.25, 0.43 at the most, far under its cap of 1.2 and under the tonemap white of 6. It is the same before
and after this change (the tint is off by day).

Why the sun floods: sun energy 3.0, paint roughness 0.26, metallic 0.7, clear coat 0.35. A GGX lobe that sharp peaks in
the tens to hundreds, and its tail stays above white for about 7 degrees of normal round the mirror direction. From
the low close-up camera a wedge bonnet mirrors the sun to the lens, and nearly all of the panel lies inside that
tail: one clipped sheet whatever the paint. The Aurelion and the Lumessa have the flattest bonnets, so they were
worst; the Kagero and the Vantaro curve out of the tail sooner.

Night, Aurelion, car34, bonnet patch 60x40 px at (1300,560):

| frame | R / G / B |
|---|---|
| HEAD | 184 / 135 / 95 (beige) |
| **street mirror off** | **48 / 0 / 0** |
| sky reflection off | 184 / 135 / 95 |
| moon hidden | 182 / 135 / 94 |

At night it is the mirror: at a grazing angle its Fresnel weight is near 1 (`0.12 + 0.88 * (1 - n.v)^3`), strength is
0.55, and the picture it adds is the lamps' warm colour, untinted. On the bonnet it is nearly all of the light
(display-linear 0.48 / 0.24 / 0.11 with it, 0.03 / 0 / 0 without).

## What changed

- `game/shaders/car_paint.gdshader`
  - `sun_glare` (default 0 = off): a `light()` function writes out the engine's own direct lighting (Burley diffuse,
    Schlick-GGX base lobe, clear coat lobe, rim) so that the sun's highlight can be shaped. For directional lights
    with `sun_glare > 0` each lobe goes through `x -> knee * ln(1 + x / knee)` (near linear well under the knee, a
    logarithm above it), taken on the brightest channel so the hue stays (knee 0.5: 0.1 -> 0.09, 0.5 -> 0.35,
    6 -> 1.28, 100 -> 2.65), and the base lobe uses the
    paint's own reflectance without the grazing rise to white. The highlight keeps a bright core and gets a falloff
    that carries the paint's colour. Lamps (omni, spot) are never compressed.
  - `mirror_tint` (default 0 = off): that share of the street picture is multiplied by the paint's colour normalised
    to its brightest channel. For the candy red at 0.6 the picture's channels are scaled by 1.00 / 0.41 / 0.43. White,
    silver, grey and black paint are not changed by it (their normalised colour is 1 / 1 / 1).
  - No new pass, texture or light. Two uniforms, one function, in the same single pass.
- `game/vehicles/noctra_sable/car_materials.gd`: `STREET_TINT = 0.6`; `layer_paint` takes `tint` and `sun_glare`
  (both default 0) and hands them to the shader.
- `game/world/time_of_day/time_of_day.gd`: new per-hour field `car_sun_glare`.
- `game/race/race_scene.gd`: the one `layer_paint` call passes `STREET_TINT` at night and `tod.car_sun_glare`.
- `game/tests/test_car_paint_glare.gd`: new, four tests (per-hour values, `layer_paint` passes both and leaves them
  off by default, the shader's defaults are 0, a race by day, at sunset and at night hands both to its car; the last
  one was seen to fail with the two arguments taken out of the race call).

`car_paint.gdshader` has one production caller, `layer_paint` from the race. The garage (StandardMaterial3D and its
probe) and the menu showroom (`set_reflection`, `car_reflection.gdshader`) do not go through it.

## Per-hour values, old -> new

| value | night | day | sunset |
|---|---|---|---|
| `TimeOfDay.car_reflection` | 0.55 -> 0.55 | 0.32 -> 0.32 | 0.30 -> 0.30 |
| `TimeOfDay.car_reflection_highlight` | 0 -> 0 | 0.35 -> 0.35 | 0 -> 0 |
| `TimeOfDay.car_sun_glare` (new) | none -> 0 (off) | none -> 0.5 | none -> 0.5 |
| street mirror tint in the race call (new) | none -> 0.6 (`STREET_TINT`) | none -> 0 | none -> 0 |

Unchanged constants: `MIRROR_MAX` 1.2, `STREET_STRIP` 1.6, `STREET_ROAD_DAMP` 0.35. No existing test pin was retuned.

## Bonnet numbers, HEAD -> this branch

Day car34, same patch as above (Aurelion): 255 / 252 / 246 with 75 % at white -> **255 / 159 / 144 with 0 % at white**.
Other knees rendered on the same frame: 0.7 gives 255 / 169 / 153, 0.4 gives 255 / 151 / 138, off gives 255 / 252 / 247
(75 % at white). 0.5 was taken as the middle; the three differ little.

Day car34, bonnet rectangle 650x280 px at (1000,420), which also holds the lamps, the emblem and panel lines:

| car | pixels at white (all channels > 250) | pale pixels (min channel > 200) | mean R / G / B | p95 luma of the car crop |
|---|---|---|---|---|
| Aurelion `bosfor_yildirim` | 20.3 % -> 0.7 % | 31.1 % -> 5.2 % | 175 / 136 / 133 -> 175 / 96 / 95 | 254.7 -> 227.0 |
| Lumessa `kestrel_vanta` | 12.8 % -> 2.1 % | 23.5 % -> 5.0 % | 190 / 122 / 123 -> 190 / 77 / 85 | 237.3 -> 220.7 |
| Kagero `noctra_sable` | 3.3 % -> 0.6 % | 11.7 % -> 2.7 % | 181 / 98 / 98 -> 181 / 64 / 72 | 227.7 -> 208.7 |
| Vantaro `kestrel_revenant` | 10.8 % -> 1.6 % | 21.1 % -> 7.7 % | 193 / 114 / 116 -> 190 / 79 / 88 | 236.7 -> 227.7 |

The red channel of the rectangle moved by 3 levels at the most: the panels did not get darker, they got their colour
back.

Night car34 bonnet patch: Aurelion 184 / 135 / 95 -> **177 / 72 / 52**; Lumessa (patch at 1400,600) 171 / 120 / 87 ->
165 / 68 / 54. Other tints rendered on the Aurelion: 0.4 gives 181 / 97 / 68 (still copper), 0.8 gives 172 / 37 / 34
(the paint's red, but the warmth of the lamps is gone and the bonnet looks flatter).

Sunset: the car34 frame is the same as with the knee off (0.08 levels mean difference). In the chase view the low sun
clipped on the left haunch: rectangle 130x60 px at (830,660), 14.2 % of it at white -> 1.7 %.

Day chase view, car region 580x340 px at (700,560), pixels at white: Aurelion 0.0 % -> 0.0 %, Lumessa 0.5 % -> 0.0 %,
Kagero 0.4 % -> 0.3 %, Vantaro 1.1 % -> 1.0 %; pale pixels 6.5 -> 5.6 %, 7.8 -> 6.6 %, 5.6 -> 5.0 %, 6.5 -> 5.2 %. The
cars did not flood from behind at HEAD and the change is hardly visible there.

Garage, before against after, mean absolute difference of the whole frame in levels of 255: Aurelion overview 0.003,
front 0.007, side 0.005, rear 3/4 0.006, close-up 0.004; Lumessa 0.002, 0.003, 0.001, 0.001, 0.000.

Desktop frame time of the stock benchmark (not a phone number): day car34 2.238 -> 2.244 ms, night car34 2.470 ->
2.497 ms, draw calls 80 -> 80 and 131 -> 131.

## What the frames look like

- Day: all four bonnets are candy red with a light-to-dark gradient and a pink-white highlight with a core and a
  falloff. The bonnet emblems, which had drowned in the sheet on the Aurelion and the Lumessa, are visible. Flanks,
  glass, wheels and the mirrored street in the doors are as before; the paint is not matte.
- Sunset: car34 unchanged; the clipped patch on the haunch in the chase view is a soft highlight now.
- Night: the bonnets read copper-red instead of beige. The mirrored street (the waves on the bonnet), the fender
  highlights, the light strips on shoulders and sills and the rain beads are still there.
- Low preset, night and day: looked at, same result as High.

Low at night uses the paint's rim term (`set_edge_sheen`). The first version of `light()` took the light's colour
without its attenuation there and was 60 to 80 levels too bright on those pixels. Fixed before the commit and
measured again with both knobs off: +0.5 and -0.5 level against HEAD on the rim pixels (Aurelion, Lumessa).

## What is still not right

1. The day highlight is still pale at its core (red channel at 255, green and blue near 150 on the Aurelion), so the
   bonnet reads lighter and pinker than the flanks. It is a highlight now, not the deepest red of the paint.
2. Day chase view: the rear deck sits in the sky's sheen, pale pink, before and after. That is not the sun's lobe and
   this change does almost nothing there. Not white, but lighter than the paint; left as it was.
3. Night: 40 % of the mirror keeps the lamps' colour on purpose, so the bonnet is copper-red, not pure candy red. The
   light strips are part of the mirror picture and take the tint too (pale pink -> red-pink). The brightest pixels of
   the night car are lower: p95 luma of the car crop 134.7 -> 112.7 (Aurelion), 139.0 -> 116.7 (Lumessa).
4. The written-out lighting is not bit-identical to the engine's by day. With both knobs at 0 the frame differs from
   HEAD by 0.6 to 0.7 levels mean in the car crop (run-to-run noise at HEAD: 0.3), about +0.5 level on average and 1
   to 3 levels on highlight tails. At night it is inside the noise (0.27 to 0.55 against 0.62). It does not matter for
   the shipped day (the knee is on); it matters only to someone who turns the knee off and expects the old frame.
5. Only the candy red and only Ortakoy were rendered. White, silver, black and the garage's other finishes were not
   rendered in the race with this change. By the formula the night tint leaves white, silver, grey and black alone;
   the day knee acts on every paint and every finish.
6. The menu showroom was not rendered. Its code path is untouched (see above); the garage was rendered and is
   identical.
7. No phone measurement. The desktop frame time did not move; what a custom `light()` costs on an iPhone GPU is not
   known until it is measured there.

## How the frames were made

A temporary capture scenario (not committed) loaded the real race the way `ortakoy_benchmark` does, froze it and took
that scenario's `car34` and `hero` cameras, so that before, after and every variant are the same frame. "Before" is
the same scenario on the files of `95197dfb`. Variants set uniforms on the live paint materials or hid one light. The
stock `ortakoy_benchmark` (not frozen) and `garage_aaa` were run before and after as a cross-check; the stock
after-frames agree with the frozen ones (0.4 levels mean by day, 0.7 at night in the car crop).
Eleven GPU runs in all, 33 to 104 s each, one at a time through the shared runner. Raw PNGs are outside git.

## Tests

`--only=test_car_paint_glare,test_car_materials,test_car_paint_surface,test_garage,test_garage_aaa,test_garage_boards,`
`test_garage_camera_framing,test_garage_fit,test_garage_framing,test_garage_look,test_garage_photo,test_garage_screens,`
`test_garage_view_clear,test_paint_finish,test_race_scene,test_time_of_day,test_ui_garage_brand,test_ui_garage_preview`

Before the first edit (without the new file): 108 tests, 0 failed, exit 0. After, on the committed state: 112 tests,
0 failed, exit 0 (the 108 and the four new ones). `py -3.10 tools/asset_factory.py validate`: 1779 records, 0 failing.

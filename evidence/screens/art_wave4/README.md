# Wave 4 art: car paint in one pass, per-house Bogaz facades, glossy garage stage (branch `wave4/art`)

Machine: NVIDIA GeForce RTX 5060 Ti, Windows 11, Vulkan, Mobile renderer, desktop GPU. Nothing here is an iPhone number.
All frames are real GPU captures through `tools/ui_capture.py`, `lighting_valid: true`, `software_renderer: false`.
Before = HEAD `ed3383d7` (clean tree), after = this branch. Sidecars (`*.json`) sit next to every PNG; the `render` blocks are
in `render_blocks.txt`. Race frames: `tod_tracks --only=bogaz:night` (real race scene, autopilot, 5 rivals), 10 s / 6 s / 24 s
after GO (`--at=`), High on the desktop profile and Low with `--preset=low --phone-profile`. Garage: `garage`, `garage_premium`.
Naming: `before_*` / `B_*` = before, `A_*` = after (final code), `sheet_*` and `crop_*` = before left, after right.
The autopilot race is not frame-deterministic: rival and car positions differ a little between runs.

## What changed

1. **Layered car paint, one pass** (`game/shaders/car_paint.gdshader`, `CarMaterials.layer_paint`, `race_scene.gd`).
   The race car paint (player and rivals) is now one ShaderMaterial: base coat with candy depth (coloured paint is deeper
   face-on, white and silver keep their value), the engine's clear-coat lobe over the flake-roughness base lobe, rim sheen,
   rain beads, and the street panorama mirror (Fresnel weighted, street-light strips) folded into the same draw. Until now
   the mirror was a second draw of the whole body: it doubled the paint primitives, which is why Low had no mirror at all
   (art_hero_car README: Low peak 229,006 of 230,000). Low now has the street in its paint.
   An object-space metallic flake exists in the shader and is **off** (`PAINT_FLAKE_STRENGTH` 0): at race distance a flake
   is under a pixel, at garage distance it read as sandpaper on the fender, and on creases it speckled white (both
   captured and rejected).
2. **Bogaz facades, per house** (`photo_facade.gdshader`, `photo_fronts.gd`). Every placed house carries its own id in
   UV2.x (16 bodies per picture house, neighbours never share an id; same triangle count). The shader seeds from it:
   wall (brick, painted render in an Istanbul palette of ochre / terracotta / cream / sage / blue-grey / ox-blood, or timber
   boards in yali tones), window module (pitch 2.0-3.2 m, width, height, round arch or flat head, smaller top floor), open
   or closed shutters in green / brown / blue, bay windows (cumba: timber box on corbels, three lit panes, shaded facets),
   balconies, lit-room share per house (0.25x to 2.2x) and lamp colour (amber, warm white, a few TV blue), cornice with
   dentils and the shadow under it, and a ground floor of either lit shop windows with fascia signs and awnings or arched / timber doors and roller shutters (only the arched doors are in view in the captured frames; the shop variant sits on side walls behind the barrier and was not looked at on screen).
   The photographed street faces get a per-house paint tone and a per-house lit level and lamp colour. Dark panes no longer
   glitter with probe stars (the brick relief was applied to glass). Pure arithmetic: no geometry, no texture, early out
   under three pixels.
3. **Codex lighting recovery** (`git diff 894969b9 b0f86825 -- game/world game/devtools/scenarios/tod_tracks.gd
   game/tests/test_lamp_pools.gd`): the whole diff is 4 files and all of it fits, so it is all taken: `lamp_pool_lift_m`
   (0.10 default, 0.18 on Bogaz: the lamp-pool quads sank into the crowned road), the `--diag-*` switches of `tod_tracks`
   and the lamp-pool test. Lamp pools exist on Low and Medium only (High returns early), so this is a Low-night fix with no
   visible effect on High. One change to the Codex test: the height assertion is skipped when the headless dummy renderer
   keeps no multimesh transforms (it read 0.0000 on every headless run); the lift value itself is still asserted.
4. **Garage stage** (`ui/garage/garage.gd`). Medium/High: the turntable plate is now a polished graphite stage with the floor's
   planar mirror (lifted to the plate top so tyres touch their reflection, plate kept out of the mirror view): the car, the
   wheels and the ceiling strips reflect in it. Low (no mirror): a dark stage with a lit pad under the car and a falloff
   to the rim instead of a flat grey disc. Paint tab, rear 3/4, front and the other cars: same stage.
5. **Road**: looked at on High and Low (cobbles at t24 and t6, wet asphalt at t10): both already read as wet stone and wet
   asphalt in the chase view. Not changed.

## Rejected by looking at the frames
- Metallic flake in the race and garage view (sandpaper on the fender, white speckle on creases): off.
- Candy depth 0.3: the red went dark maroon next to the golden bright red. 0.14 kept.
- Converting the garage car's paint to the new shader (depth only, no flake): richer blue, but `test_garage` asserts a
  StandardMaterial3D paint without a second pass; reverted, the garage car keeps its probe-lit paint.

## Budgets (gpu_verify `--tracks=bogaz`, `evidence/screens/art_wave4/gpu_verify_AFTER_bogaz.md`, 20261204_194456)
Chase view 10 s after GO, phone profile: Low night 203,667 prims / 200 draws (budget 230,000 / 230), Low day 207,417 / 195,
High night 353,776 / 341, High day 313,351 / 284 (budget 450,000 / 500). All PASS.
Same scene, same view, before vs after (sidecars): High desktop 543,383 -> 475,303 prims (-12.5 %, draws 351 -> 346);
Low phone 216,186 -> 205,567 (-4.9 %, draws 203 -> 208, +2.5 %, rival placement differs run to run). Facade-only frames (t24):
193,890 -> 195,781 / 142,003 -> 141,769, same bodies, same triangle count.
`car_launch` Bogaz is over budget before and after (the race-start AI change another agent is fixing): HEAD Low 257,460 / High
546,725 (`gpu_verify_BASELINE_HEAD_ed3383d7_launch.md`), after Low 257,024 / High 480,149. High launch peak -12 %, Low unchanged
although Low now has a mirror. Frame times in the sidecars are noisy (two other agents render on the same GPU, gpu_verify takes
no lock); no performance claim is made from them. The new paint shader is more ALU than StandardMaterial3D on a body that covers
about a fifth of the frame: **not measured on any phone**.

## golden_compare (tripwires, `golden_compare_after.txt`, High, `evidence/golden/manifest.json`)
All five garage goldens were RANGE_BROKEN before this wave (the garage moved on since 11-29) and still are; bogaz night:
car luma_mean 0.263 -> 0.257 (golden 0.202), city region 0.089 -> 0.085 (golden 0.298: the skyline lights of the 11-28 frame
are gone, not touched by this wave), road_near and sky unchanged. Garage regions that include the plate are darker now
(door 0.254 -> 0.133, front_wheel 0.312 -> 0.164, paint_tab car 0.206 -> 0.131): that is the intended dark glossy stage, the
golden had a grey disc. Needs the owner's eye (or a re-baseline) before the garage ranges mean anything again.
By eye against `golden_bogaz_night.png`: the golden car is a brighter, more saturated red than ours before and after; the
current night look has a darker, browner body (warm street mirror and underglow). Not fixed here.

## Files
`sheet_race_{high,low}_t{6,10,24}_before_after.jpg`, `crop_car_{high,low}_t10_before_after.jpg`,
`crop_facades_{high,low}_t24_before_after.jpg`, `sheet_{city_day_high,maslak_night_low,bogaz_day_low}_before_after.jpg`
(other tracks and day: paint changed there too, no regression seen), `sheet_garage_{high_overview,high_rear34,low_overview}_before_after.jpg`,
`sheet_garage_premium_other_car_before_after.jpg`, golden copies `golden_*.png` (read from git, not edited).

## Honest assessment
Low is the clear win: the car has a real clear coat reflection and the city is distinct per house. High car: the same
street mirror as before, now cheaper and slightly deeper; a viewer will not call it a different car. The facades are
better varied (arches, shop fronts, bay windows, different paints) but they are still painted on flat walls: no
relief, no real cumba depth. The garage High stage is the biggest single step. Remaining weak: the licensed body's crease
normals still show as bright crumple lines under the mirror, the brown/dark garage room, the road is unchanged, and the
night red is browner than the 11-28 golden.

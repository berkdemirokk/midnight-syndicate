# Flagship car look, round 2: the garage as a photo studio

Branch `final/carlook`, 2026-12-14. Cars: Aurelion (`bosfor_yildirim`), Kagero (`noctra_sable`),
Lumessa (`kestrel_vanta`), Vantaro (`kestrel_revenant`). Regression cars: Ironclad (`arden_bruiser`),
Flux R (`bosfor_serce`).

Every sheet in this folder is built from two capture passes only: the round 2 baseline (taken before
any edit of this round) on the left and one final pass (taken after the last edit) on the right.
Machine: Windows 11 desktop, RTX 5060 Ti 8 GB, Godot 4.7.2, Mobile renderer, preset high. These are
desktop renders, not iPhone renders.

| Sheet | What it shows |
|---|---|
| `garage_r2_aurelion.jpg`, `_kagero`, `_lumessa`, `_vantaro` | front, side / rear 3/4, overview at 1920x1080 (`garage_aaa`), cropped to the car |
| `garage_r2_regression_ironclad.jpg`, `_flux_r` | the same four views of the two regression cars |
| `garage_r2_rear34_four_sizes.jpg` | rear 3/4 with the HUD at 1920x1080, 1334x750, 2556x1179, 2048x1536 (the red prop) |
| `race_r2_flagships.jpg` | one race frame per flagship (Ortakoy, day, `car34`) |

## What was wrong, and the rule behind the fix

The garage paint takes its gloss from one reflection probe. It has no box projection, so a mirror
direction on the car is a direction in the probe's picture. Two facts decide everything:

1. A lying panel (bonnet, roof, deck) is seen at a flat angle and mirrors the side of the room
   opposite the camera. At a flat angle every paint mirrors white, whatever its colour. A wide light
   on the far side of a view therefore floods the top of the car. That was the silver Aurelion front,
   the lavender Kagero bonnet and the pink Vantaro wing.
2. A standing panel (door, tail) is seen square on and mirrors the camera's own side in the paint's
   colour. The flanks of the low cars lean under and mirror the floor.

The four views are fitted per car and per screen size by `garage_framing.gd`. Measured: pitch 4 to 6
degrees; the camera stands at bearing 180 (front), 90 (side), 26 to 72 (rear 3/4) and 237 to 254
(overview), where 0 is behind the car and 90 is its right. The first passes of this round assumed
other angles and lit the wrong places. The far sides of the four views carry no wide light
now, only thin strips, which can draw a line but cannot flood a panel.

A headless predictor (the real garage scene, the fitted poses, a software raster of each LOD0 body
and a lookup of the probe's pieces) was used between capture passes to find which piece of the studio
a flooded panel mirrored. It was a temporary tool and is not in the repository.

## What changed, with the values

`game/ui/garage/garage.gd` (lights, probe, material call only):

| Value | Before | Now |
|---|---|---|
| `FILL_ENERGY` | 0.4 | 0.22 |
| `FILL_PITCH_DEG` | -30 | -38 |
| `RIM_ENERGY` | 1.0 | 0.3 |
| `RIM_SPECULAR` | 0.55 | 0.0 |
| Probe cull mask | the room without a few layers | its own studio pieces only (`PROBE_ONLY_BIT`) |
| Probe ambient | its own blurred picture | constant `(0.12, 0.125, 0.14)` |
| Probe floor | 26 m, level 0.22, bright under the car, dimmer at the rim | 160 m, level 0.7 at the horizon, 0.37 of that under the car, one unlit corner at bearing 148 +/- 30 (level 0.22) |
| Overhead strips | three, 0.9 x 10 m, energy 1.6 | one, 1.0 x 5.0 m over the nose half (`z -1.5`), energy 1.4 |
| Side line strips | none | two, 16 x 1.3 m at `x +/-6.5`, `y 7.3`, energy 1.3 |
| Cross strips behind the car | none | two, 6 m wide, 0.4 and 0.45 m high, 24 and 44 degrees above the horizon, energy 1.0 and 1.2 |
| Light bank | none | one at bearing 312 +/- 27, 3.6 m high, energy 0.8, rising from the floor |
| Shell liner | none | `CarMaterials.add_shell_liner(car)` in `_spawn_car` |

Key 1.35, key specular 0.3, stage 1.2 and probe intensity 1.7 are unchanged. Energies of the probe's
pieces are sRGB albedo values (1.4 is about 2.2 linear).

`game/ui/showroom/garage_workshop.gd`:

- The trolley jack moved from 2.8 m in front of the lift to under the lifted car
  (`LIFT_AT.x - 0.3, LIFT_AT.z + 0.5`). Its red handle was the pipe across the rear 3/4 frame.
- `LiftPool`: a flat 6 m additive square (alpha 0.16) became a round pool of radius 3.4 m that fades
  from alpha 0.3 to nothing. Its straight edge crossed the bottom of the tablet's rear 3/4 frame.
- `RimBack` light energy 6.0 to 1.0. It lit the flank the side and rear 3/4 views look at, flat.

`game/world/garage_set/showroom_set.gd`: the probe-only flank strips of round 1 are removed
(`FLANK_STRIP_*`, `_add_probe_flank_strips`). They were built in `attach_garage`, which nothing in
the game calls, so they never reached the garage.

`game/vehicles/noctra_sable/car_materials.gd`:

| Value | Before | Now |
|---|---|---|
| `PAINT_CLEAR` | 0.5 (round 1) | 0.35 |
| White paint | value held at 0.74 (`pearl_white`) | colour untouched; metallic times `WHITE_PAINT_METALLIC` 0.25 (0.7 becomes 0.175) for value above 0.92 and saturation under 0.08, blending out to value 0.8 and saturation 0.16 |
| Aurelion splitter (`SPLITTER_SATIN`) | tint `(0.06, 0.062, 0.068)`, roughness 0.62, specular 0.3 | tint `(0.42, 0.43, 0.46)` over the weave picture, roughness 0.7, specular 0.08 |
| Satin trim variant (`M_Trim#satin`, roughness 0.8, specular 0.16) | Kagero | Kagero and Aurelion (wing vent panels, intake surround) |
| Aurelion `M_LightFront` | opaque | drawn after the glass cover (`#under_glass`: alpha pass, priority 2) |
| `add_shell_liner` | none | the inside of the paint and trim shells in flat black, garage only |

The splitter was never pale because of its tint: its grey was the sheen of the rim light on a lying
panel, so the fix is the low specular. The "intake fins" were not fins: the licensed bodies have no
inner panels and back faces are culled, so the lens saw the lit floor through the intakes and
through the gap between tyre and arch. The liner closes those. It costs one more draw for each paint
and trim mesh of LOD0, in the garage only.

`game/tests/test_car_materials.gd`: one test added,
`test_white_paint_keeps_its_colour_and_loses_metallic`. No assertion was removed or loosened.

## What each car looks like now, and what it still lacks

Judged on the final pass.

**Aurelion.** Dark navy in all four views; at baseline the front and the overview bonnet were
silver. Splitter dark satin carbon with the weave visible, intakes black, soft highlight lines on
the wing crowns and across the bonnet, bright rims against dark tyres. What it lacks: a face. The
model has no headlamp units. It has two small lamp pods low at the nose corners (they now glow
through their glass covers) and a thin strip; the large shapes on the wings are vent panels, not
lamps, and are black now instead of pale grey. Headlamps with real depth need modelling, which this
lane did not do. The central intake is still a black void: the model has no grille or duct inside
it, and the liner only stops the floor from showing through. The default navy is very dark: with the HUD on, where the car is small, the body
reads close to black with highlight lines. The bonnet highlights follow the mesh's shading and are
slightly uneven. In the race frame the bonnet still clips to white under the sun, as at baseline
(the race look was left alone); the splitter is dark there too.

**Kagero.** The same blue in all four views; the lavender flood on the bonnet (front, overview) is
gone. In the rear 3/4 view the lower door is darker than the rest of the flank and a paler wedge
remains by the front arch: the flat-angle reflection of the far floor is damped, not gone. What it
lacks: its rims are dark by the car's own colour scheme, so wheel and tyre do not separate as bright
metal against rubber. The body is slab sided with large flat panels and hard creases; from the side
it reads low-poly, and no light changes that. The side glass is opaque black.

**Lumessa.** Clean white instead of grey-beige. Body pixels, median sRGB, baseline to final: side
(187, 182, 174) to (218, 215, 209), rear 3/4 (174, 178, 183) to (217, 215, 209), overview
(183, 181, 176) to (210, 206, 198), front (232, 230, 228) to (230, 228, 222); at most 0.2 % of body
pixels reach 250. What it lacks: form. The nose is a smooth bulb without a crease, the headlamps are
plain white capsules, the roof keeps the model's own dark taupe. A white body shows shape only by
shading and this one has little to shade. It still reads as the most toy-like of the four, because
of the body, not the light.

**Vantaro.** Deep metallic red with a highlight on the bonnet and bright chrome rims; the pink wash
and the silver bonnet of the baseline are gone. The best of the four. What it lacks: the flank is
faceted, and reflections break into shards along its creases in the side views. That is the mesh.

**Ironclad (regression).** Deeper blue. The highlight along the shoulder wobbles with the mesh. The
chrome bumper is harder than at baseline: black on top, white on its face, with a step in tone near
its middle, most likely where the unlit corner of the probe floor ends. The paint is better, the bumper is not.

**Flux R (regression).** Richer yellow with a fall from shoulder to sill instead of an even pale
yellow; the black bonnet stripes are black again. The front wing still shows blotchy shading in the
overview, as at baseline, with more contrast now.

**Race.** One frame per flagship, before and after: no visible change except the Aurelion's splitter
and intake surround, which are dark now. `car_paint.gdshader` was not touched.

**Red prop.** Share of saturated red in the lower 45 % of the rear 3/4 frame: 3.1 % (1334x750) and
3.3 % (1920x1080) at baseline, 0.0 % at all four sizes in the final pass. The front, side and
overview frames at the four sizes were looked at too: the jack is visible small in the background
under the lift in some front frames and crosses nothing.

## Not done, and known limits

- Item 8 (tail-lamp depth, darker glass, shut-line contrast) was not started.
- Aurelion headlamps: only what the model carries (see above).
- The probe is static and the studio is tuned to the four fitted views. Under free orbit a flank
  seen at a flat angle still mirrors the lit floor as a pale sheen, for example in the close-up pose
  from the front left.
- `PAINT_CLEAR` went back to 0.35 rather than being proven at 0.5: the baseline close-up showed the
  blotches on the Aurelion's bonnet at 0.5. The main menu frame of the final pass (1920x1080) was
  looked at and shows no blotches. The optional "metallic" finish (`FINISH_PARAMS`) still sets clearcoat 0.5; that value is
  older than round 1 and was not rendered in this round.
- The probe bank's ramp image is `FORMAT_L8`, which the renderer has no sRGB version of, so its ramp
  is read as linear light. It was judged as rendered and left; the probe floor uses `FORMAT_RGB8`.
- The frames with the HUD come from a temporary copy of the production branch's
  `ui_garage_sweep.gd` (this branch's copy has no `--views` and `--sizes`), run with this branch's
  HUD and framing code. The copy is not committed.
- `test_garage_boards.gd::test_boards_and_ceiling_clear_of_the_hud` fails on this PC's own player
  profile (board label "BOKS 2" behind the HUD head at 1334x750, upgrades screen, rear 3/4). The
  message is the same as before the first edit of this round, and the test passes from an empty
  profile, which is the CI condition.

## Tests, after the last edit

- Named list (26 test files), this PC's profile: 143 pass, 1 fail (the board test above), exit 1.
  Baseline before any edit: 142 pass, the same 1 fail.
- The ten `test_garage*` files from an empty profile folder: 45 pass, 0 fail, exit 0.
- Final capture pass: `garage_aaa` 30 shots, `ui_garage_sweep` views 20 shots, `ortakoy_benchmark`
  5 shots for each of the six cars, all with `errors=0`.

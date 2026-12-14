# Material fixes on the flagship cars (directive #036), branch final/matfix

Baseline: a670f264d. Every picture is an engine frame from the capture harness (RTX 5060 Ti, desktop, High preset),
cropped 1:1, left = baseline, right = this branch. Raw PNGs are not in git.

| Item | Result | Sheet |
|---|---|---|
| P0 Aurelion splitter and intakes | better: carbon in front of black trim, next to navy paint | aurelion_front.jpg, aurelion_overview.jpg |
| P0 Aurelion exhaust tips | better: two metal rings (added by the lead after the lane, see "Exhaust tips") | aurelion_exhaust_tips.jpg |
| P1 Vantaro rim | better: satin alloy, no white mirror patches | vantaro_wheel.jpg |
| P1 Lumessa rim | partly better: spokes stand off the disc; the disc is still a flat plate | lumessa_wheel.jpg |
| Kagero and Aurelion rims | unchanged, as intended | kagero_aurelion_wheels.jpg |

## P0 Aurelion (bosfor_yildirim)

What it was: M_Carbon on this car is the splitter, the intake louvres, the sills, the wing, the lamp surrounds and the
engine cover louvres (one surface, no UVs, weave by projection, slot `M_Carbon#satin`). Its tint SPLITTER_SATIN was a
0.42 sRGB grey over a weave picture whose mean is 0.037 linear: a diffuse of 0.005. With the sheen already taken away
(SATIN_SPECULAR 0.08) nothing was left to see, and the black trim behind the louvres (vertex colour 0.002) made one
black mass with it.

What it is:

| Value | Old | New |
|---|---|---|
| SPLITTER_SATIN (tint over the weave picture) | Color(0.42, 0.43, 0.46) = 0.15 linear, diffuse 0.005 | Color(1, 1, 1), diffuse 0.037 (0.016 to 0.07 across the weave) |
| SATIN_ROUGHNESS | 0.7 | 0.7 |
| SATIN_SPECULAR | 0.08 | 0.08 |
| M_Trim `#satin` of this car (roughness, specular) | 0.8, 0.16 | 0.8, 0.16 |
| M_Chrome of this car | metallic 1.0, roughness 0.08, part colours | the same (two trials reverted) |

The separation is by diffuse, not by sheen: the pale slab of this morning was the sheen, and a 4 % albedo cannot turn
pale with a little more fill. Garage frames, mean pixel value of 255: splitter in the front view 18 -> 33, the louvres
1.5 -> 9 (their bright tows 7 -> 41), the recess behind them stays at 1 to 2. The navy paint, lamps and glass read the
same values as in the baseline.

What is still not right:

- Exhaust tips. The fact sheet was wrong here: the two tips one sees under the number plate are not M_Chrome. They
  are part of the black M_Trim surface (node `trim`, vertex colour 0.002 linear, z -2.05 to -2.28). The M_Chrome node
  `exhaust` ends at z -2.01 and y 0.27: it is the silencer under the car, plus engine and cabin brightwork. Two trials
  on M_Chrome (part colours x4 at roughness 0.4 and metallic 0.75; x6 at 0.3 and 1.0) left the tips as they were and
  lit the hidden silencer as an orange slab under the bumper in the studio rear view, so both were reverted. The tips
  share one surface and one vertex colour with the intake surrounds, the grilles and the wing panels, and that
  surface is the one that showed pale grey patches with the default trim. A projection mask cannot tell the rear face
  from the front one. To give the tips a metal they need their own material slot in the GLB (an asset change) or a
  shader with a position mask on this car's trim. In the studio rear view the whole rear face is in shadow as well:
  the paint round the tips is black there too.
- The wing's top band in the garage rear 3/4 view sits right under the key light: its bright pixels went from 21 to
  86 of 255 (the lit floor is 101). It reads as a grey band without weave (the weave is edge-on there). The same
  holds for the three engine cover louvres. If that is too pale after the fill change, SPLITTER_SATIN is the one
  knob: 0.85 sRGB takes about 15 % off every carbon part, the splitter included.

## Exhaust tips (lead, 13:35 TRT)

No material value reaches the tips, but they are two separate tubes inside the trim surface (143 vertices each in LOD0,
65 in LOD1), and the surface is vertex coloured. `assets_src/vehicles/hero_reshape/aurelion_exhaust_tone.py` multiplies the
vertex colour of those tubes by 14 (0.012 -> 0.17 linear at the lip, darker inside, so their baked shade stays) and leaves
the discs in their bores black. It is the last "post" step of the car's build config. The two GLBs keep their size; 1716
and 780 bytes differ, all of them colour values (three channels of 286 and of 130 vertices): positions, normals and
indices are the same bytes, so this is not new geometry. LOD2 and LOD3 have no tips. At 24 the day sun made white rings
of them, at 14 they read as satin metal in the studio and as light rings in the day race.

## P1 rims

What the meshes are: every wheel is one M_Rim surface without UVs, so the brushed map gives one texel (0.92) and the
effective roughness was 0.36 x 0.92 = 0.33. Each mesh already carries a shade in its vertex colour (0.28 on the barrel
and the hub recess, about 1.0 on the spokes), so the barrel is darker than the spokes on all four cars.

Vantaro (kestrel_revenant): the wheel is one dished plate with petal windows. As plain silver (c0c0c0, metallic 0.88)
at roughness 0.33 it mirrored the floor and the lamps as near-white patches.

Lumessa (kestrel_vanta): the flat disc is not the barrel. The brake disc (M_BrakeDisc, node brake_*, vertex colour
0.16 linear) has 90 % of the rim's radius (0.275 of 0.307 m) and sits right behind the thin spokes; the 0.36 gunmetal
spokes had its tone. A depth shade on M_Rim would darken a barrel that the disc hides, so it was not built.

| Value | Old | New |
|---|---|---|
| CarBrands.MODEL_RIM kestrel_revenant | none (silver c0c0c0, metallic 0.88) | Color(0.56, 0.57, 0.59) = 8f9196, metallic 0.83 |
| CarBrands.MODEL_RIM kestrel_vanta | Color(0.36, 0.37, 0.39), metallic 0.63 | Color(0.70, 0.71, 0.73) = b3b5ba (0.60 in the first round, be91b5f11 raised it) |
| CarMaterials.RIM_ROUGHNESS_SATIN (new) | RIM_ROUGHNESS 0.36 (0.33 with the map) | 0.6 (0.55 with the map) |
| CarMaterials.RIM_SATIN_CARS (new) | none | kestrel_revenant, kestrel_vanta |
| RIM_ROUGHNESS, RIM_METALLIC, RIM_METALLIC_DARK, RIM_ANISOTROPY | 0.36, 0.88, 0.45, 0.75 | unchanged |
| rim_metallic(), set_rim_color() | | unchanged |

No shader, no texture, no extra draw call. Every other car keeps its rim.

What is still not right:

- Lumessa: the spokes now read in front of the disc in the garage and clearly in the studio, but the disc itself is
  still a flat dark plate that fills the wheel. The Kagero's disc is 0.05 linear, this one 0.16. The disc's colour is
  a vertex colour in the brake mesh, and the gold caliper is part of the same surface, so a darker disc is an asset
  change (or a per-car M_BrakeDisc tint that also dims the caliper). Not done: outside this task's files.
- Lumessa: its design sheet says gunmetal. The new default is a lighter satin alloy; if gunmetal has to stay, the
  disc has to get darker instead.
- Vantaro in the studio: the lower part of the dish is still the lightest area (the floor glow), soft now, not a
  mirror patch.

## Existing saves

The rim colour is stored per car in the save (setup "rim_color"). A car that already has a setup keeps its stored
colour: a Lumessa stays 5c5e63 gunmetal, a Vantaro stays c0c0c0 silver, until the player picks another rim. Only a new
setup takes the new model colour; rivals, the shop and the studio take it through CarLod. The satin lobe is not saved:
it belongs to the model, so both cars get it whatever colour the save holds, and the rim colour picker keeps working
on it (tests/test_car_materials.gd, test_satin_rim_cars_keep_their_lobe).

## Status of this lane (lead's note, 13:30 TRT)

The agent that made these changes was stopped by a usage limit after its third commit (be91b5f11) and before its
independent review. The lead looked at the sheets in this folder; tests and fresh frames of the merged tree are in the
merge commit. The Lumessa sheet shows the 0.70 rim.

## Tests

New in tests/test_car_materials.gd: test_aurelion_carbon_is_neither_black_nor_a_pale_slab (tint at least half of the
weave picture's grey, specular at most 0.1, roughness at least 0.6) and test_satin_rim_cars_keep_their_lobe. No pin was
changed.

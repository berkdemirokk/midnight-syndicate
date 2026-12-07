# District art targets, 2026-12-07 (lead art direction)

The owner's seven concept frames (`docs/art/refs_local/districts/0N_*.png`, untracked) are the art-direction standard for
STREET EMPIRE from today. They are concept art, not game assets: never used as backgrounds, textures or billboards. Every
gain must be real 3D geometry, PBR material, light or shader, and it is proven by a capture-harness frame before and after
(same camera, resolution and preset). Real car makes, brands and signs in the frames are not copied (clean-room).
iPhone budgets hold: Low draw calls <= 250 and the primitive caps in GRAPHICS_BENCHMARK.md. iPhone numbers: NOT RUN.

## What all seven frames share (the shared library, built once, used by all)

| # | Trait in the frames | Technical answer | Owner of the work |
|---|---|---|---|
| S1 | Wet dark asphalt with long vertical streaks of tail-light red and sodium amber, puddles mirror-sharp, dry patches rough | road shader: roughness break-up mask (puddle / damp / dry), reflection stretched along view-vertical (anisotropic blur of the planar mirror), streak strength per tod | shared tech lane |
| S2 | Shop windows show deep lit interiors (shelves, tables, mannequins, lamps) | interior-mapping shader (parallax room behind glass) fed by our own Blender-rendered room atlases, not photos, not AI | shared tech lane |
| S3 | Warm 2700 K lamp pools on pavement, deep blue sky, high contrast | lamp light cones as cheap decals/emissive pools on Low, real OmniLights on High; tod night grade | per district |
| S4 | Facade depth: cornices, balconies with iron rails, arched windows, awnings of fabric | kit_istanbul_modular families: balcony + rail module, arched window, fabric awning mesh | kit lane |
| S5 | Street furniture: black bollards (some lit), period lanterns, planters, cafe tables and chairs, banners, flags | shared props_real library, instanced | per district |
| S6 | Trees with warm uplight, climbing vines/bougainvillea | instanced tree meshes from CC0 models, uplight decal | per district |
| S7 | Skyline landmarks lit: bridge with red cable lights, mosque, tower | far-layer 3D silhouettes with emissive light strings | per district |

## Per district (README order: Ortakoy and Taksim first)

1. **Ortakoy / Bogaz (bogaz)**: waterfront road along the sea; lit baroque mosque with two minarets at the end of the
   promenade; suspension bridge with red cable lights over the water; stone quay with bollards and hanging chains; cafe
   terrace with red awnings, tables, flower boxes on the land side; sea reflecting the bridge and mosque in long streaks.
2. **Taksim / Istiklal (taksim)**: belle-epoque commercial facades (rusticated ground floor, arched shop windows, iron
   balconies with flower boxes, flags); red heritage tram on rails in stone paving; street-wide light garlands; a
   monument at the end of the vista; Galata tower on the far hill; lit bollards; crowds on both sides.
3. **Galata (galata)**: steep cobbled street climbing to the stone tower; old stone facades with bay windows (cumba) and
   iron balconies, vines and bougainvillea, lantern wall lamps, cafe tables on the step; race barriers and chevrons.
4. **Maslak (maslak)**: glass towers with lit floors and red/white edge light strips, a curved viaduct with lights,
   wide multi-lane wet road with concrete barriers, office lobbies with warm cove lighting and uplit trees, green
   direction gantry signs (our own text).
5. **Nisantasi (nisantasi)**: cream stone blocks, iron balconies, deep boutique windows with mannequins (interior
   mapping), patterned stone pavement, tall plane trees with uplight, lit black bollards, banners on lamp posts,
   bridge on the far hill.
6. **Dolapdere (dolapdere)**: workshops with open bays (cars on lifts, tool walls), metal roll-down shutters with
   graffiti, stained concrete and plaster, wall AC units, overhead cables, puddles and drain gratings, checkered pennant
   line, towers glowing behind the old blocks.
7. **Yildirim (yildirim)**: neighbourhood hill: apartment blocks with balconies, laundry, rugs, satellite dishes;
   corner kiraathane, bakery and kiosk with lit fronts; a stone fountain under a big tree; winding uphill road with
   curb paint; bunting; mosque and bridge on the horizon at dusk.

## Evidence

Before: clean main 08bc2379, `tod_tracks --tods=night,sunset`, High and Low, `evidence/day/districts/before/`.
After: the same command on the integration branch, `evidence/day/districts/after/`, plus a side-by-side sheet per
district. Each district lane looks at its frames next to its concept frame and iterates before it reports.

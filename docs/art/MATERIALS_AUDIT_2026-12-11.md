# Automotive materials audit, 2026-12-11

Scope: code and docs only. No asset, shader or Godot run was changed or made for this note, so every point below is a
reading of the code at 0a3a3b76 plus the defects named in `evidence/final_premium/QUALITY_SCORECARD_2026-12-11.md`
("wavy paint", "blown-out lamps", "flat look"). Each fix needs a real GPU A/B frame before it is accepted.
Files: `game/vehicles/noctra_sable/car_materials.gd` (CarMaterials), `game/shaders/car_paint.gdshader` (layered paint),
`game/world/time_of_day/time_of_day.gd`, `game/core/graphics_preset.gd`.

Public quality references (CSR2, CarX Street store shots and trailers) show the same five traits: one clean, unbroken
highlight line along each shoulder; a dark, deep body colour face-on that lightens only at grazing angles; reflections
that are softer on the flanks than on the bonnet; wheels with dark barrels and bright spoke faces; and lamps that read
as shaped light behind clear lenses, not as a glowing blob. The points below are measured against those traits.

## 1. Wavy reflections (P0)

Cause in the code: the street mirror in `car_paint.gdshader` reads the reflection along `n = normalize(NORMAL)`, the
interpolated vertex normal of the decimated licensed body (90000 / 28000 / 7000 tris caps in
`assets_src/pipeline/rebuild_vehicles.py`). The decimation leaves long thin triangles on bonnet and flanks; their
vertex normals fan out, and a mirror (blur capped at mip 1.6 by `REFLECTION_BLUR_MAX`) shows every fan as a ripple.
The clear coat lobe is a second mirror on the same normals: `PAINT_CLEAR` was cut to 0.35 for exactly this
(2026-12-04 note), which treated the symptom and took the lacquer depth with it.

Fix, in order of value:
1. Pipeline: before decimation, add a Weighted Normal pass (face-area weighting, keep sharp) and transfer the
   pre-decimation normals onto every LOD (Blender Data Transfer, custom split normals). This removes the ripples at the
   source and lets `PAINT_CLEAR` go back up to 0.8-1.0. Owner of the asset files: the integ-r4 lead.
2. Shader: read the mirror at a blur that grows with the screen-space normal change,
   `blur + k * length(fwidth(n))`, so a fan of normals reads soft instead of rippled; keep crisp on flat panels.
3. Weight the mirror by flank angle: `mix(0.6, 1.0, n_world.y)` so the bonnet and roof mirror sharper than the doors,
   as in the reference shots.

## 2. Plastic look (P0)

`PAINT_METALLIC` 0.55 with `PAINT_ROUGHNESS` 0.3 is a half-metal, half-dielectric base under a weak coat. With
`flake_strength` 0.0 (`PAINT_FLAKE_STRENGTH`) and `flake_nrm_scale` 0.035 there is nothing that breaks the base lobe,
so the body reads as one smooth satin plastic. Real metallic paint is a rough metallic base (0.35-0.45) under a strong,
sharp coat. Once item 1.1 lands: metallic base 0.7-0.8, base roughness 0.38, `PAINT_CLEAR` 0.9,
`PAINT_CLEAR_ROUGHNESS` 0.03, flake on at High/Medium (`PAINT_FLAKE_STRENGTH` 0.15; the shader already fades it out
under 1 px, so it does not shimmer). Solid finish keeps metallic 0 but gets the same strong coat.

## 3. Artificial white flares (P1)

Corrected on 2026-12-11. The first version of this note blamed the 6.0 clamp. That was wrong for races: every race panorama is a JPG (`street_pano_*.jpg`, at most 1.0 per channel), so that clamp never acts.

The real peak comes from the street-light strips. The night value at a grazing angle is (pano 1.0 + `STREET_STRIP` 1.6) x `car_reflection` 0.55 x Fresnel 1.0 = 1.43, which is above the night glow threshold of 1.3. Day stays below its threshold: (1 + highlight 0.35) x 0.32 = 0.43, against 2.2.

Fix, on branch fix/lamp-mirror-clamp: a new `mirror_max` uniform in `car_paint.gdshader`. Races set it to `CarMaterials.MIRROR_MAX` = 1.2, so the mirror on its own never blooms. The garage studio shader (`car_reflection.gdshader`, HDR softboxes) is unchanged.

The lamp specular on the clear coat (`PAINT_CLEAR_ROUGHNESS` 0.04, a near-mirror lobe) is the other likely source of white points. It needs a GPU A/B.

## 4. Flat rims (P1)

`M_Rim` is metallic 0.75, roughness 0.28 times a brushed map read through UVs. Most licensed GLBs have no usable rim
UVs, so the brushed map and the anisotropy (`RIM_ANISOTROPY`) collapse to one value and the spokes and barrel share one
flat shade. Fixes: the same object-space projection the carbon and tyre materials already use (`_carbon_weave`,
`_tyre_photo`) for the brushed map; a dark barrel from the vertex colour already present (`VERTEX_COLOURED` contains
`M_Rim`: 1 = main alloy, darker = barrel) by darkening the barrel further (x0.35) and raising its roughness; baked AO
in vertex colour from `assets_src/pipeline/bake_ao.py`, which exists and is not applied to the rims.

## 5. Glass (P2)

`GLASS_TINT` alpha 0.7 with `GLASS_RIM` 0.9 and `render_priority` 1: the rim term brightens every glass edge evenly,
which reads as a milky frame rather than a Fresnel reflection, and the alpha pass costs a sorted draw per car.
Fixes: `GLASS_RIM` 0.35; let the reflection carry the edge (metallic_specular `GLASS_SPECULAR` 0.3 -> 0.5 with the
streak map kept); on Low, opaque glass with albedo 0.02 and the same specular, no alpha pass.

## 6. Over-bright brake lamps (P1)

Done on branch fix/lamp-mirror-clamp: `REAR_BRAKE` went from 7.5 to 4.5, with a new test holding brake / rest at 1.8 or below. That contradicted the older gap-audit gate (test_gap_fixes.gd row 17: braking more than twice the rest level) and turned CI red. Corrected on fix/row17-brake: `REAR_BRAKE` is 6.0, the lowest round value above 2 x 2.8. `REAR_REST` stays at 2.8. The new test now caps the peak at 6.0, and row 17 keeps the separation floor. Night GPU acceptance is still open.

Lamp emission, computed from the lit LED cells: `tail_atlas_lit.jpg` red is 0.77-1.0 linear (p95 to max) x the multiplier x emission red 1.0. Before, braking was 5.8-7.5, which is 4.4-5.8x the night glow threshold of 1.3. After, it is 4.6-6.0, which is 3.5-4.6x (with 4.5 it was 3.5-4.5). The rest level is 2.2-2.8 and does not change.

These are computed values, not rendered frames. A GPU night pack frame before and after is still owed.

## 7. Carbon and tyres

Carbon (`CARBON_CLEAR` 0.6 at roughness 0.2, weave scale 0.6 at 10 repeats per metre) is in a sane range. Tyres are
matte 0.92 with a photo sidewall; the grey-blue sheen was already cut (`metallic_specular` 0.25). No change proposed.

## Order of work

1.1 (pipeline normals) unblocks 1.2, 2 and 3. 6 and 5 are constants only and can go first. 4 needs a projection like
the carbon one. All of it is judged on one garage frame and one Bogaz night race frame per car before and after, on the
real GPU, through the shared gpu.lock runner.

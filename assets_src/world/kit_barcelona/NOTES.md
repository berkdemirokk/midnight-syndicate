# Barcelona kit (Barcelona-inspired architecture, all original) - notes

Run: `blender --background --factory-startup --python build_barcelona.py -- build [only_id ...]` (deterministic, seed 20261201,
about 13 s on 1 CPU core; two consecutive builds give byte-identical `out/`), then `python3 ship_barcelona.py`
(copy to `game/assets/world/kits/barcelona/`, register in ASSET_MANIFEST.json, validate the catalog against the Istanbul keys).
QA: `render_barcelona.py -- eixample | eixample_close | eixample_3q | xamfra | med_villa | props | palm | top_b` into `renders/`
(Cycles CPU, daylight; there is no GPU / EGL in the Linux container, so EEVEE cannot start). Partial builds (`-- build <id>`) write
`catalog_partial.json` / `report_partial.json` and leave `materials.json` alone.
Reuses `kit_buildings/build_buildings.py` (Builder, Face, window atlas, shop interior, impostor atlas), `kit_props/build_props.py`
(Geo, build_prop) and `pipeline/bake_vertex_ao.py` (baked AO, LOD0 cell 3.5 m, LOD1 none), like the Istanbul kit.

Files: `build_barcelona.py` (specs, export, catalog, materials), `barcelona_bld.py` (Eixample, chamfer, tribuna, crowns, LOD2 hull),
`barcelona_bld2.py` (white Mediterranean, villa), `barcelona_detail.py` (oriented boxes, arch openings, casings, iron balcony),
`barcelona_props.py`, `barcelona_tex.py` (panot + trencadis), `ship_barcelona.py`, `render_barcelona.py`.

## Content (`catalog.json`: `buildings[]` in the building-kit format, `items[]` in the props-kit format; tris = loop triangles after the AO bake, from report.json)
| id | what | size W x D x H m (bbox) | LOD0 / LOD1 / LOD2 |
|---|---|---|---|
| bld_bcn_eixample_a | ochre 19th c. block, 6 storeys (shops 4.5 m, entresol, 3 floors, setback attic), balustrade, right tribuna, triangular pediments on floor 1 | 21.6 x 17.9 x 23.3 | 8832 / 684 / 20 |
| bld_bcn_eixample_b | sand-stone modernista block, 7 storeys, wavy parapet, trencadis frieze, long first-floor balcony, left tribuna, attic | 23.6 x 19.9 x 26.6 | 10520 / 828 / 20 |
| bld_bcn_eixample_c | pale rose plain block, 5 storeys, no attic, central pediment crown | 17.6 x 15.6 x 20.9 | 7428 / 546 / 10 |
| bld_bcn_eixample_d | grey stone block, 7 storeys, 24 m, balustrade, right tribuna, attic | 25.6 x 18.9 x 26.6 | 11432 / 838 / 20 |
| bld_bcn_xamfra_a | cream chamfer corner, 5 storeys, long first balcony, trencadis frieze, ceramic-green dome on an octagonal drum | 28.9 x 15.0 x 25.4 | 11042 / 710 / 16 |
| bld_bcn_xamfra_b | pale rose chamfer corner, 6 storeys, 3-bay central tribuna over the portal, zinc dome | 30.2 x 15.7 x 28.7 | 11300 / 792 / 16 |
| bld_bcn_med_white_a | whitewashed 3 storeys, arched ground floor, blue shutters, French balcony, terracotta hip roof, pots | 12.3 x 10.9 x 11.8 | 1871 / 202 / 20 |
| bld_bcn_med_white_b | whitewashed 2 storeys, deep arched loggia, green shutters, roof terrace with merlons, pergola, tiled stair head | 16.1 x 11.9 x 10.3 | 1693 / 164 / 10 |
| bld_bcn_villa_a | seaside indiano/modernista villa, 3 storeys, ceramic-green tower with belvedere arches, columned porch + terrace balustrade, hip roof, gablet, garden wall with iron fence and gate | 22.5 x 17.0 x 22.0 | 5763 / 709 / 20 |
| palm | Washingtonia-like fan palm, 11 m trunk, 22 living fronds, dead skirt | 9.0 x 13.2 x 9.2 | 832 (LOD1 248) |
| bcn_bench | cast-iron + teak slat bench, 1.9 m | 1.9 x 1.0 x 0.7 | 692 |
| bcn_bollard | cast-iron bollard, 0.9 m | 0.3 x 0.9 x 0.3 | 432 |
| bcn_planter | stone-edged planter + shrub on a 1.7 m panot pad | 1.7 x 1.3 x 1.7 | 550 |
| stone_retaining_wall_segment | 12 m battered dry-laid stone wall, 3.2 m, 5 buttresses, coping | 12.2 x 3.4 x 1.2 | 888 (LOD1 266) |
| sea_railing_segment | 6 m blue-grey coastal railing on a stone kerb | 6.1 x 1.3 x 0.4 | 1248 (LOD1 374) |

Budgets: LOD0 <= 12 000 (max 11 432), LOD1 <= 900 (max 838), LOD2 <= 50 (max 20), props <= 2 500 (max 1 248). The plane tree is not rebuilt (the
Greenery "plane" species exists); the retaining wall, railing and palm each have an `_lod1.glb` where the props kit decimated them.

## Conventions (same as the Istanbul / buildings kits)
Blender Z up, front faces -Y, godot = (bx, bz, -by). Buildings: origin = centre of the front facade at the pavement, footprint towards +Y.
Anchors `anchor_sign_NN` on every shop fascia (Eixample, chamfer: numbered left wing, chamfer, right wing), one above the door on the
white houses, one above the gate between the two gate piers on the villa. Collider = bbox box `<id>-colonly` (includes cornice, balconies
and tribuna overhang, as in the other kits). Catalog `file`, `impostor_textures`, `materials_file` are relative to the catalog folder
(`textures/impostor_<id>_basecolor.png` / `_emissive.png`).
Props: face -Y, long props run along +X from the origin; `size` is [x, y(up), z] in Godot axes.
Facade geometry (all LOD0, real 3D): stone casings (jambs, lintel, cornice cap, optional triangular pediment) around French windows and
entresol windows, balconies with slab + corbels + top rail + mid rail + thick bars + ring medallions (fer forge) on every upper floor,
rusticated stone ground floor (piers with bands), shop openings recessed 0.5 m (`min_reveal` of windows is 0.14-0.22 m, shops 0.5 m),
cornice with consoles, terrace balustrade, attic set back 1.9 m, tribuna (enclosed bay, 45 degree splays, belts, zinc cap).

### Chamfer (xamfra) convention
Front = the chamfer face toward -Y, origin = its centre at the pavement (x = 0, y = 0). Plan (CCW, Blender metres): chamfer face from
(-Wc/2, 0) to (Wc/2, 0), Wc = 16 m (a) / 18 m (b); two wings of length Lw (8 / 7.5 m) leave its ends at 45 degrees, facing (-0.71, -0.71) and
(0.71, -0.71), so the two street facades are at 90 degrees to each other; party walls run back from the wing ends perpendicular to the wings,
then a back wall closes the polygon. The bbox is 29-30 m wide and 15 m deep: place it with the origin at the middle of the cut corner of an
Eixample octagonal junction, yaw so that -Y points at the junction centre. The street lines the wings continue are offset +-45 degrees from
the chamfer face (wing outer ends at x = +-(Wc/2 + 0.71 Lw), y = 0.71 Lw), so adjacent Eixample blocks (bld_bcn_eixample_*) continue each wing
with the front of the block rotated 45 degrees and its origin shifted along the wing line.
Villa: origin = centre of the garden wall front at the pavement; house front at y = 4.5 m (plot depth 16.5 m), tower at the front-left.

## Materials (`materials.json`, new names only; existing M_ names come from the other materials.json files)
New: M_Plaster_Sand / White / Blush (CC0 beige_wall_001, tinted, wet-facade prefix), M_Stone_Eixample / M_Stone_Grey (CC0 sandstone_blocks_08, tinted,
no wet-facade prefix: StandardMaterial3D triplanar), M_Iron_Forged / M_Iron_Cast / M_Iron_BlueGrey, M_Paint_Shutter_Blue, M_Ceramic_Green,
M_Zinc_Roof, M_Terracotta, M_Wood_Slat, M_Palm_Trunk / Frond / Dead, M_Soil, M_Trencadis (generated 256 px mosaic), M_Panot (generated 512 px, 2 x 2
tiles = 0.4 m, base + normal + roughness; used on the planter pad, intended for sidewalks: `uv_tile_m` 0.4).
Reused: M_Plaster_Ochre / Cream, M_Roof_Tile, M_Paint_Shutter_Green (Istanbul json), M_Wood_Dark, M_Metal_Grey, M_Foliage (props json),
M_WindowAtlas / M_ShopGlass / M_ShopInterior / M_SignBand / M_Frame / M_Concrete_Smooth / M_Roof_Bitumen / M_ImpostorAtlas (buildings json).
No runtime code is needed for the materials: every new name is a plain recipe that goes through MaterialLibrary._standard / _facade, so
`game/world/materials/barcelona_materials.gd` was not created. No new downloads: CC0 sets are already in the repo, textures are generated.

## Honest limits
- Not placed in a track, no in-engine capture, no draw-call or performance numbers; Blender Cycles renders only (QA lights, QA window atlas shows lit
  panes in daylight because the QA material is emissive; LOD2 not rendered in QA).
- Runtime wiring is NOT done (owned by the lead, see the report): MATERIAL_JSON, `_bld_path` / `_prop_path` fallbacks, layout catalogs.
- Balcony bars are 4-sided posts (8 tris) and the medallion rings are flat strips (double sided through the material); they read well from the road
  but are thin/aliased far away, which LOD1 hides (LOD1 has slabs + one flat rail band per floor, a single block for the tribuna, no bars, no reveals).
- Tribuna panes use the 1.2 m window-atlas tiles stretched on 1.5 m panes; lit tiles show furniture silhouettes, fine at night, odd up close.
- LOD1 side and back walls keep their window holes but have no reveals, casings or balcony bars. LOD2 is a hull (box / polygon) with the impostor atlas,
  without the attic setback of the white houses' hip roofs (flat top) and without the dome of the chamfer buildings.
- Tower of the villa and the corner drums are simple prisms; arches are 8-segment polygons (faceted at close range); the palm fronds are flat low-poly
  fans, not alpha-textured leaves (the Mobile renderer / material library has no alpha-scissor recipe), so it reads best at 10 m and beyond.
- The impostor atlas generator (shared with the other kits) draws a generic window grid by storeys; for the Barcelona blocks the row count equals the
  catalog `storeys`, which counts shop floor, entresol and attic as storeys.
- Blender warns "could not calculate tangents" for the LOD0 mesh (n-gon arch glass polygons in the white houses and villa, and fan faces); the GLBs
  import and load in Godot 4.7.2 (checked with GLTFDocument, 9 buildings + 6 props + 3 LOD1 files, no errors).
- Sign anchors are empty nodes; sign names are not baked in. The villa anchor floats between the gate piers (a hanging sign position).

## Track dressing pass (q85, 2026-12-02)
- `build_signs_bcn.py` (Blender, CPU): 16 original Catalan signs (invented names, ASCII; warm white/amber letters, few colours) in
  `signs_out/`; shipped with `ship_signs_bcn.py` to `game/assets/world/kits/barcelona/` (`signs_catalog.json`), which also ships
  the four rebuilt layouts. Sign rate per shop anchor 0.2 (Eixample) to 0.35, neon fill lights capped at 16 a track.
- `tracks/build_layout.py`: `layout.edge_runs` (segment props chained along a kerb, skipped in front of first-row houses) and
  `fixed_buildings[].apex` (a junction corner block centred on its s, stepped back from the building line until it clears the road;
  a fixed block may now have no sign).
- Eixample: the two chamfer buildings stand on the inside of the four right-angle junction turns (stepped back about 5-6 m,
  so the corner reads as the octagonal xamfra plaza). Montjuic: 73 stone retaining wall segments on the open hill legs, a few palms.
  Garraf and Sitges: the sea railing segment on a stone kerb replaces the Istanbul quay railing and jersey barriers, promenade
  lamps, palms and benches; Sitges has three seafront hotels with invented names. All tracks: no cables over the street, no steam
  vents, no rubbish heaps on the pavement (`barcelona_common.street_bcn`).
- Not done: real limestone cliff geometry for Garraf (the road ground is still the terrain-follow band; only 4 walls fit between
  the houses), marina boats/pontoons, a dedicated hotel building family (hotels reuse Eixample blocks).

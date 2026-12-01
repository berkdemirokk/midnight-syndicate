# Istanbul expansion, lane C: Bayrampasa - Yildirim Mahallesi (`istanbul_yildirim`)

Branch `agent/expansion-yildirim` (base fff61e69, build d4020e71). Not merged: it goes into the release only after the
gates below are accepted by the lead. Desktop numbers are named as desktop (RTX 5060 Ti 8 GB), never as iPhone numbers.

## What exists

| Part | Where |
|---|---|
| Track scene (Yildirim Loop, 1.6 km, closed, clockwise) | `game/world/istanbul_yildirim/istanbul_yildirim.tscn` (same `CityBuilder` as Galata) |
| Road, centreline, layout, props | `assets_src/world/tracks/istanbul_yildirim/` (`make_config.py` -> `configs/istanbul_yildirim.json` -> `build_road.py` -> `build_layout.py`), shipped by `tools/ship_world.py --track istanbul_yildirim` to `game/assets/world/istanbul_yildirim/` |
| Modular apartman kit (10 blocks, 5 families x 2 parameter sets, LOD0/1/2, impostor atlases) | `assets_src/world/kit_istanbul_modular/` (`build_modular.py`, `ship_modular.py`, `render_modular.py`), shipped to `game/assets/world/yildirim/kit/` |
| Shop signs (invented names, warm amber and white lightboxes) | `assets_src/world/tracks/istanbul_yildirim/build_props_yildirim.py` |
| SHATO STEAK HOUSE sign on Sehit Kamil Balkan Caddesi | existing `sign_shato` prop on the ground floor of `bld_apt_e2` (double-height shop), left side, 392 m after the start line (sector 1, district `balkan`) on the outside of the 22 degree right-hander at s=300, so a car coming up the street sees the fascia head-on; `layout.fixed_buildings` in the config. Owner request: it moved here from the start straight, which now has ordinary blocks |
| Starter career event (open, appended last) and free-race track | `yildirim_simit` (3 laps, ambient traffic) in `game/race/events.gd`, key `yildirim` in `game/core/free_race.gd` |
| Tests | `game/tests/test_istanbul_yildirim.gd` (6; the 3 AI races run the event's 3 laps), `yildirim` cases in `test_wall_glance_tracks.gd` (2) and `test_wall_head_on_tracks.gd` (1) |
| Capture scenario | `game/devtools/scenarios/yildirim_gate.gd` (19 frames per time of day and preset, with ambient traffic, three race-camera frames of the SHATO sign, both faces of a blade sign and a fascia board at 14 m), `tod_tracks` (`--tracks=yildirim`), `yildirim_prims.gd` (headless primitive attribution by node group) |
| Evidence | `evidence/screens/ship_yildirim/` (114 gate JPG frames, 6 tod_tracks frames, per-frame JSON, `perf_summary.json`, a Blender QA frame of the kit) |

## The centreline is an estimate

`tracks/yildirim_centerline.json` on `agent/expansion-design` is hand-simplified from OpenStreetMap street names and SRTM
height samples (30 m grid, +-5 m). It is copied to `yildirim_centerline_design.json` as the pipeline input and is **not a
measurement**. Two apex points (the Sehit Sadullah hairpin, cp 31, and the Millet/Basgil right angle, cp 54) were pulled
toward the chord of their neighbours (`CORNER_PULL` in `make_config.py`), because the design points gave 5.3 m and 6.4 m
radii; the loop is now 1.6 km with a tightest bend of 10.0 m. Height range -2.3 to +17.3 m, steepest 6.0 % over 40 m.
Building age, floor counts and shop details are design intent (the design file says so), not sourced.

## Pipeline changes (small, behind config switches, other tracks untouched)

- `build_road.py`: `road.terrain_follow` (default off). The pipeline knew only decks (road above 0.8 m) and trenches
  (below -0.75 m); a road that climbs 17 m would have become a viaduct. With the switch the ground follows the road
  (soft nearest road height, weights fall off 15 m beyond the nearest sample, 0.3 m under the street) and the collision
  walls start 1 m under the road instead of at an absolute level.
- `build_layout.py`: the same ground function for back-row buildings (`ground_base`), building bases from the lowest
  pavement point of the footprint, `fixed_buildings` (a named block at an arc length, with a prop on one of its
  anchors), `racing_line_max_shift_m` (default 4.5; 1.6 here, a 4.5 m shift put the line 0.6 m from the kerb barrier on
  a 9.5 m road), and the deck/trench height tests are bypassed with `terrain_follow`.
- `city_builder.gd`: a third building folder (`yildirim/kit`) after `kits/buildings` and `kits/istanbul`;
  `material_library.gd`: the kit's `materials.json` plus `APT_LIFT` (1.7) for `M_Plaster_Apt_*` (the Poly Haven stucco
  sets have a mean albedo of 0.55 to 0.68 and read brown in the lit street without a lift);
  `track_grade.gd` (own `yildirim` key: the Bogaz grade plus a day `low_exposure` 0.86 on the Low preset), `greenery.gd`: Yildirim entries; `track_guard.gd`: the front gap is 0.2 m only on a road under 11 m wide (`FRONT_GAP_NARROW_M`), every other track keeps 0.12.
`city_builder.gd`: new export `sign_cell_m` (facade signs grouped in cells along the lap instead of 240 m chunks; 0 = off, the other tracks); `traffic_system.gd`: narrow-road mode below 11 m (one lane with the race direction, 1.5 m inside the kerb, 4 cars on High and 2 on Low); `material_library.gd`: on Low the apartman stucco normal strength is 0.35 and roughness at least 0.9 (white sparkle along the edges without MSAA).

## Kit

Five families, geometry not photographs: concrete frame (slab bands and party-wall columns proud of the wall) with
painted-render infill; windows with surrounds and mullions; closed-glass balconies (glazed, lit at night through the
window atlas); open balconies with railings and balusters; angled bay windows (cumba) on the old four-storey blocks with
tiled hip roofs; AC condensers, satellite dishes, rooftop water tanks (white and dark), stair-heads, parapets with
coping; shop ground floors (bakkal, kahvehane, firin, oto yedek parca with a roll-down shutter, a mixed pair, and the
double-height Shato shop) with fascia board, tent awning and pilasters; lobby door with hood and steps; downpipes.
Storeys 4 to 7, widths 9.2 to 14.4 m, ground floors 3.7 to 4.9 m. Variation by parameters (storeys, bay count, balcony
rhythm string per floor, wall and trim material, roof, shop type, tank/dish/AC counts). LOD0 3.6k to 9.4k triangles
(after the AO bake), LOD1 0.4k to 1.9k, LOD2 a 10-triangle impostor box. Sidewalks and kerbs come from the road builder
(15 cm kerb, 3.5 m pavement), street furniture from the existing kits (lamps, bins, benches, hydrants, planters) and the
kit_street side lanes.

Textures (CC0, Poly Haven, 1k, downloaded 2026-12-01 through the pinned `tools/fetch_cc0.py` path, recorded in
`tools/cc0_assets.json`, `ASSET_MANIFEST.json`, `THIRD_PARTY_LICENSES.md`): `white_stucco_02` (cream, pink and grey
renders), `grey_plaster_03` (ochre), `grey_plaster_02` (sage), `red_plaster_weathered` (terracotta). About 7.6 MB.
`beige_wall_002` was tried and dropped (its 1k map is not square).
Shop names are the invented ones of `BRANDS.md` (Firin Kara Simit, Cumba Cay Ocagi, Kir Kahvesi Yildiz, Bakkal Gulizar,
Manav Taze Dal, Hirdavat Cekic, Tamirci Yilmaz Usta, Pide Salonu Ocak, Eczane Sefa, Berber Sinan Abi, Kuafor Nergis,
Terzi Hatice), ASCII capitals because the Blender font has no dotless i or s-cedilla. No real brand or logo.

## Gates

Fix stage 2, 2026-12-01 (desktop RTX 5060 Ti 8 GB, never iPhone numbers). Frames and `perf_summary.json`: `evidence/screens/ship_yildirim/`.

| Gate | Result |
|---|---|
| AI, 3 consecutive 5-car races at the event's 3 laps | 0 stuck recoveries, 0 position jumps over 6 m per tick, min upright y 0.997, all finish (174.1, 176.6, 179.8 s), worst margin to the road edge 0.79 m inside (`test_three_ai_races_no_stuck_no_teleports`) |
| Ambient traffic on the 9.5 m street | one lane with the race direction (narrow-road mode): 4 cars on High, the event field averages 90 km/h over 20 s with traffic (was 19 km/h with two lanes) and 2 or more traffic cars are moving (`test_starter_event_runs_and_free_race_lists_the_track`) |
| Collision walls | 1616 outward rays (both sides, every 2 m) all hit a barrier within 5.07 m of the centreline; `TrackGuard` in front of every world collider; head-on at 200 and 286 km/h: nobody through the wall; glance: 0 pinned, 0 slow runs; Bogaz, Galata, City and Maslak wall suites pass with the 0.12 m gap again |
| Grade | max 6.0 % over 40 m (limit in the test 6.5 %); AI and wall tests pass, a human crest test is not done |
| Primitives, High, gate frames (3 rivals, traffic) | worst frame per time of day: day 334k (street), sunset 339k (grid), night 349k (street); budget 450k (22 % margin at the worst). Stage 1: 349k / 360k / 438k |
| Primitives, High, tod_tracks (5 rivals) | day 407k, sunset 395k, night 391k. Stage 1: 418k / 408k / 416k |
| Draws, High | gate up to 346 (day), 349 (sunset), 353 (night), tod_tracks up to 362; budget 500 |
| Primitives, Low, gate frames | worst: day 161k (grid), sunset 163k (grid), night 230k (street, a 15-frame transient after the free-camera cut, see below; the other night frames are 160k and less). Stage 1: 228k / 223k / 211k |
| Primitives, Low, tod_tracks (5 rivals) | day 212k, sunset 208k, night 208k (a first run of the same build: 210k / 183k / 182k). Stage 1: 244k / 243k / 266k |
| Draws, Low | gate up to 220, tod_tracks up to 217; budget 250, expansion target 230 (stage 1: 206 to 209) |

Stage 2 changes (Yildirim only, every other track builds as before: the new CityBuilder exports default to off):
- `ground_cell_m` 150: the road GLB's one 15k-triangle ground mesh is cut into 150 m cells (visibility range 375 m), so the frustum culls it; 40 m cells were tried and cost 170 draws.
- Low preset: `lod0_end_low_m` 10, `lod1_end_low_m` 35 (the painted impostor takes over from 35 m), `sign_lod1_begin_low_m` 1 (signs draw the flat letters, not the 1-2k-triangle tube letters), `second_row_cell_m` 300 (back-row impostors batched per 300 m, frustum-culled).
- Signs (`build_props_yildirim.py`): LOD1 text is the flat glyphs of the tube letters, not one lit bar per line, so the two LODs never cross each other in the dithered cross-fade (the struck-through NERGIS, HATICE, PIDE SALONU OCAK); the board is a `_keep` mesh drawn in one band to the end of the sign range, so it never dithers away and the front letters never show mirrored through it; blade brackets are arms along the top and bottom edges, they used to float behind the board across the back-face text. Checked in `yildirim_<tod>_sign_blade_front/back` and `sign_box_14m` (new gate shots).
- Impostors (`assets_src/world/kit_istanbul_modular/impostor_facade.py`, plain Python): the LOD2 atlas of every block is painted from its build parameters (piers, bays, storeys, balcony rhythm, shop fronts with awnings and sign band, lobby door) with window surrounds, reveals shaded top and left, mullions, sills with a cast shadow, slab-edge bands, party columns, cornice, glazed and open balconies, bays, AC units and downpipes; 1024 px (was 512 of flat rectangles) and mipmapped (the old imports had no mipmaps).
- Measured with `devtools/scenarios/yildirim_attr.gd` (GPU, hides one group at a time): in the tod_tracks Low frame the six cars are 132k to 157k of about 210k; the player car alone is 89k at 5 m. Car LODs are shared and were not changed.
- The night street Low frame: a per-frame trace of that shot (`yildirim_attr.gd --street`) reads about 90k for 16 frames after the camera cut, 230-234k for frames 20 to 35, then 158k and 128k. The harness reports the 60-frame maximum, 230.5k; it is reported as measured.

Stage 1: the Yildirim sign LOD1 is a board plus one lit bar per text line (34 to 36 triangles, was 160 to 300) and has two or three meshes instead of five; signs are grouped in 45 m cells (`sign_cell_m`) so only the signs within 20 m of a cell draw their letters; first-row LOD0 ends at 18 m (was 30), LOD1 at 140 m (was 100); props end at 110 m (was 200); 48 parked cars (was 80). Draw calls rise with the number of sign cells in view, which is why the cell is 45 m and the far LOD has no brackets or plate. A back-row LOD1 band (cells of 50 m) was tried and dropped: it added about 200 draws on High and 170 on Low.
Budget reading: High is under 450k in every gate frame, with 2.6 % margin in the worst (night gameplay). The rivals are drawn at random per run (`rival_mix`): a close grid frame with a 112k-triangle rival swings by tens of thousands, so repeat runs differ.

## Open items (honest list)

- Ambient traffic is one lane only. The design's minibus, double-parked van and school lay-by are not built. Parked cars are the generic CityBuilder ones (48).
- Only one of the design's six starter events is registered (a 3-lap race). No side district 6, no boss, no save migration, no district map node, no thumbnail table beyond the three JPGs: that is the lead's integration step (README phase 6). `career_bot.gd` does not race it. `test_events`, `test_modes`, `test_goals`, `test_career2` and `test_district_galata` counts were changed for the extra open event (49 -> 50 events, 4 free-race tracks).
- No mosque, school gate, bus shelter, minibus, dual-to-single median transition, laundry lines, murals or weekly-market stalls. No far-skyline card. Greenery uses the existing Bogaz/Maslak species set, sparse.
- The ground-floor shop glass is dark by day and the interior cards are the shared four. Sunset and night look right, day is the weakest.
- Beyond 140 m (35 m on Low) a block is the 10-triangle LOD2 impostor box; back-row blocks (28 and 56 m behind the first row) are impostor boxes at every distance. Their atlas is now a painted facade (reveals, sills, cornice, balconies), but the box has no relief: balconies and bays do not stand out at a grazing angle, and the hip roofs of C1/C2 are flat on the impostor.
- Low: signs show flat letters at every distance and blocks swap to the impostor from 35 m; that is the price of the 220k target with the cars at 130k to 160k. The night street Low gate frame peaks at 230.5k for about 15 frames after the camera cut (cause not isolated; the cars and traffic are the candidates).
- The SHATO board is 6 m wide at scale 1.0 and reads at about 30 m from the race camera; a larger board would run into the first-floor balconies of the block.
- `racing_line_max_shift_m` and `terrain_follow` are new config keys read by the shared builders; existing configs do not set them and build as before (not re-built here, so not verified byte for byte). `sign_fit` and `sign_cell_m` are likewise Yildirim-only.
- Not measured on an iPhone. Dolapdere: not started.

## Reproduce

```
py -3.10 assets_src/world/tracks/istanbul_yildirim/make_config.py
blender -b --factory-startup --python assets_src/world/kit_istanbul_modular/build_modular.py -- build
blender -b --factory-startup --python assets_src/world/tracks/istanbul_yildirim/build_props_yildirim.py
blender -b --factory-startup --python assets_src/world/tracks/build_road.py -- --config assets_src/world/tracks/configs/istanbul_yildirim.json
py -3.10 assets_src/world/tracks/build_layout.py --config assets_src/world/tracks/configs/istanbul_yildirim.json
blender -b --factory-startup --python assets_src/pipeline/bake_road_ao.py -- <road_in.glb> <abs>/road_out/istanbul_yildirim_road.glb <abs>/road_out/istanbul_yildirim_road_ao.png 1024 64 <abs>/layout_out/istanbul_yildirim_layout.json
py -3.10 assets_src/world/kit_istanbul_modular/ship_modular.py ; py -3.10 tools/ship_world.py --track istanbul_yildirim
```
(The AO bake needs absolute output paths and the road GLB from `build_road.py` as input, and is re-run after the layout.)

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
| SHATO STEAK HOUSE sign on the start straight | existing `sign_shato` prop on the ground floor of `bld_apt_e2` (double-height shop), 46 m after the start line, `layout.fixed_buildings` in the config |
| Starter career event (open, appended last) and free-race track | `yildirim_simit` in `game/race/events.gd`, key `yildirim` in `game/core/free_race.gd` |
| Tests | `game/tests/test_istanbul_yildirim.gd` (6), `yildirim` cases in `test_wall_glance_tracks.gd` (2) and `test_wall_head_on_tracks.gd` (1) |
| Capture scenario | `game/devtools/scenarios/yildirim_gate.gd` (14 frames per time of day and preset) and `tod_tracks` (`--tracks=yildirim`) |
| Evidence | `evidence/screens/ship_yildirim/` (169 JPG frames with per-frame JSON, `perf_summary.json`, a Blender QA frame of the kit) |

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
  `track_grade.gd`, `greenery.gd`: Yildirim entries; `track_guard.gd`: `FRONT_GAP_M` 0.12 -> 0.2 (see gates).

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

| Gate | Result |
|---|---|
| AI, 3 consecutive 5-car 1-lap races | 0 stuck recoveries, 0 position jumps over 6 m per tick, min upright y 0.997, all finish (62.07, 63.03, 63.85 s), worst margin to the road edge 0.79 m inside (`test_three_ai_races_no_stuck_no_teleports`) |
| Collision walls | 1616 outward rays (both sides, every 2 m) all hit a barrier within 5.07 m of the centreline (the kerb barrier, 0 misses); `TrackGuard` in front of every world collider at 536 samples; head-on at 200 and 286 km/h: nobody through the wall; glance: 0 pinned, 0 slow runs |
| Grade | max 6.0 % over 40 m (limit in the test 6.5 %); the AI profile and suspension are proven to 3.4 % on shipped tracks, 6 % is new ground: AI and the wall tests pass, a human crest test is not done |
| Draws and primitives (High, tod_tracks, 5 rivals) | 179 to 194 draws, 323k to 327k primitives |
| Draws and primitives (Low, tod_tracks) | 134 to 139 draws, 224k to 250k primitives |
| Worst frame of the 14 gate frames (free cameras and one gameplay frame) | High 282 to 328 draws, 425k to 546k primitives (the day gameplay frame: four cars at LOD0 close up); Low 189 to 191 draws, 295k to 317k primitives |
| Captures | `evidence/screens/ship_yildirim/`: day, sunset, night, High and Low, 14 views each; all looked at |

Budget reading: draws are inside the Bogaz budget on both presets. Primitives are inside 450k on Low and on High in the
standard tod_tracks view; the busiest free-camera and gameplay frames on High reach 546k because of the cars. The
expansion target of 230k on Low for the worst view is met in tod_tracks (224k to 250k, night 250k slightly over) and not in
the street-long free views (295k to 317k).
Tuning knob: `lod0_end_m` 30 and `lod1_end_m` 100 in the scene (38 and 120 gave 428k High and 350k Low).

## Open items (honest list)

- Ambient traffic is OFF for `yildirim_simit`. `TrafficSystem` puts two lanes at +-2.75 m on this 9.5 m street; the cars
  stop (several at 0 km/h) and hold the field at 19 km/h. The design's minibus, double-parked van and school lay-by are
  not built. Parked cars are the generic CityBuilder ones (80).
- Only one of the design's six starter events is registered (a 3-lap race). No side district 6, no boss, no save
  migration, no district map node, no thumbnail table beyond the three JPGs: that is the lead's integration step
  (README phase 6). `career_bot.gd` does not race it. `test_events`, `test_modes`, `test_goals`, `test_career2` and
  `test_district_galata` counts were changed for the extra open event (49 -> 50 events, 4 free-race tracks).
- No mosque, school gate, bus shelter, minibus, dual-to-single median transition, cable tangle, laundry lines, murals or
  weekly-market stalls. No far-skyline card. Greenery uses the existing Bogaz/Maslak species set, sparse.
- The ground-floor shop glass is dark by day and the interior cards are the shared four; the lit-window atlas gives the
  night read. Sunset and night look right, day is the weakest.
- `TrackGuard.FRONT_GAP_M` is a shared constant (0.12 -> 0.2): all tracks' guards moved 8 cm toward the road; the wall
  tests of every track pass. Review it.
- `racing_line_max_shift_m` and `terrain_follow` are new config keys read by the shared builders; existing configs do
  not set them and build as before (not re-built here, so not verified byte for byte).
- Not measured on an iPhone. Dolapdere: not started (the ENGINE_ELEVATION test scene was not built; Yildirim took the
  time, and the 6 % result is the evidence the lead needs before the 8 % district).
- The disk filled several times during the run (other lanes); two evidence runs were repeated and one e2e test failed
  once from a failed save write (`test_flow_e2e`, passes with free space).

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

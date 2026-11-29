# Istanbul, track 3: Karakoy - Galata (`istanbul_galata`)

Original track, no real brands or logos; the tower is an original round stone watchtower, not a replica. Built on
2026-11-29 with the generic track pipeline (docs/design/ISTANBUL_MASLAK.md). Nothing was downloaded.

## Why this district
- Besiktas waterfront would have been the Ortakoy coast road again (same sea, same bridge, same yali rows).
- Levent would have been Maslak again (the same tower kit).
- Karakoy - Galata has a landmark the kit pipeline can build with its own silhouette (round tower, cone roof), a quay the
  Istanbul props already cover (railing, promenade lamps, pier, tram), and stone and brick apartment streets that the
  bay-window and brick facade pictures fit.
- Limit, stated: the road pipeline models height only as a viaduct or a trench, so the real Galata climb is not built.
  The district is flat and the tower stands on a paved square.

## Layout (clockwise, water on the left of the quay)
| Section | from s (m) | what |
|---|---|---|
| Karakoy Rihtim | 115 | 14 m quay road, promenade, seaside railing, ferry pier, start grid, brick apartment blocks |
| Bankalar Caddesi | 563 | wide street heading west, tram rails and catenary on the right lane |
| Kule Meydani | 900 | cobbles, right-hander around the tower square (right side unbuilt from s 1012 to 1152, tower 38 m off the road at s 1080) |
| Yuksek Kaldirim | 1273 | cobbled S-bends, road narrows to 10 m |
| Persembe Pazari | 1438 | asphalt, back to the quay corner |

Numbers (generator): lap 1490.6 m (the others: 2.2 to 2.25 km), min radius 37.4 m, 15 control points, 139 first-row
buildings, 830 props, 124 lights, 25 probes.

## What is new
- `assets_src/world/tracks/istanbul_galata/make_config.py` writes `configs/istanbul_galata.json` from the Ortakoy config
  (same prop and sign tables) with this road, districts and building pools.
- `assets_src/world/tracks/istanbul_galata/build_tower.py` (Blender): the tower, three LODs (9089 / 4433 / 1155
  triangles), the mosque kit's six surfaces and baked vertex AO. Runtime: `game/world/istanbul_galata/galata_tower.gd`
  (`GalataTower extends Landmarks`: placement, lights; materials, LOD ranges and the mirror copy are inherited).
- `game/world/istanbul_galata/galata_district.gd`: far shore, ferry (FarScenery with `with_bridge = false`), tower,
  photo-fronted rows with 3D shop fronts, race dressing. `race_scene.gd` calls it for this track (one branch).
- Table entries: `PhotoFronts.SETS` (brick pictures on the market blocks, bay-window pictures on the wooden rows),
  `StreetProps.FLAVOUR` (no erguvan), `Greenery.MIX` (planes and cypresses), `TrackGrade.TRACK_KEYS` (the Bosphorus grade).
- Events, open and outside the ladder (appended, existing ids and order untouched): `galata_sprint` (day, 1 lap, traffic,
  street pool), `galata_circuit` (sunset, 3 laps), `galata_night` (night, 2 laps). Free race lists the track
  (`free_race.gd`), thumbnails `game/assets/ui/track_thumbs/galata_*.jpg`, TR/EN names and briefs.

## Evidence (desktop, RTX 5060 Ti, Mobile renderer, High; not phone numbers)
- `evidence/screens/galata_gate/` (27 frames: day, sunset, night x grid, street, quay, bank street, tower approach,
  tower square, cobble bends, market return, gameplay) and `gate_galata_left_ortakoy_right.jpg` (side by side with the
  Ortakoy benchmark frames). `evidence/screens/tod_tracks/galata_*.png` (chase view 10 s after GO).
- Peak in the gate frames: 432 draw calls, 414 340 primitives (night gameplay). Budget on High: 500 / 450 000. Other
  workers used the GPU at the same time, so no frame times are quoted.
- `game/tests/test_istanbul_galata.gd`: 5 tests (scene build and content, track data, 5-AI lap through RaceManager, the
  race scene with the tower, the far shore without the bridge and the photo rows, the sprint event with 14 traffic cars).

## Gate verdict (worker's own judgement)
Passes as a district of its own: the rows, shop fronts, quay and night lighting are at the Ortakoy level because they are
the same systems, and the tower, the tram street, the brick blocks and the layout make it read as another place.
Weaker than Ortakoy in three ways, all visible in the side-by-side sheet:
- The start grid looks at barriers and open water; Ortakoy's grid looks at the mosque and the bridge.
- Half of the rows use the same two bay-window pictures as Ortakoy, so those streets look alike.
- The square is a plain paving disc with lamp posts; no benches, fountain or steps of its own beyond the tower's.

## Not done
- No slope (pipeline limit above). No pursuit events and no hiding spots on this track. No reverse variants.
- Not in the career ladder or the city map (by design: save compatibility and another worker owns the career).
- Road AO is baked; no per-track sign texts (it uses the Ortakoy and Maslak sign set).
- Nobody drove it by hand. Low preset and phone were not captured.

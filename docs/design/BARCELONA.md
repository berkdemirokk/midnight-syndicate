# Barcelona & Costa Garraf (city pack, in development)

Manifest: `game/cities/barcelona/city.json` (availability `in_development`, sku `city_barcelona`, proposed $4.99, never
sold until `available`). Contract: `docs/design/CITY_CONTRACT.md`.

## Tracks (all playable in debug builds, built in the cloud on CPU)
| id | scene | lap | character | sea samples |
|---|---|---|---|---|
| bcn_eixample | world/barcelona_eixample | 1.41 km | 16 m boulevard, chamfered grid junctions (R 32 arcs), diagonal avenue | 0 |
| bcn_montjuic | world/barcelona_montjuic | 1.35 km | 12 m park-hill road, tight R 22-30 corners | 0 |
| bcn_garraf | world/barcelona_garraf | 1.64 km | clockwise coast loop, sea on the outside, cliff bends inland | 360 |
| bcn_sitges | world/barcelona_sitges | 1.49 km | seafront boulevard with the sea, white town, marina leg | 242 |
Planned (manifest `planned`, events locked): Passeig de Gràcia, Barceloneta, Castelldefels, Tibidabo.

Geometry is INSPIRED by public knowledge of the places (Eixample ~113 m block pitch, 20 m streets, chamfered corners,
a diagonal avenue; a park hill; a cliff coast road; a resort seafront). It is NOT a survey and follows no real street
one to one. No OSM or elevation data was downloaded in this session.

## Pipeline (one per track, reproducible)
```
python3 assets_src/world/tracks/barcelona_<t>/make_config.py           # config from barcelona_common.py
blender --background --factory-startup --python assets_src/world/tracks/build_road.py -- --config assets_src/world/tracks/configs/barcelona_<t>.json
python3 assets_src/world/tracks/build_layout.py --config assets_src/world/tracks/configs/barcelona_<t>.json
blender -b --factory-startup --python assets_src/pipeline/bake_road_ao.py -- <road.glb> <road.glb> <road_ao.png> 1024 32 <layout.json>
python3 tools/ship_world.py --track barcelona_<t>
```
CI: `.github/workflows/blender-assets.yml` runs the same on ubuntu-latest (pinned Blender 5.3.0) with a determinism report.

## Events (12, four city chapters, inline in the manifest, names in en/tr/es/ca)
Eixample: sprint (traffic), circuit, time trial, boss duel (reverse). Montjuïc: climb, circuit, boss duel.
Garraf: coast run, cliff bends, boss duel. Sitges: boulevard, Costa Garraf championship (boss).
The 24-event career is P3.

## Tests
`test_barcelona_eixample` (6), `test_barcelona_tracks` (5), `test_city_catalog` (6), `test_city_entitlement` (3).

## Honest limits
- The road pipeline is flat (height only as viaduct or trench). Montjuïc tells the hill through walls, terraces and
  planting, not gradient. Real climbs need pipeline elevation work and new AI/checkpoint/collision validation first.
- No GPU in the cloud: no performance number here. Local pass: `tools/render_barcelona.ps1` (capture scenario
  `barcelona_tracks`, High + Low, perf JSON per frame). Budgets: High 450k primitives / 500 draws, Low ~230k / 230.
- Signs: none on Barcelona tracks (the sign kit names are Turkish/Arden Bay); an original Catalan sign set is open.
- Lamps: the generic kit double LED lamp, not a Barcelona-specific design yet.

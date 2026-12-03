---
name: road-ao-bake
description: Re-bake a track's world-space road AO map (top-down Cycles bake) after its road GLB or layout changed, ship it and prove the mapping. Use when a road, kerb, wall or building layout of a track changes, or when asphalt shows dark patches, a checkerboard or AO printed under markings.
---

# Road AO bake (world-space)

The shipped method is `assets_src/pipeline/bake_road_ao_world.py` (BLOCKERS B35). Never go back to the UV2 atlas bake
(`bake_road_ao.py`): its islands covered 0.1-0.3 % of the texture on every road (unshared vertices) and its building boxes
stood in the street. The shader (`wet_asphalt.gdshader`) samples the map from the world position via `ao_world_rect`,
bound by `MaterialLibrary.bind_road_ao` from `<road>_ao_world.json`.

## Steps
1. Bake (CPU, about 1-4 min a track):
   `blender -b --factory-startup --python assets_src/pipeline/bake_road_ao_world.py -- game/assets/world/<T>/<T>_road.glb game/assets/world/<T>/<T>_road_ao_world game/assets/world/<T>/<T>_layout.json 0.4 64`
2. Read the self-checks in the log: `max stack in 2 m cell` must stay under 1.5 m (the bake refuses roads that pass over
   themselves); `asphalt faces inside a box footprint` should be about 0 (more means boxes on the road).
3. Look at the PNG (thumbnail it): one continuous road band, grey at the kerbs, no arrows, lane lines or seams printed
   dark. Black bands under bridges are real occlusion.
4. First time for a track: `godot --headless --path game --import`, then set `compress/mode=0` and `mipmaps/generate=true`
   in the new `.png.import`, import again. Make sure `road_ao` is not set to false in `game/world/<T>/<T>.tscn`.
5. Manifest: update bytes/sha256/texture_sizes of the PNG and JSON records (2-space indent, trailing newline), then
   `python3 tools/asset_factory.py validate` (power-of-two sides are required).
6. Test: `godot --headless --fixed-fps 60 --path game -s res://tests/run_tests.gd -- --only=test_road_ao_world,test_road_ao`
   (centreline coverage >= 60 %, open >= 90 %, few jumps).
7. Label the commit GPU VALIDATION PENDING until a capture-harness frame of the track was looked at.

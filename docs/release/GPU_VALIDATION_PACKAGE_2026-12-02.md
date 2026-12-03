# GPU validation package: cloud sprint 2026-12-02 (`claude/street-empire-cloud-sprint-sqk47w`, PR #14)

For the next session on the owner's PC (Windows 11, RTX 5060 Ti). Nothing below was rendered on a GPU: the cloud has
none. Run the targeted steps first (about 60 min). Keep the full `--mode full` run for the final candidate.

**Commit to test:** the head of `claude/street-empire-cloud-sprint-sqk47w` (PR #14, "Cloud sprint: five fq workers integrated, ..."). The PR
description names the exact SHA it was validated at in the cloud. Run `git log -1` to confirm before starting.

**Baselines to compare against** (real GPU captures already in the repo):
- `evidence/gpu_verify/20261202_095647`: Bogaz day/night, High/Low chase (perf lane head).
- `evidence/gpu_verify/20261202_090324`: every track chase plus Barcelona frames (`taksim`, `nisantasi`, `dolapdere` day/night, Low and High).
- `evidence/gpu_verify/20261202_095951`: garage High/Low (fq/garage, 0 cells over budget).

## What changed that needs a GPU

| # | change | files | what to look at |
|---|---|---|---|
| 1 | Road AO: world-space top-down map on every track (B35). Turned back on for Taksim, Nisantasi, Dolapdere, Eixample, Garraf and Sitges. It replaces the old atlas on Bogaz, Galata, Maslak, Yildirim, Montjuic and City too: that atlas had the same 0.1 % coverage and boxes-in-the-street bug, so their asphalt will read brighter and cleaner than in the baselines. | `game/shaders/wet_asphalt.gdshader`, `game/world/materials/material_library.gd`, `game/world/city_01/city_builder.gd`, `game/assets/world/*/*_road_ao_world.{png,json}` | No checkerboard, no black patches on the asphalt. Darker band at the kerbs only (about 1 m). No AO "printed" under arrows or lane lines. Compare the same frames in 090324: the asphalt there has no AO at all. |
| 2 | Low-only parked cars: LOD1 mesh in the near slot, merged tyre/trim/rim surface in far slots | `game/world/city_01/parked_cars.gd` | Bogaz Low chase and launch: parked cars near the kerb keep their wheels and rims. Rear lights red and glowing at night. No grey or white wheels. |
| 3 | Low-only far shore: 7-triangle crowns, 4-sided cypresses | `game/world/istanbul_bogaz/bogaz_shore.gd` | Bogaz Low, the far shore at 650 m or more: not visibly faceted. |
| 4 | Retry skips the warm-up, 0.5 s grid beat | `game/race/race_scene.gd` | Retry a race three times. Do frame hitches appear in the first 5 s after GO (hitch probe)? If so, revert the `_is_retry` branch in `_build_race`. |
| 5 | Steering reversal through centre at the centring rate | `game/vehicles/player_driver.gd` | Feel only: counter-steer out of a drift at 100 to 200 km/h, keyboard and touch. Not twitchy? |
| 6 | Nisantasi landmark `bld_ns_l1` "Beyaz Konak" (corner limestone block, domed turret, arched boutique arcade), right side s = 435 m at the Valikonagi hairpin | `game/assets/world/yildirim/kit/bld_ns_l1.glb`, Nisantasi layout | Day and night race view: limestone hue under `material_looks`, lit shops and lantern at night, dome read from the race camera, LOD0 to LOD1 at 45 m, the impostor shows square (not arched) windows far away. |
| 8 | Taksim square: outer side of s 1903-2048 opened into a plaza with the original "Sun Column", heritage tram and car, lamps, planters, kiosks (`apply_square.py`) | `game/assets/world/kits/istanbul/prop_taksim_square_*.glb`, Taksim layout | Race start and the last 150 m: reads as a square at day and night; paving and AO; guard wall holds a car at speed; draws at s 1950 (about +80 prop draws, Low already over budget); plane trees not on the plaza. |
| 9 | Dolapdere: workshop, metalworks and tyre-shop blocks swapped in, retaining walls on the hairpin exit and terraces | `bld_dd_f4/f5/g3`, Dolapdere layout | Sign lettering on the new anchors (f5 sign over the eaves), sawtooth glass, night emissives (weld glow), wall fit against the terrain. |
| 10 | Garraf limestone massif inside the loop (up to ~96 m) | `barcelona_garraf_hills.glb`, `M_Coast_Limestone.tres` | Massif above the rooftops, scrub tint, no shimmering at the ridge, shadows over the town at sunset. |
| 11 | Sitges marina: 16 pontoons, 83 original boats on the Port stretch | `barcelona_sitges_marina.glb`, `M_Boat_Gelcoat.tres` | Boats coloured (stripes, decks), sitting on the water (y -1.2), masts not flickering at distance; planar mirror cost. |
| 12 | Kestrel Strike LOD0 body un-subdivided (same triangle count) | `kestrel_strike_lod0.glb` | Garage softbox: hood and fender reflections continuous. |
| 13 | fq workers merged (garage framing and softbox, vehicles paint, registry previews, career bot, city defects) | many | Covered by steps A and B below. |

## Targeted commands (in order)

```
# 0. import once (new PNGs and test scripts)
godot --headless --path game --import

# A. Tracks with the new AO and the Bogaz Low perf change: chase and launch, day and night, High and Low, plus the
#    Barcelona street frames (they run unless --skip-barcelona; Barcelona stays not for sale) (~40 min)
py -3.10 tools/gpu_verify.py --compare=20261202_090324   # all 8 Istanbul tracks + Barcelona + garage (~60 min)

# B. Hitch check after a retry (change 4): one run, Bogaz night High
godot --path game --audio-driver Dummy --resolution 1920x1080 --position 20000,0 res://devtools/capture_boot.tscn -- --capture=hitch_probe --length=30
```

## Expected budgets (unchanged)

High 450k primitives / 500 draws, Low 230k / 230 (all passes, PerfProbe peak).
Estimates from mesh data (not measurements): Bogaz day Low chase about 222k (was 230.9k), Bogaz night Low about 235k
(was 243.1k, may still FAIL), Bogaz Low launch about 255k / 276-282 draws (was 281.8k / 288, still FAIL). AO adds one
texture read on the asphalt and no draws.
Still open from the measured data, not addressed here: Bogaz, Galata and Yildirim High launch peaks; Taksim and
Dolapdere Low draws.

## Remaining visual checks (look at every sheet)

- Every track, day and night, High and Low (the AO map changed on all of them). Dark bands under the Maslak and City bridges are real occlusion: asphalt looks grounded, not dirty. If the kerb band reads too strong,
  lower `ao_strength` (wet_asphalt default 0.8) in `MaterialLibrary._asphalt`.
- Garage 19.5:9 phone: the car at 55-60 % of the width, no UI overlap (fq/garage measured 0 over-budget cells; framing is
  silhouette-fitted).
- Havoc, Ramjet, Vali paint (fq/vehicles smoothing) in the garage under the softbox.

## Not covered by this package

iPhone FPS, heat, memory and touch latency (no device; BLOCKERS B2). Store screenshots. Listening test.

# World Tour: Istanbul, track 2: Bogaz coast road (`istanbul_bogaz`)

Original track, no real brands or logos. A Bebek to Arnavutkoy style night loop of about 2.2 km, wet and raining. Sign names are invented
(ASCII text, Blender's font has no dotless i or s-cedilla): ISKELE KAHVESI, KAYIK BALIK, KANDIL LOKANTA, MAVI DENIZ, NAR EVI, NAR MEYHANE,
DENIZ KAFE (new for this track) plus the Maslak set (GECE KAHVESI, LALE PASAJI, AY ISIGI, CINAR CAY EVI, SIMIT FIRINI, MARTI KAFE, ...).
The Asian shore, the domes and the suspension bridge are distant silhouette cards across the water. Nothing is raced through, no landmark is replicated.

## Layout (clockwise, Bosphorus on the left)
| Section | district | what |
|---|---|---|
| Bebek Sahil | s 137 to 540 | 14 m coast road, promenade and seaside railing on the water side, yali row (butter, wood, rose) and wooden-house rows with cumba on the land side, start grid, a ferry pier |
| Arnavutkoy Sahil | s 540 to 908 | coast road bends right, second pier, fish and simit carts on the promenade, bridge and domes cards ahead |
| Kalyoncu Sokak | s 908 to 1141 | narrow (10 m) cobbled street, tram rails on the right lane with poles and catenary, ahsap rows, signs on every shop fascia |
| Yokus Tepe | s 1141 to 1379 | short climb to a crest (3.6 m) and the descent, same cobbled street, retaining walls under the road |
| Cengelkoy Donus | s 1379 to 2210 | asphalt again, return street and north street back to the corner |

Numbers (generator): lap 2210.3 m, min radius 40.3 m, max gradient 1.9 %, 347 water-side samples, 306 cobble samples, 2 piers.

## Pipeline additions (all config driven, City 01 and Maslak untouched)
- `assets_src/world/tracks/configs/istanbul_bogaz.json`: road and layout config. New road keys: `narrow_cp` + `narrow_w` (road narrows with 40 m blends),
  `cobble_cp` (road surface slot `M_Cobble`, no paint, no manholes), `piers` (paved slab with skirts and mooring posts over the water).
  New layout keys: `extra_building_catalogs`, `quay` (seaside railing, warm promenade lamps, furniture), `tram` (12 m rail segments on the right lane),
  `pier_lights`, `corner_barriers`, `skylines[].asset`, `plaza[].face`, and `{"cp", "s"}` positions next to `{"i"}`.
- `assets_src/world/tracks/istanbul_bogaz/build_props_bogaz.py`: 7 new invented neon signs through the kit generator.
- `game/world/city_01/city_builder.gd`: building and prop files not found in the City 01 kits resolve in `kits/istanbul/` (`_bld_path`, `_prop_path`);
  the prop category `skyline` is unlimited in distance like `bay` (the cards were culled at 200 m before).
- `game/world/materials/material_library.gd`: `kits/istanbul/materials.json` added, `IstanbulMaterials.handles()` hook in `_build` (the kit report asked for it).
- Scene `game/world/istanbul_bogaz/istanbul_bogaz.tscn`, capture scenarios `race_bogaz` (grid, countdown, racing_10s, pack, drift, cobble, nitro, results) and
  `bogaz_districts` (racing-line shots), test `game/tests/test_istanbul_bogaz.gd`.

## Race and capture evidence
See the numbers at the end of this file (filled from `evidence/screens/race_bogaz/*.json`).

### Numbers (desktop, RTX 5060 Ti, Mobile renderer; not phone numbers)
Scenario `race_bogaz` (real race scene, autopilot player + 5 opponents, 2 laps, High preset, 1920x1080) and a Low run with `--stop-after-10s --preset=low`.
Peak draw calls / primitives per shot: grid 331 / 288 783, countdown 333 / 288 787, pack 371 / 352 036, racing_10s_high 360 / 345 465,
drift 286 / 341 268, cobble street 149 / 222 622, nitro 212 / 195 873, results 88 / 114 211. racing_10s_low: 218 draws / 240 897 primitives.
Budgets: High 500 draws / 450k primitives, Low 250 draws. All shots are inside them. Frame time 2.5 to 6 ms on this machine.
`bogaz_districts` has 10 racing-line shots plus an elevated establishing shot (`evidence/screens/bogaz_districts/`).
Tests: `test_istanbul_bogaz.gd` (4 tests: scene build with kit content and skyline visibility, track data, 5-AI race through RaceManager:
52.8 s, 0 stuck, min upright 0.988; same race through RaceScene: 4 stuck recoveries, limit 8). Full suite 198 passed, 0 failed.

## Limits
- Water is the City 01 `M_Water` plane: dark, reflects the sky only, no moving light reflections of the Asian shore cards.
- The climb (3.6 m) is built as the City 01 elevated deck (fill walls, expansion joints are skipped on cobble) beside houses that stand at ground level.
- Tram rails are bright where lamps hit the metal and read like dashed paint at grazing angles. No tram vehicle.
- Ferry piers are slabs with posts and masts, no ferry boat. Yalis stand on the land side, not over the water.
- 19 lights are dropped by the per-mesh light budget (150 built).
- Parked cars line the promenade kerb (City 01 parked-car pass); a rival that leaves the road at the start can end up beside them (visible in racing_10s).
- Blender sign text is ASCII only.

## Ortakoy 3D row bays: attempt, not shipped (2026-11-28)
Goal (brief): replace the flat photo fronts of the first row the chase camera sees (roughly within 25 m of the road) with modular 3D bays (recessed windows,
cumba, balconies, shop fronts with night glow). Result: the bays look worse than the photo fronts, so nothing is merged into the
game build. Scope actually tried: land-side first-row frontages in the first 900 m of track distance (`MAX_S_M = 900.0` in
`rows_bays.gd`), skipping any bay that would reach inside the 7.3 m race corridor. Branch `wp/ortakoy3d` stays at the base for code; the evidence sheets are kept as the record of this attempt.

What was built (uncommitted, in the worktree and the WIP copies, not in the game):
- `assets_src/world/kit_istanbul_rows/build_rows.py` (Blender 5.3 python): two 6 m bays (a: timber cumba over floors 2-3, b:
  balcony and French door), LOD0 and LOD1 GLBs with the surfaces M_Plaster, M_Trim, M_Wood, M_Glass, M_Glow, M_Iron, M_Awning, M_Roof.
  Triangles: a LOD0 1692 / LOD1 1344, b LOD0 1560 / LOD1 1176.
- `game/world/street_fronts/rows_bays.gd` (RowBays: MultiMesh per 60 m chunk, kind and LOD) and a flag `USE_BAYS` in
  `photo_fronts.gd`. The flag was on only for the AFTER captures and was reverted before the commit.
- `game/tests/test_istanbul_rows.gd` (3 tests). Full suite with the bays code present but the flag off: 470 passed, 0 failed.

Numbers (desktop, RTX 5060 Ti, Mobile renderer, High, 60 frames; not phone numbers). BEFORE = a fresh re-capture of base 0e37938,
not the committed `evidence/screens/ortakoy_benchmark/*.json`; AFTER = bays on. Draw calls and primitives match the committed JSON;
frame times are one 60-frame run each and noisy (night gameplay: 3.38 ms here, 4.17 ms in the committed JSON), so only the day hero
rise is clearly outside the noise:
| shot | draws before to after | primitives before to after | avg frame ms before to after |
|---|---|---|---|
| night street | 334 to 337 | 281,407 to 305,115 | 2.19 to 2.68 |
| night hero | 376 to 375 | 424,444 to 440,736 | 2.30 to 3.13 |
| night gameplay | 409 to 409 | 440,774 to 459,082 | 3.38 to 4.07 |
| day street | 279 to 280 | 251,805 to 277,755 | 1.78 to 1.87 |
| day hero | 310 to 305 | 377,513 to 391,997 | 2.12 to 3.95 |

Looked at (`evidence/screens/before_after_ortakoy3d/`): all six sheets (day and night street, hero, gameplay), by the builder and the
lead reviewer. Every sheet shows the same result; none contradicts the verdict.
Verdict from the pictures: the bays read as flat orange-brown boxes. The plaster texture does not show, every bay has the same
colour, the shop fronts do not read as shops, and the photo fronts (with their signs, awnings and colour variety) are better.
Primitives rise 8 to 10 percent and the frame time rises, with no draw-call saving. Not shipped.

What would have to change before a second try (owner decision on the time): per-bay colour variety (MultiMesh instance colour),
shop signs and awnings on the ground floor, a real plaster albedo and roughness check in a QA render before any capture,
and a check of the photo_fronts test that pins the photo rows on Bogaz (it would have to change with the flag).
Not done: street life (kerbs, lamps, benches, bins, bollards, trees and parked vehicles were not added), no new lamp or tree assets.

## Round 2, lane bogaz: Ortakoy waterfront, yali, far shore (2026-12-01)

Brief: Ortakoy mosque and Bosphorus bridge (round 1 skipped them), waterside yali with boat sheds, quay railings and paving,
distant ferries, and a day far shore that read as a flat pink backdrop. Desktop numbers only (RTX 5060 Ti), never iPhone numbers.

Already in the build (found, not rebuilt): the neo-baroque waterfront mosque (`assets_src/world/kit_landmarks/build_landmark.py`,
`game/world/landmarks/landmarks.gd`, LOD0 21,676 / LOD1 5,749 / LOD2 576 tris, dome, two minarets, quay at s 300) and the 3D
suspension bridge with towers, main cables, hangers and deck lights, built in code by `FarScenery` (`game/world/landmarks/far_scenery.gd`:
1 km deck, 130 m towers, one ferry). Both are outside this lane's file ownership and read well in the new captures
(`bogaz_mosque_*`, `bogaz_bridge_*`), so no second mosque or bridge was built. A Blender bridge with LODs would need `FarScenery` to
drop its code bridge (not this lane's file); not done.

New and changed:
- `assets_src/world/kit_landmarks/build_yali.py` (Blender 5.3): four original waterside yali variants a to d (stone ground floor with
  arched boat sheds open to the water, two timber storeys overhanging on corbels, a cumba bay over the road side and one over the sea
  front, framed windows half lit at night, belt course, corner boards, deep-eaved hipped roof with rafter tails, chimney, stone quay
  shelf with kerb and mooring bollards) and a 12 m stone quay module. LOD0, LOD1, LOD2 per yali, baked vertex AO. Real counts after
  AO (`landmark_yali_report.json`): yali a 6,558 / 1,173 / 64 tris, b 5,532 / 1,053 / 64, c 7,246 / 1,269 / 64, d 4,414 / 825 / 64;
  quay 324 / 60. LOD0 has 8 surfaces (M_Timber, M_Trim, M_Stone, M_Paving, M_Roof, M_Glass, M_Dark, M_Iron), LOD1 7, LOD2 4.
- `game/world/istanbul_bogaz/bogaz_waterfront.gd` (BogazWaterfront, node `Waterfront` in `istanbul_bogaz.tscn`): reads the centreline
  JSON, places 5 yali (3 on Low) on the sea side beyond the railing at s 214, 457, 522, 588 and 689, clear of the mosque quay and both
  piers, fills open stretches with the quay module (MultiMesh chunks of 6, 13 modules), and sails two more ferries (one on Low) at x 556
  and 600. Materials are code-side from CC0 sets already shipped (planks, sandstone, pavers, clay), triplanar, tinted per variant,
  baked AO from vertex colour; at dusk and night a faint warm wash keeps the houses from going black. No download in this lane.
- `bogaz_shore.gd` and `bogaz_shore.gdshader` (far Asian shore): the pink came from big saturated terracotta roof hats, a pastel plaster
  palette, and the scene fog bleaching the hill toward white. Now: smaller houses (7 to 12.5 m), roofs of gable, cross-gable and flat grey
  concrete, plaster weighted to cream, grey, sage and ochre, terrain painted in pine, scrub, olive, dry grass and earth patches, own
  aerial perspective per depth (`_haze_k`, colour per time of day) so each ridge turns bluer, `disable_fog` and `fog_disabled` on the
  shore materials (fog still acts on everything else), an albedo scale of 0.5 (the first capture with the new colours was snow-white:
  the day light lifts albedo about 2.7 times), crest raised to 238 m so the FarScenery photo band (225 m) no longer shows over it, and
  the six far mosques merged into one MultiMesh (shore draws 11 to 7).
- `game/devtools/scenarios/bogaz_landmarks.gd`: capture scenario, four sea-side views (mosque, shore, bridge, quay) per time of day.
- Tests: `test_istanbul_bogaz_waterfront.gd` (3 tests: placement and keep-out, materials and cost, kit LODs and bounds).
  `test_istanbul_bogaz_shore.gd` unchanged and passing (7 draws, about 97.6k tris). `test_istanbul_bogaz`, `test_far_scenery`,
  `test_landmarks`, `test_bogaz_stay_on_road` pass.

Evidence: `evidence/screens/bogaz_r2/before` (base cb6994b3) and `after`, side by side in `sheet_*.jpg`. The first before set of
mosque and shore views was black (the scenario cut to its camera before the intro fade ended); it was retaken from a clean worktree of
the base with the fixed scenario, so every before frame is real.

Counts (committed harness JSON `evidence/screens/tod_tracks/bogaz_*.json`, `perf.draw_calls` / `perf.primitives` = the maximum over a
60-frame probe; desktop RTX 5060 Ti, 1920x1080; chase view 10 s after GO, the shipping camera). An earlier version of this section quoted
243 to 267 draws and 399k to 421k primitives from the `COUNTS` console line, which is a different measurement and is not committed; it
disagreed with the JSON and is withdrawn. The JSON is the number of record.

A/B in this fix pass, same code, same machine, only the `Waterfront` node removed (yali, quay, extra ferries). Shore rework stays in both:

| shot | without Waterfront | with Waterfront (LOD0 110 m, first shipped) | with Waterfront, LOD0 80 m (now) | Waterfront cost now |
|---|---|---|---|---|
| day, High | 331 / 447,068 | 335 / 466,453 | 339 / 454,677 | +8 / +7,609 |
| sunset, High | 354 / 450,210 | 354 / 467,199 | 359 / 456,997 | +5 / +6,787 |
| night, High | 393 / 599,974 | 396 / 618,187 | 394 / 618,187 | +1 / +18,213 |
| night, Low | 258 / 325,112 | 262 / 335,609 | 262 / 334,548 | +4 / +9,436 |
| day, Low | 251 / 324,860 | 254 / 335,405 | 259 / 323,457 | +8 / -1,403 |

(Draw calls move by about 5 between runs; read them as a band, not a point.) Budgets: High 500 draws / 450k primitives, Low 250 draws.
**Not all four are inside.** Day and sunset High are 5k to 7k primitives over 450k, night High is 168k over, and Low is 9 to 12 draws over 250 at night and by day. The Waterfront is only about 7k to 18k of that. Without it Bogaz is
already over budget (447k, 450k, 600k; Low 258 and 251 draws), so the overshoot comes from the road, buildings, lights and shadow passes, not from the yali.
The committed cb6994b3 JSON (344k day, 398k night, 250 Low) is lower than the without-Waterfront A/B above; that baseline JSON was not re-measured
from a clean checkout of cb6994b3 in this pass, so how much of the gap is the shore rework and how much is round-1 drift is unknown. The Bogaz track
is therefore not claimed to be inside the budget; closing it needs a city-side lane (night light and shadow cost), outside this lane's files.
Change in this pass: the Waterfront LOD0 range went from 110 m to 80 m (Low 70 to 45 m) and LOD1 to 260 m (Low 170 m), which takes about 12k primitives
off day and sunset High; night High and Low are unchanged within noise.
Sea-side views from the road (`bogaz_landmarks`), draws / primitives before to after: day mosque 169 to 174 / 217,461 to 232,417,
shore 47 to 50 / 161,309 to 182,871, bridge 60 to 62 / 177,126 to 193,312, quay 166 to 171 / 241,756 to 263,220; night Low mosque 149 to 152,
shore 42 to 44, bridge 52 to 52, quay 147 to 150 draws. Those sea-side numbers come from the `bogaz_landmarks` scenario `COUNTS` line (not committed as JSON), taken before the LOD change above. Frame time in the chase view is 2.7 to 3.0 ms High, 2.3 to 4.0 ms Low.

What the frames show (all looked at, before and after side by side):
- Day far shore (`sheet_bogaz_shore_day`, `sheet_bogaz_quay_day`, `sheet_bogaz_day`): the salmon and white backdrop is a green and
  grey layered hillside with brown, grey and flat roofs and a bluer back ridge. It reads as a real hillside now, but the houses are still
  plain boxes and gables at 700 m: closer to a model town than to a photograph. Not 90 percent on its own.
- Sunset and night shore: the same warm sunset glow and lit windows as before (a first attempt with fog off at every hour turned the sunset
  shore into a black silhouette and was reverted for dusk and night).
- Yali: read as Bosphorus waterfront houses from the road (timber walls, cumba, boat sheds, corbels, lit windows, floodlit at night). Seen
  from the chase camera they stand beside the railing as one or two houses at a time. Weak points: the plinth and quay shelf are plain
  boxes, the roof tiles are a flat colour with a clay texture, no boats in the sheds.
- Mosque and bridge: unchanged and good (mosque views, bridge views). The bridge still has no Blender LODs.
- Ferries: the two new ones are far out and small in the shore frames; not clearly visible in the chase view.

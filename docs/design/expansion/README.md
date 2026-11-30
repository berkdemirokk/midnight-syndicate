# Authentic Istanbul expansion: design plan

Status: DESIGN ONLY (2026-11-30, base `f4ca1a6d`). No Godot or Blender was run, no game code changed. Everything
here is a plan to be built on a separate feature branch after the release blockers are closed.

Files: this README, `dolapdere.md`, `taksim.md`, `nisantasi.md`, `yildirim.md`, `ENGINE_ELEVATION.md`, `BRANDS.md`,
`tracks/<district>_centerline.json`.

## Evidence quality (read first)

- OpenStreetMap through Overpass: street names, `highway`, `lanes`, `oneway`, `surface`, `maxspeed`. Several
  geometry and building queries returned HTTP 429/502 (server at capacity), so building footprints and heights are
  NOT measured. Only 16 levelled Nisantasi buildings came back (5-8 storeys dominant, max 13).
- No `width` or `incline` tags exist in these areas. All road widths are engineering estimates (lanes x 3 m, parking,
  pavements).
- Elevations: Yildirim comes from SRTM-derived samples (30 m grid, +-5 m noise). Dolapdere, Taksim and Nisantasi are
  ESTIMATES from published descriptions (Taksim square 85-100 m, Golden Horn 0 m). A DEM sample (SRTM or Copernicus,
  both free) is a gate before any layout build (phase 2 entry).
- Centrelines are hand-simplified, adapted and PROPOSED. They are not OSM geometry.

## District roles

| District | Role | Track(s) | Length | Height (local) |
|---|---|---|---|---|
| Yildirim (Bayrampasa) | Starting career region: gentle, friendly, teaches braking | Yildirim Loop (closed) | 1.63 km | -2.4 .. +17.4 m, steepest about 6 % (40 m window) |
| Dolapdere | Valley floor and hill climb: workshops, valley chase, hairpin | Dolapdere climb (point to point, feeds the hill loop) | 1.36 km | 28 .. 74.9 m adapted (real estimate 95 m), 8.3 % max adapted |
| Taksim | Ridge hub of the network: apron, avenue, hotels | Taksim Ridge Loop (closed); apron is also the top of the hill loop | 2.0 km | 88 .. 103.5 m, 2.1 % |
| Nisantasi | THE PRESTIGE DISTRICT: premium gallery, elite and supercar events, wet stone streets | Prestige Loop (closed) | 1.24 km | -2.9 .. +5 m, 2.3 % |

Network (one world, three hand-off gates, global heights):

- Dolapdere top (adapted 74.9 m local) hands off to the Taksim apron (88 m). Per-district height offset: Dolapdere +13.1 m
  (so the valley foot reads about 41 m, consistent with the Taksim estimate of 40-50 m).
- Taksim Harbiye node (103.5 m) hands off to Nisantasi (local 0 = about 98.5 m global, so the Nisantasi top 5.0 m = 103.5 m).
- Offsets live in a small per-district table in the layout config, never in the centreline files.
- Route facts: Dolapdere to Taksim climb about 1.4 km at 4.8 % average (adapted 3.4 %); Tarlabasi down-link about 1.0 km
  at 5-6 % (to be authored); Taksim to Nisantasi about 0.8-1.8 km at 1-2 %. Honest note: Nisantasi itself is a flat
  ridge. The height drama of the network is Dolapdere to Taksim.
- A true multi-route network does NOT fit the one-closed-RacingLine-per-scene contract (`ENGINE_ELEVATION.md`).
  Phase 1 ships closed loops that meet at shared hub kit and matching heights, plus a map that draws the network.

### Tracks as scenes (what actually gets built)

1. `istanbul_yildirim`: Yildirim Loop.
2. `istanbul_dolapdere_taksim`: closed hill loop. Climb Dolapdere (1.36 km), half-lap the Taksim apron, descend the
   Tarlabasi down-link back to the valley foot. About 3.0 km, 28 to 95 m real estimate. Single closed RacingLine.
3. `istanbul_nisantasi`: Prestige Loop plus the Valikonagi sprint as a point-to-point event on its own line.
4. `istanbul_taksim` (Ridge Loop): optional, phase 5, only if budget allows.

## Career placement (does not break saves)

Current state: 4 main chapters (`MAIN_DISTRICTS = 4`) and 1 side district (Galata, id 5) in
`game/race/districts.gd`; `test_events.gd:39` counts 49 events (the directive says 48; the test is the source of truth).

- Never reorder events. Append only (the unlock ladder runs in order; `ENGINE_ELEVATION.md` section 3).
- Add three SIDE districts (not chapters): 6 Yildirim, 7 Dolapdere-Taksim, 8 Nisantasi. `MAIN_DISTRICTS` stays 4.
- Yildirim as the starting region: its 6 events are `"open": true` so they exist from first launch, and the district map
  draws Yildirim first (`from` = none, node placed left of City 01). Existing chapter 1 stays intact; Yildirim is an
  on-ramp, not a replacement. Starter events: Mahalle Isinma (time trial), Simit Firini Kosusu (3 laps), Cumba Sprint,
  Dolmus Slalom (traffic), Okul Cikisi (drift), boss "Kir Kahvesi Abisi".
- Dolapdere-Taksim: 6 events (sprint climb, hairpin drift, hill-climb time trial, valley pursuit, downhill run, boss duel).
  Boss opens at 1500 reputation (chapter 2 level) and a podium in each qualifier. Reward 9 000.
- Nisantasi: 6 events (Prestige time attack 3 laps, Valikonagi sprint, Night Concours hot lap on wet asphalt, Gallery
  Showcase (cinematic, car unlock, not a race), elite invitation race, boss). Classes `gt,super,hyper`, rep 4 500, reward 14 000.
  Premium gallery: the Hunkar Motor Salonu showroom is the unlock and event hub.
- Total +18 events (49 to 67). Existing 30 cars untouched; cash rewards stay inside the `tools/economy_sim.py` 1.5-2.0 band
  (re-run before integration).
- Save: bump `CURRENT_VERSION`, add one `if version < N` step in `core/game_state.gd` `_migrate` (no data to convert;
  `_sanitize` already tolerates unknown district ids).
- Seven-file minimum per district (config, layout, scene, events, districts, i18n, test) plus UI: `district_map.gd` NODE_AT,
  `event_select.gd`, `free_race.gd`, `i18n.gd` (TR and EN). Update `test_events.gd`, `test_modes.gd`, `test_domination.gd`,
  `test_goals.gd`, `test_career2.gd`, `test_career_bot.gd`.

## Engine work (details in `ENGINE_ELEVATION.md`)

Gentle grades are proven (max 3.4 % shipped); Istanbul hills are not. Work, smallest first:

1. Per-config `z_sigma` (6 m smoothing flattens a 10 % crest) and `grade_max` assert in `build_road.py`.
2. `Track`: store `_y`/`_slope`, progress search rejects candidates with |dy| > 3 m, speed profile gets a `g * slope` term,
   slope-aligned reset basis.
3. Hillside ground per side (the global `GZ = -0.3` plane is wrong on a slope), retaining walls.
4. Spline-height test zone FIRST: 300 m hill strip (+8 % for 80 m, crest, -10 %), before any district art.
5. Dolapdere vertical adaptation: real estimate scaled by 0.7, so the cap stays at about 8 %. Raise toward the real
   figure only after the zone proves the suspension and AI.

## Shared Istanbul kit plus per-district kits

Shared kit (built once, reused by all four, in `assets_src/world/istanbul_kit/`, Blender Python modular generator):
- Apartman facade families as MODELLED geometry, never photo planes: stone/stucco/concrete-apartman bodies with
  rusticated plinth, cornice, shutters, balcony and cumba modules (open, glazed, wrought iron), shopfront slot with
  roll-down shutters, awnings. Per-facade 4+ colours, heights differ by 1-3 storeys, widths 6-24 m, uneven party walls.
- Roof props (water tank, dish, AC, chimney flue), chamfered corner block, retaining wall 2 and 4 m, stepped lane.
- Road/pavement modules: kerb 12-15 cm, pavement 1.0-3.5 m, sett and paving-stone strips, drain, manhole.
- Street furniture: mixed lamps (cobra-head, LED, cast iron), tree pits (plane, linden), bollards, bus shelter.
- Sign set: Turkish blade/fascia signs, text from `BRANDS.md` only (invented names), trim-sheet lettering.
- Textures: CC0 only (Poly Haven, ambientCG) for plaster, stone, setts, asphalt; wet asphalt uses the existing shader.

Per-district kits are listed in each district file (workshop strip and tyre stacks for Dolapdere; apron, cultural hall,
mosque, hotel towers and tram for Taksim; luxury shopfronts and gallery for Nisantasi; tea house, bakkal, minibus for Yildirim).

## Mobile budget

From `GRAPHICS_BENCHMARK.md` (desktop only, no iPhone measured): Low preset 250 draws, 450k primitives; Low is the binding
preset and already tight (Bogaz sunset misses it). Target for every new district at race pace, worst view, Low: at most
230 draws and 230k primitives. Rules: each facade module is a MultiMesh instance per chunk, building LOD0 to 45-50 m,
LOD1 to 150-180 m, MultiMesh far LOD2, props MultiMesh per chunk with `prop_far_end_m` 200-250, lit-shop emission capped
per 240 m chunk, parked cars per-cell MultiMesh, occluders on first-row buildings, merged chunk colliders. Desktop numbers
are named as desktop; "mobile ready" is never claimed before a real iPhone run.

## Licensing

- OSM data is ODbL, used only as a REFERENCE to hand-author simplified centrelines and proportions. No OSM database, tile
  or extract ships. Credit line in `game/ui/credits_third_party.txt`: "Street layout inspired by data (c) OpenStreetMap
  contributors, ODbL, openstreetmap.org/copyright". Owner sign-off requested (B22).
- Textures CC0 only. Models modelled in-house. No Google Maps or Street View imagery, no other game's assets.
- Real street names are used. Every shop, hotel and luxury name is invented (`BRANDS.md`); logos are original marks, none copied.
- Taksim Square is a sensitive civic site: no crowds, flags, slogans or political context in gameplay. Tesvikiye Mosque is
  modelled respectfully, no gameplay on its forecourt.

## Phased build plan and gates

Branch: `feature/istanbul-expansion` (separate from the release candidate). Nothing merges until phase 6 passes.

| Phase | Work | Acceptance gate (all four must pass where relevant) |
|---|---|---|
| 0 | Close existing release blockers in BLOCKERS.md (B19-B21 and others). Expansion does not start on the release branch | Owner confirms blockers closed or accepted |
| 1 | Engine elevation: test zone, `Track` y-awareness, `z_sigma`, `grade_max`, hillside ground | Collision: ray grid vs mesh, gap < 2 cm, no lips at 2 m seams. AI: 5 cars x 3 laps, zero new stuck/reset vs flat baseline (limits 8 total, 3 per car), clean solo lap `reset_count` 0. Perf: median frame within +3 %. All existing tests green, 0 script errors |
| 2 | DEM check of all four centrelines; shared kit v1; Yildirim end to end (smallest, flattest; proves the kit) | Visual: capture harness day/sunset/night, 6+ distinct facade families in view, scored like the City/Galata gate (current 83/100) and no item on the "not accepted" list. AI, collision, perf as phase 1 on the real track. Budget 230 draws / 230k prims Low |
| 3 | Dolapdere-Taksim hill loop: hairpin, climb, apron, down-link | Same four gates, plus: grade at or below cap, no crest air-time on a clean line, camera does not clip the crest, AI uphill/downhill speed caps hold |
| 4 | Nisantasi Prestige Loop, gallery, wet asphalt, Valikonagi sprint | Same four gates, plus gallery unlock flow and class gating tests |
| 5 | Optional Taksim Ridge Loop; network map; TR/EN strings; credits | Same four gates for the new loop |
| 6 | Integration: events, districts, migration, UI, tests, `economy_sim` re-run, credits, ASSET_MANIFEST and licences | Whole suite green, career bot run (80 races) no new blocked event, save round trip from the current version, all earlier gates still pass. Merge only then |

Every phase: capture evidence from the harness only, desktop numbers labelled with the machine, one capture pass per batch.

## Risks

- Elevation: Dolapdere real grades (about 12 %) exceed what the arcade suspension and AI profile are proven for; mitigated by the 0.7 adaptation and phase 1.
- Budget: dense Istanbul fronts versus Low preset; Bogaz already over. Mitigated by kit reuse, but an optimisation pass may be needed first.
- Data quality: Overpass outages, estimated heights and widths; a DEM and a second Overpass attempt (small bbox, pauses) are phase 2 inputs.
- Look: hand-modelled facades can still read as repeated boxes; the 6+ families per view gate and the per-3rd-block variation rule guard this.
- Scope: network of connected routes is deferred; people may expect free roaming. Say so in store copy.
- Brand names: generic Turkish words; same-named small shops may exist (`BRANDS.md`). Owner check at TURKPATENT before shipping.
- Schedule: roughly four districts of art on a Haiku-default subagent model; Yildirim first limits sunk cost.

## Open owner decisions

1. OSM ODbL attribution wording sign-off (B22).
2. Brand-name clearance at TURKPATENT (trademark database) before shipping; the web search used here is weak for Turkish micro-businesses.
3. Approve the 0.7 vertical adaptation for Dolapdere (real hills are steeper).
4. Confirm Yildirim as an on-ramp (side district, open events) rather than a new chapter 1 in front of City 01.
5. Defer the true multi-route network (closed loops plus hubs only).

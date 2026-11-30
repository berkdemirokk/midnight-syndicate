# Maslak towers and Neon Wharf harbour (lane env-maslak-wharf, 2026-11-30)

Scope: Istanbul architecture for the Maslak - Levent business district and the City 01 waterfront ("Neon Wharf"). Original geometry only,
no real makes, logos or scanned buildings. All numbers below are desktop (Windows 11, RTX 5060 Ti, Mobile renderer), not iPhone numbers.

## Maslak: office tower kit (`assets_src/world/kit_towers_maslak`)
`build_towers.py` (Blender 5.3, imports the helpers of `kit_buildings/build_buildings.py`) writes 17 GLBs `bld_mt_<family>_<a|b|c>`:

| family | idea | heights (m) |
|---|---|---|
| slab | wide podium, one tall slab set back, vertical aluminium fins or floor bands | 116 to 155 |
| stepped | three shafts, planted terraces on the setbacks | 101 to 145 |
| sloped | slender tower, sloped metal crown with slot lines | 108 to 147 |
| drum | 14-sided glass cylinder, metal rings every 4 to 5 floors, crown ring | 96 to 135 |
| twin | two blocks of different height on one podium, glazed link bridge | 123 to 133 |
| mid | 9 to 15 floor office block, punched windows with deep reveals and sun louvres | 38 to 60 |

Every tower: real ground floor (lobby with double doors, glazed transom and lit interior card, retail cells with sign anchors, canopy that
stays inside the 1.45 m the layout reserves), podium ribbon glazing, curtain wall with mullion boxes (0.18 m deep), spandrel panels,
floors lit in blocks (a lit floor, a dark floor) instead of random single panes, plant screen with louvres, window-cleaning gantry and a
mast with an aircraft light. LOD0 7.5k to 20k triangles (the old kit towers: 10 to 13k), LOD1 at most 26 %, LOD2 one hull per volume,
one box collider. Only existing `M_` material names, so `MaterialLibrary` is untouched.
`ship_towers.py` copies GLBs to `kits/istanbul` (the `CityBuilder._bld_path` fallback folder), impostor atlases to `kits/buildings/textures`
and writes `kits/towers/catalog.json` (the original building catalog + the new buildings; the Maslak and City 01 scenes point
`catalog_path` at it).

Maslak data changes (`configs/istanbul_maslak.json`, regenerated layout, `istanbul_maslak.tscn`):
- Pools per district use the new families (Esentepe Row keeps two old neon mid-rises for an old-and-new mix).
- Fascia signs: `sign_p` 0.6/0.85/0.5/0.85 to 0.3/0.4/0.25/0.4 (441 to about 70 sign placements); sidewalk clutter cut to scooters, hydrants and
  news stands; fewer side-lane kiosks and steam vents.
- Viaduct guardrails on (260 segments), davit LED street lamp (`lamp_davit_led`, curved arm, one flat head) instead of the double head lamp.
- Glass tint: pale cool white lit panes and softer blue-green albedo (was saturated cyan); LED crown strips off (`crown_color` alpha 0).
- Second row and skyline cards raised for far city depth: 109 to 254 LOD2-only blocks, 4 to 7 skyline cards.

## Wharf: harbour kit (`assets_src/world/kit_harbour_wharf`)
`build_harbour.py` writes 8 buildings: arched shipyard hangar (a) / sawtooth shop (b), old brick customs house with hoist beam and
chimney (a) / ochre plaster bonded store (b), logistics hall with dock doors and office wing (a) / cold store with stacks (b), port
office with a signal mast (a, b). `build_props.py` writes the ship-to-shore crane (boom raised, red aircraft lights), three weathered
container stack layouts with real corrugation relief and corner castings, a 28 m high mast (8 flood heads, 3 spot lights) and the
Maslak davit lamp. Waterfront pool in `configs/city_01.json` mixes old and new; `bay` backdrop uses the new cranes and stacks; three high
masts on the quay side; fewer neon fascia signs on the Neon Strip.

## Not changed (outside the lane)
`city_builder.gd` land-side dressing still places the old `gantry_crane` and `container_stack` props (hard-coded names), and the
floodlights above them; `material_library.gd` container colours are flat colours.

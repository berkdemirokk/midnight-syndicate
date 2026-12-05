# Wave 7 environment: Bogaz architectural depth, materials and variety

Branch `wave7/env`, based on `333ed491`. Everything here was captured with the real race scene through
`tools/ui_capture.py` on the dev PC (Windows 11, RTX 5060 Ti, Godot 4.7.2, Mobile renderer). Desktop numbers, not
iPhone numbers.

This wave deliberately does **not** repeat the Wave 6 night work (illuminated Turkish shop signs, lit shop windows,
warm facade wash, the bridge cable necklace, pavement-tree thinning). It works on geometry depth, materials,
silhouette variety and the cost that pays for them.

## What changed

`game/world/street_fronts/photo_fronts.gd`, `game/world/street_fronts/storefront.gd`:

- **The photo face runs to the pavement, and the 3D storefront is a near-field prop.** The street face of a row
  house used to start above the shop band; now the picture is drawn full height, and the 3D storefront (stone
  pilasters, cornice, reveals, frames, door, glass; about four fifths of a house's triangles) moved to its own
  `Shops_NNN` mesh with `visibility_range_end = 55 m` (7 m fade). Past that distance the picture's own shop band
  reads instead. Measured A/B at the Bogaz launch peak (Low): 238,560 primitives at every distance against
  229,014 with the 55 m split, i.e. the LOD pays back 9.5k primitives and 24 draws. A 40 m split saves only 112
  more, so 55 m is the knee.
- **Real upper-floor depth on the Bogaz rows.** `Storefront.build_depth` adds an eave cornice on every house, a
  storey string course on most, and a seeded balcony or bay window (cumba) on about 38 % of houses. All of it is
  merged into the row's stone trim surface: same material, one extra draw per row, no new shader.
- **The row is no longer one flat plane or one repeated silhouette.** Each house steps back from the front line by
  0-0.42 m, varies in height by ±8 % and gets its own stone tone; all from the per-house id, at no triangle cost.
- **Storefront material depth:** the glass sits 0.45 m behind the wall face (was 0.3) and the opening has a stone
  step, so the reveal and the room behind read at the chase angle.

`game/world/istanbul_bogaz/bogaz_shore.gd`: the six mosque silhouettes on the far crests used one scale each; now
each crest gets its own size and turn (1.12-1.62) from the same instanced mesh, so the shore stops repeating one
landmark.

## Budget

`car_launch --track=bogaz --phone-profile --at=12`, peak TOTAL primitives (all passes), budgets Low 230,000 / 230
draws and High 450,000 / 500 draws. Log lines in `budget_car_launch.txt`.

| run | Low primitives | High primitives |
|---|---|---|
| before this change (`333ed491`, Low measured here) | 228,904 | 386,525 (recorded in PROGRESS.md at the Wave 4 merge; the full-shop A/B below measures 386,628 on this tree) |
| after this change | **229,014** | **381,610** |
| A/B: 3D shop at every distance | 238,560 | 386,628 |
| A/B: shop LOD at 40 m | 228,866 | - |
| A/B: no facade depth | 228,574 | - |
| A/B: no 3D shop at all | 228,096 | - |

Draws at the Low peak: 193 (budget 230). High peak draws: 236 (budget 500). The added depth costs 440 primitives at
the Low peak; the storefront LOD pays it back many times over (9,546 at Low, 5,018 at High). Both presets stay
inside their budgets, Low with about 1k to spare.

## Tests

Headless suite, targeted files (all pass):
`test_photo_fronts` (6), `test_photo_rows_look` (6), `test_street_props` (1), `test_street_fronts` (5),
`test_istanbul_bogaz_shore` (4), `test_city_01` (12).
`test_photo_fronts` gained `test_bogaz_rows_have_facade_depth` and now checks the shop LOD range per row;
`test_photo_rows_look` now checks the street face reaches the pavement (no hole past the shop LOD).

## Captures

Same command, same race timestamp (10 s after GO), same preset and phone profile before and after:
`tod_tracks --only=bogaz:<tod> --preset=<low|high> --phone-profile`. 1920x1061 (the phone profile at the capture
window size), night and day, night High and Low. `before/` and `after/` hold the PNGs; the after sidecars are next
to them. The `*_left`, `*_shops` files are 1:1 crops of the same regions of the same frames (no resize) to look at
the facades without the whole frame.

Render block of the after frames (from the sidecars): preset high / low, `phone_profile: true`,
`lighting_valid: true`, `rendering_method: mobile`, `msaa_3d` 2 (High) / 0 (Low), `screen_space_aa: off`,
`anisotropic_filtering` 16 (High) / 4 (Low), adapter `NVIDIA GeForce RTX 5060 Ti`, 3D scale 1.0.

| frame | preset | draws | primitives (60-frame probe) |
|---|---|---|---|
| `night_high` | High phone | 273 | 293,921 |
| `night_low` | Low phone | 154 | 186,809 |
| `day_high` | High phone | 227 | 276,320 |

## Golden compare (diagnostic only)

`golden_compare --manifest=evidence/golden/manifest.json --candidate=evidence/screens` reports `bogaz_day` and
`bogaz_night` as RANGE_BROKEN, as it already did for the before frames (the same two frames were run through the
same tool and came back RANGE_BROKEN before the change; the night ranges were already noted as broken in
PROGRESS.md). No new range status was introduced. The report and the Bogaz night side-by-side are kept in
`golden_compare/`. A person looks at the picture; the metrics are tripwires.

## Remaining gaps

- No iPhone measurement: all numbers are the dev PC with the phone detail profile.
- The shop LOD switch at 55 m is a visible detail change when a row crosses the fade; the picture's shop band is a
  flat poster at that distance, which is the trade the budget buys.
- The balconies and bay windows are stone boxes with a glazed inset: no railings, no timber cumba texture.
- The upper-floor windows are still the picture's windows, not recessed geometry; only the shop band, string
  courses, balconies and bays are real geometry.
- The far-shore mosque variation is a scale/turn/tint change, not new models.

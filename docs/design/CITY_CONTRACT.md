# City contract (schema 1)

Code: `game/cities/city_catalog.gd` (`CityCatalog`). Manifests: `game/cities/<id>/city.json`. Test: `game/tests/test_city_catalog.gd`.

A city is an extension of the one game, not a second engine. It brings tracks, events, a career ladder, strings and an
optional purchase entitlement; races run through the same `RaceConfig` -> `race_scene` -> `RaceManager` path as Istanbul.
Garage, cars, upgrades, cash, reputation and XP stay global (one profile).

## Manifest keys
| key | meaning |
|---|---|
| `schema` | 1 |
| `id` | stable id, equals the folder name; never renamed (saves and skus use it) |
| `order` | menu order (Istanbul 1) |
| `default` | true only for Istanbul; the default city must be `available` |
| `asset_version` | semver of the city's content drop |
| `country`, `country_names` | ISO code and localized country name |
| `names`, `tagline` | `{lang: text}`; `en` required |
| `languages` | languages the city's strings cover (Barcelona: en, tr, es, ca) |
| `availability` | `available`, `in_development`, `coming_soon`, `hidden` (rules below) |
| `entitlement` | `{"free": true}` or `{"free": false, "sku": "...", "proposed_price_usd": n}`; sku must be in `IapCatalog.CITY_PRODUCTS` |
| `preview`, `preview_is_capture` | optional image; the UI only calls it gameplay when it is a capture-harness frame |
| `events_source` | `event_catalog` (Istanbul: the legacy ladder in `race/events.gd`, unchanged) or `inline` (default) |
| `tracks[]` | `{id, scene, state: playable|planned, names}`; a `playable` track's scene must exist |
| `events[]` | EventCatalog schema plus `track_id` and `city_chapter`; never `chapter` (that is the Istanbul district key) |
| `career` | `{chapters[], ladder[]}`: ladder = event order |
| `strings` | `{key: {lang: text}}`; `I18n.t()` falls back to these, so `event.<id>.name` keys work everywhere |

## Rules
- `available`: playable when owned (free, or `GameState.iap_owns(sku)`); purchasable when paid and not owned.
- `in_development`: listed with an IN DEVELOPMENT badge, never purchasable, playable only in debug builds
  (`OS.is_debug_build()`: editor, tests, CI) or with `CityCatalog.dev_override` (tests/captures).
- `coming_soon`: teaser card only. Not playable, not purchasable, no track shown as playable.
- Release builds list only `available` cities (decision of 2026-12-14): a city in development or a teaser is
  content the player cannot reach, so the 1.0 release shows Istanbul only and the main menu hides the CITIES link
  while one city is listed. Debug builds (editor, tests, CI, the capture harness) list all of them as before.
- `EventCatalog.find(id)` falls back to `CityCatalog.city_event(id)`; `EventCatalog.index_of/count/next_id` stay Istanbul-only,
  so the legacy ladder, districts and quick race are untouched.
- City event unlocks: city playable + track `playable` + podium in the previous raceable ladder event (win after a `boss`).
- Save: `profile.city.selected` (missing in old saves = Istanbul, no version bump). City purchases use the existing `iap` block.
- Store: `IapCatalog.skus()`/`store_ids()` add a city sku only while its city is `available` (unfinished cities are never
  offered, StoreKit is not even asked). `sku_of`/`sanitize`/`iap_record` always recognise city skus so restore never loses one.
- Isolation: Barcelona code and assets live under `game/world/barcelona_*`, `game/assets/world/kits/barcelona/`,
  `game/assets/world/barcelona_*`, `assets_src/world/kit_barcelona/`, `assets_src/world/tracks/configs/barcelona_*.json`.

## Adding a city
1. `game/cities/<id>/city.json` with `availability: coming_soon` (teaser) or `in_development`.
2. Build tracks with the shared pipeline (`assets_src/world/tracks/build_road.py`, `build_layout.py`) and a city kit.
3. Flip a track to `playable` when its scene exists and its race test passes.
4. Add the sku to `IapCatalog.CITY_PRODUCTS` and App Store Connect; flip the city to `available` only when finished.

## Known limits
- StoreKit 1 receipts are not validated on a server (none exists, zero-cost rule). The entitlement is the local save record,
  guarded against duplicate transaction ids. A jailbroken device can grant itself a pack. Documented in BLOCKERS.md.
- Real iPhone purchase and restore of a city pack: NOT RUN.

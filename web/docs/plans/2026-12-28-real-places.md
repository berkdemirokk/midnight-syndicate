# Real places against the game (2026-12-28)

Research and comparison only. No code was changed.

How to read this:

- "Seen" means seen in Wikimedia Commons search-result thumbnails in the built-in browser. Thumbnails only; no files downloaded.
- Hex colours and storey counts marked "~" are estimates by eye from those thumbnails, not measurements.
- "NV" means not verified.
- Lamp colour temperatures (kelvin) could not be verified for any place. The values given are design targets. The game's single lamp colour is `LAMP_RGB` in `world/kit.ts`.
- "Game now" comes from the code and from `shots/detail/str_*.png` of today. Files are under `src/race/`.
- Nothing here asks for a real brand, shop name, logo, livery or copied texture.
- Road width (about 15 m, three lanes) is gameplay. No change is proposed to it, although İstiklal, Balat and Kyoto are far narrower.

## Search pages used

Commons search base: `https://commons.wikimedia.org/w/index.php?title=Special:MediaSearch&type=image&search=`. The "S:" terms below go after it.

## 1. Boğaz Sahili (coast): the Ortaköy stretch of the European Bosphorus shore

S: `Ortaköy square mosque Bosphorus bridge`. Also https://en.wikipedia.org/wiki/Ortak%C3%B6y_Mosque

| Real | Game now | Change |
|---|---|---|
| Mosque at the water on the pier square: single dome, two slim minarets, pale cream stone (~#d8ccb4), bridge behind it | GLB mosque at s=560, `span.ts` bridge, `quay.ts` square with stalls, yalı houses, ferries | Nothing needed. Keep the mosque floodlit pale and warm (`world/landmarks.ts`) |
| Stone-paved square with pigeons; open water edge | Present | None |
| Waterside houses 2-4 storeys, timber, wide eaves (NV) | `yali()`, coast floors 2-4 | None |

## 2. İstiklal and Taksim (beyoglu)

S: `istiklal caddesi tram street`. https://en.wikipedia.org/wiki/%C4%B0stiklal_Avenue and https://commons.wikimedia.org/wiki/Category:%C4%B0stiklal_Caddesi

| Real | Game now | Change |
|---|---|---|
| Pedestrian street, about 1.4 km, **granite block paving** across the whole width, rails set in it (seen) | Asphalt, white lane dashes, kerbs | `setts: [0, 660]` in `place.ts`; grey granite variant (~#6f6c68) of `setts()` in `world/road.ts` |
| Red and cream wooden tram, Taksim to Tünel (seen) | `tramcar()` and rails exist | None |
| 19th and early 20th century masonry, ~4-6 storeys, neo-classical and art nouveau, tall windows, iron balconies | floors 3-5, tall 1.08, ornate fronts | None, apart from budget headroom |
| Dense warm string lights and flags overhead (seen) | `garland`, flags in `world/sets.ts` | None |
| No arch across the avenue (none seen) | Large stone gate at 0.45 of the lap | Remove `G(...)` in `world/sets.ts` PIECES. Saves triangles |
| Church behind a forecourt, consulates, Taksim monument, Galatasaray gate | `church()`, `consulate()`, `square()` | None |

## 3. Nişantaşı: Teşvikiye and Abdi İpekçi

S: `Nişantaşı street`. https://en.wikipedia.org/wiki/Ni%C5%9Fanta%C5%9F%C4%B1 (found by search, not read in full)

| Real | Game now | Change |
|---|---|---|
| Stone apartment blocks ~6-7 storeys, rounded or wedge corners, bay projections, cream and grey (~#cfc3ae, ~#9aa0a4) with some red brick | floors 4-5, rounded `block()` | floors 5-6 in `place.ts` only if the triangle budget allows |
| Rows of one-colour dome awnings on the smart fronts, orange-red (~#d8542a) on one building seen | Mixed awnings | For the `smart` street use one awning colour per building (`world/houses.ts`) |
| Street trees (species NV) | Plane trees meeting overhead | Looks plausible; keep |
| Tall grey street lamps (NV) | Black lantern post | Optional `streetLight()` (see 5) |

## 4. Galata: Galip Dede slope and the tower square

S: `Galata tower street view`, `Galip Dede Caddesi`. https://en.wikipedia.org/wiki/Galata_Tower

| Real | Game now | Change |
|---|---|---|
| Tower 62.6 m to the roof tip, outer diameter 16.45 m, rough stone, conical lead roof, gold finial | `tower()`: about 68 m, R about 8.7, conical roof, gallery arches | Matches closely. None |
| Tower closes the view up a narrow lane of 4-5 storey houses, pale green, cream and dusty red (seen) | floors 3-5; tower beside the road at s=462 | Keep the sightline clear: remove both gates (`world/sets.ts` galata) |
| Music shops with instruments hung outside (seen on Galip Dede) | Generic shop signs | Guitar and saz silhouettes painted into one shop picture (`world/atlas.ts`). No names |
| Stone-paved slope near the tower (NV) | Asphalt | `setts` for a short range round s=460 (`place.ts`) |

## 5. Bağdat Caddesi

S: `Bağdat Caddesi`. https://en.wikipedia.org/wiki/Ba%C4%9Fdat_Avenue

| Real | Game now | Change |
|---|---|---|
| About 14 km, **one-way**, lined with old plane trees, mottled pale trunks (seen) | Grown planes | Paler, patchy bark tint for this place (`tree()` in `world/dress.ts`) |
| Modern apartment blocks ~5-8 storeys with long balconies, set slightly back | floors 3-5, block 0.85 | floors 5-6 if budget allows (`place.ts`) |
| Iron bollards along the kerb (seen), tall grey lamp poles (seen) | Black lantern posts | `streetLight()` in place of `lamp()` for this place (`world/dress.ts` lamp choice) |
| No footbridge across the shopping stretch (none seen) | White and red footbridge at 0.45 | Replace `F(0.45, ...)` with banners (`world/sets.ts`) |
| Restored white timber mansion with a tall gable (seen) | Not found in the code | Optional single lot, later. Not in the top 20 |

## 6. Yıldırım (Bursa)

`hills.ts` places it at the foot of Uludağ. https://en.wikipedia.org/wiki/Y%C4%B1ld%C4%B1r%C4%B1m (almost empty). Commons had no usable street photos, so the street fabric is NV. Green Tomb: https://en.wikipedia.org/wiki/Green_Tomb

| Real | Game now | Change |
|---|---|---|
| Uludağ rises directly behind the district (NV from photos; known geography) | Climbing road (`hills.ts`); no mountain silhouette found in `sky.ts` or seen in the shot | One large painted ridge, dark blue-green by day (~#3a5266), snow cap, for this place only (`world/sky.ts`). Very few triangles |
| Green Tomb: eight-sided, blue to turquoise tiles (~#1f8a96), lead dome, on a hill in the district | Generic mosque lot | Optional: turquoise eight-sided tomb beside `mosque()` for yildirim (`world/landmarks.ts`) |
| 4-6 storey plastered concrete blocks with shops below (NV) | floors 3-6, `plain`, BAKKAL/MANAV boards | None |

## 7. Balat

S: `Balat Istanbul street houses`. https://en.wikipedia.org/wiki/Balat,_Fatih

| Real | Game now | Change |
|---|---|---|
| Narrow 2-4 storey houses with projecting bays (cumba), strong teal, mustard, brick red, pink and pale green | `cumba()`, STRONG palette, floors 2-4 | Already good |
| **Doors painted in strong colours**, red, yellow, teal (seen) | Door colour exists; how strong it reads is NV | Take door colour from the strong palette, not wood brown (`cumba()` in `world/houses.ts`) |
| Stone lanes | `setts [585,1975]` | Good |
| Red brick Greek school with a tower, high on the hill | `school()` | Good |
| Satellite dishes, laundry across the lane | Both present | None |
| No monumental arch (none seen) | Brick gate at 0.62 | Remove (`world/sets.ts` balat) |

## 8. Tokyo: a Shinjuku or Shibuya street

S: `Shinjuku Yasukuni-dori night street`, `Shibuya crossing night`

| Real | Game now | Change |
|---|---|---|
| Narrow buildings ~6-10 storeys with a stack of vertical lit signs; large screens at the crossing; white and green boards dominant | `tenants()`, floors 4-9, TALL and WIDE signs, `screens()` | Good |
| **Scramble crossing**: wide white zebra bands including diagonals | Screens lot; diagonal crossing not found in `road.ts` | One diagonal zebra decal beside s=330 (`decal()` in `world/road.ts`, `decalMap` in `atlas.ts`). Two quads |
| White pipe guard rail, yellow tactile strip | Both present | None |
| Dark green and yellow or black taxis (seen) | Dark green taxi | Good |
| Traffic keeps left | Race lanes on the right | Gameplay decision, not proposed |

## 9. Napoli: the lungomare with Castel dell'Ovo, and Via Toledo

S: `Lungomare Napoli Vesuvio Castel dell'Ovo`, `Via Toledo Napoli`

| Real | Game now | Change |
|---|---|---|
| Vesuvius double summit across the bay, yellow tufa castle on its islet | `italianShore()` | Good |
| Via Toledo: a narrow canyon of 5-6 storey palazzi, an iron balcony at nearly every window, awnings over shops, dark basalt block paving, no kerb-side trees | floors 3-5, balconies, laundry, asphalt | Dark basalt `setts` (~#3c3d42) on the inland part (`place.ts`, `world/road.ts`). Laundry reads `place.setts` for its range (`dress.ts` line 144), so check it |
| Ground floors in dark grey stone (piperno, NV) | Rusticated stone ground floor | Darker grey stone for napoli only (`palazzo()` in `world/italy.ts`) |
| Palms and pines on the waterfront (NV) | Plane trees | `palm()` near the water, `pine()` further in (`world/dress.ts`) |
| No arch over the road | Stone gate | Remove (`world/sets.ts` napoli) |

## 10. Como: the lakefront

S: `Como lungolago`

| Real | Game now | Change |
|---|---|---|
| Cathedral with a tall **green copper dome** rising above the roofs, seen from the lake | `duomo()` at s=1180, green dome | Good. Check it reads from the start straight (NV) |
| Steep dark wooded mountains close round the lake; white lake boats; swans | Ridges, boats | Good |
| ~4-5 storey grey and ochre lakefront buildings with regular windows | floors 2-4 | 3-5 on the lakefront part if budget allows |
| Round-crowned clipped trees along the water | Plane trees | Smaller round crown near the rail (`tree()` variant) |
| No arch over the road | Gate | Remove (`world/sets.ts` como) |

## 11. Roma: Via dei Fori Imperiali and old-centre lanes

S: `Via dei Fori Imperiali night Colosseum street`. https://en.wikipedia.org/wiki/Via_dei_Fori_Imperiali , https://en.wikipedia.org/wiki/Pinus_pinea , https://en.wikipedia.org/wiki/Sampietrini

| Real | Game now | Change |
|---|---|---|
| Road lined with **stone pines**, typically 12-20 m, broad flat crowns over 8 m across | `pine()` only on lots and skyline; plane trees on the pavement | Use `pine()` as the Roma street tree (`world/roma.ts` export, `world/dress.ts`) |
| Sampietrini: small dark stone blocks (colour ~#34333a by eye, NV) | Asphalt | Dark `setts` for the whole lap or the old-centre part (`place.ts`, `world/road.ts`) |
| Colosseum floodlit warm amber in its arches, closing the view | `arena()` beside s=300 | Good |
| Cast-iron posts with white globe clusters by the Fori (seen) | Crook post lanterns | Fine for lanes. Optional |
| No arch across the street | Two gates | Remove (`world/sets.ts` roma). The real arch of Constantine stands by the Colosseum, not as a street sign (NV) |

## 12. Osaka: Dōtonbori

S: `Dotonbori night canal`. https://en.wikipedia.org/wiki/D%C5%8Dtonbori

| Real | Game now | Change |
|---|---|---|
| Canal with boardwalks, a solid wall of very large lit billboards to the water, giant 3D shop figures, arched bridges | `shore()`, billboard wall, giants, two red bridges, yellow boats | Good, the most recognisable Japanese place |
| Billboards are taller than wide and nearly touch each other (seen) | Separate boards with gaps | Tighten the gaps and vary heights (`world/osaka.ts` `shore()`), same quad count |
| Strings of white and red lanterns along the boardwalk (NV) | Lanterns in places | Optional |
| Tsūtenkaku-style tower (another district) | `lot()` tower | Good |

## 13. Kyoto: Ninenzaka, Sannenzaka, Gion

S: `Sannenzaka Kyoto`. https://en.wikipedia.org/wiki/Ninenzaka , https://en.wikipedia.org/wiki/Gion , https://www.kanpai-japan.com/kyoto/ninenzaka-sannenzaka (found by search)

| Real | Game now | Change |
|---|---|---|
| Stone paving, stone steps; Ninenzaka is about 150 m | `setts [420,1500]`, asphalt elsewhere | `setts` for the whole lap, pale grey (~#8a857c) (`place.ts`) |
| Dark timber machiya, 1-2 storeys, grey tile eaves, noren | `house()` | Very good |
| Wires removed on Hanamikoji and on these slopes | No wires | Good |
| No torii across a shopping street. Torii belong to shrine approaches | Three wide torii over the road at 0.16 | Remove `M(0.16)` in `world/sets.ts`; the shrine lot at s=1580 already carries the idea |
| Five-storey pagoda above the roofs | `lot()` pagoda | Good |
| Cherry and maple among the roofs (NV) | Plane trees, although `moments.ts` drops cherry petals | Pink and pale crown tint (~#e7b7c4) for this place (`tree()` in `world/dress.ts`) |
| No tactile strip on the old stone lanes (seen) | Yellow strip | See change 6 |

## 14. İzmir: the Kordon, Konak and Kemeraltı

S: `İzmir Kordon Alsancak`. https://en.wikipedia.org/wiki/Kordon,_%C4%B0zmir

| Real | Game now | Change |
|---|---|---|
| About 3.2 km of seaside promenade; white and cream blocks ~7-9 storeys with continuous balconies | `block()`, floors 6-8 | Very good |
| Wide lawns between road and water, date palms, hills across the bay | Grass, `palm()`, Kadifekale hill | Good |
| Stone bollards and a flat paved quay (seen) | Iron rail | Fine |
| Palms also on the city side squares (seen) | Plane trees on pavements | `palm()` as the street tree on the s<850 part (`world/dress.ts`) |
| Clock tower on Konak square | `clockSquare()` | Good |
| No arch across the road | White and blue gate | Remove (`world/sets.ts` izmir) |

## 15. Ankara: Ulus and Atatürk Bulvarı

S: `Ulus Ankara Atatürk Bulvarı street`

| Real | Game now | Change |
|---|---|---|
| Wide boulevard and square; slab office blocks ~10-12 storeys with a tight window grid; lower 1920s-30s stone buildings, pink and cream; a pink-brick rounded building | `office()` 5-8 storeys, ashlar, round corner | One tall grid-window slab as a far silhouette by the start (`skyline()` in `world/ankara.ts`). A few quads |
| Tall mast lamp with a cluster of globes at the square (seen) | Black lantern posts | One multi-globe mast at the square; `streetLight()` along the road |
| Equestrian monument at Ulus square (seen) | Sun-disc deer monument | Keep the game's. Do not depict a real person |
| Citadel on its hill, observation tower on the skyline | `citadel()`, `skyline()` | Good |
| No footbridge at Ulus (none seen) | Grey and red footbridge | Replace with banners (`world/sets.ts` ankara) |

## Top 20: recognition per triangle

Size: small = a few lines in one file; medium = new variant or two files or more.

| # | Change | File, function | Size | Place | Triangles |
|---|---|---|---|---|---|
| 1 | Granite block paving, no lane paint | `place.ts` beyoglu `setts`; `world/road.ts` `setts()` colour | small | İstiklal | none added |
| 2 | Remove the generic stone gates | `world/sets.ts` PIECES | small | İstiklal, Galata, Balat, Roma, Napoli, Como, İzmir | saves |
| 3 | Dark sampietrini | `place.ts` roma; `world/road.ts` | small | Roma | none |
| 4 | Remove the torii over the road | `world/sets.ts` kyoto | small | Kyoto | saves |
| 5 | Stone paving for the whole lap, pale grey | `place.ts` kyoto; `world/road.ts` | small | Kyoto | none |
| 6 | Pavement texture per country: no tactile strip in Italy or old Kyoto, local stone tone | `world/atlas.ts` `paveMap()`, `world/road.ts` | medium | Roma, Napoli, Como, Kyoto | none |
| 7 | Stone pines as the street tree | `world/roma.ts` `pine()`, `world/dress.ts` | medium | Roma | measure against `tree()` first |
| 8 | Uludağ ridge with a snow cap | `world/sky.ts` | medium | Yıldırım | tiny |
| 9 | Cherry-blossom crown tint | `world/dress.ts` `tree()` | small | Kyoto | none |
| 10 | Dark basalt paving inland | `place.ts` napoli; `world/road.ts` | small | Napoli | none |
| 11 | Remove footbridges that are not there, hang banners | `world/sets.ts` | small | Bağdat, Ankara | saves |
| 12 | Palms as street trees | `world/izmir.ts` `palm()`, `world/dress.ts` | medium | İzmir, Napoli waterfront | measure first |
| 13 | Scramble crossing decal | `world/road.ts`, `world/atlas.ts` | small | Tokyo | 2-4 |
| 14 | Grey tall street lamps in place of lanterns | `world/dress.ts` lamp choice | small | Bağdat, Ankara, İzmir | likely saves (NV) |
| 15 | Billboard wall with no gaps, mixed heights | `world/osaka.ts` `shore()` | small | Osaka | none |
| 16 | Strongly painted doors | `world/houses.ts` `cumba()` | small | Balat | none |
| 17 | Dark grey stone ground floor | `world/italy.ts` `palazzo()` | small | Napoli | none |
| 18 | One awning colour per building | `world/houses.ts` | small | Nişantaşı | none |
| 19 | Tall grid-window slab on the skyline | `world/ankara.ts` `skyline()` | small | Ankara | under 100 |
| 20 | Turquoise eight-sided tomb by the mosque | `world/landmarks.ts` `mosque()` | medium | Yıldırım | a few hundred |

Notes before doing 1, 3, 5 and 10:

- `setts` also removes the guard rail and the painted decals inside its range (`dress.ts` line 106, `road.ts` line 151).
- It also sets the laundry range (`dress.ts` line 144). This matters for Napoli.
- The shader's stone colour is one brownish value for all places. Each place needs its own.
- Whether the change affects grip or tests is not checked.

## Not verified

- Lamp colour temperatures for all places.
- Any measurement in metres or storeys not taken from a cited page.
- Yıldırım street fabric: Commons had no usable photos.
- Nişantaşı tree species. Teşvikiye itself returned no Commons results.
- Ortaköy shore road houses; Napoli waterfront trees and piperno; Kyoto tree species on the lanes; Osaka boardwalk lanterns.
- Commons was viewed as thumbnails only, not full-size pictures.
- No new game captures were taken. Triangle costs are expectations, not measurements.

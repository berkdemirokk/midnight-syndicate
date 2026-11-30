# Nisantasi: THE PRESTIGE DISTRICT

Centreline: `tracks/nisantasi_centerline.json` (closed, 50 points, 1 241 m, local -2.9 to +5 m, max 2.3 %). Local 0 is about 98.5 m global (network table in the README).

## Evidence
Overpass query 2026-11-30 (bbox 41.0425-41.0585 N, 28.9855-29.0085 E): named highways succeeded after one 429 retry; the building query failed (502); a levels, hotels and mosque query returned only 16 levelled buildings (5-8 storeys dominant, max 13). Widths, storeys and heights are estimates; no DEM sampled. (c) OpenStreetMap contributors, ODbL, reference only. Real hotel names seen in OSM were used only as location hints and are not used in game.

## Street facts (OSM) and proportions (estimates)
- Tesvikiye Caddesi: secondary, 2 lanes, one-way, asphalt, about 436 m; Tesvikiye Mosque on the east kerb about 90-100 m along. Abdi Ipekci Caddesi: tertiary, one-way, mostly `paving_stones`, about 560 m, parallel and about 150 m west. Valikonagi Caddesi: secondary 1-3 lanes, climbs from Halaskargazi north-east, about 540 m. Rumeli Caddesi: secondary, 2 lanes. Halaskargazi: primary, 2-3 lanes. Mim Kemal Oke Caddesi: 1 lane, sett. Bronz and Atiye Sokagi: cobbled, 5-6 m.
- Real sections: Abdi Ipekci carriageway 10-12 m (building to building 18-22 m); Tesvikiye about 10 m (about 20 m); Valikonagi 12-14 m (22-24 m); Mim Kemal Oke 6-7 m; Bronz and Atiye 4-5 m. Game drivable width 8-9 m, 6 m on Bronz. Narrow by American standards: keep pavements 2.5-3.5 m and 5-7 storey walls (19-26 m).

## Character and architecture
Early-20th-century fabric (about 1900-1935): neo-classical and Art Nouveau apartments, First National Architecture stone fronts, Art Deco 1930s corner blocks. Ground floor 4.5-5 m shop level, upper floors 3.2 m, mezzanine. Rusticated stone plinth, cream, ochre, grey-pink stucco and cut stone, tall French windows with wrought-iron balconies (1-2 per facade, not every floor), cornice and dentil bands, mansard or copper attic, rare cumba-derived bays, chamfered corners. Every block differs in width (7-24 m), roofline, balcony rhythm and colour.
Street level: 3.5-4.5 m shop windows in dark stone or bronze frames with brass lettering, awnings in muted green, navy, oxblood, granite slab pavements with tactile strip and 15 cm kerb, plane and linden in tree pits, cast-iron lamps at 2700 K, parked cars one side only. Signature: wet asphalt (existing `wet_asphalt` shader) reflecting window light. Light: pale warm stone by day, amber sunset, warm window glow at night, no coloured neon, no glass towers, no English-only signs.
Landmark: Tesvikiye Mosque as one respectful hero asset (single LOD set), no gameplay on its forecourt.

## Track: Prestige Loop (closed, counter-clockwise, about 1.24 km)
Start on Tesvikiye at the square, north-west past the mosque (easy left, 20-25 degrees), double-left hairpin at the top through the Valikonagi / Rumeli junction (two 90-100 degree lefts in about 90 m, 40 m brake zone, the signature corner), Abdi Ipekci down in a long fast left sweeper (stone paving), left 60 degrees into Bronz Sokagi (111 m, cobbles, narrow), left 90 degrees and an invented 140 m link home. Real one-way rules ignored; no oncoming traffic. 3 laps = 3.7 km. Checkpoints (6): start, mosque, hairpin exit, Abdi mid, gallery, Bronz exit.
Valikonagi Sprint (point to point, about 560 m, about +8 m estimate, 3 lanes narrowing to 1, two kinks): drag and supercar launch events; its line is a separate file at layout time.
Height: honestly near flat. Real drama is the link to Taksim (Halaskargazi / Cumhuriyet, about 1.8-2 km, descent 10-25 m, low confidence). Halaskargazi plays as the fast straight of the network.
Safe play: kerb bevels, forgiving wall reset, hard collision only on solid walls and bollards, pedestrians animated on pavements only with no collision.
AI hazards: delivery vans at the kerb, valet cars pulling out with indicators, bollards at the Bronz entrance, parked luxury cars as soft chicanes, braking zone at the hairpin, no rubber-banding in event races.

## Premium gallery and events
Hunkar Motor Salonu, a 1930s Art Deco corner showroom at the Abdi Ipekci / Bronz corner (about [-115,131]): 5 m glass front, turntable, valet apron; the grid for elite races forms in front of it. Events: Prestige Time Attack (3 laps), Valikonagi Sprint, Night Concours Hot Lap (wet, supercar class only), Gallery Showcase (cinematic, car unlock, not a race), elite invitation race by reputation, boss. Cars are the game's own original makes (Noctra); no real makes anywhere.

## Kit
5 apartment facade modules (neo-classical, Art Nouveau, 1920s stone, Art Deco corner, narrow infill), 6 balcony types, shop-window module with fake-depth interior card, chamfered corner, arched passage (sehir hani style), granite slab and tactile pavement, sett lane module, plane/linden tree pit, cast-iron lamp, hanging shop lamp, bollard, planter, wrought-iron fence, valet stand, mosque hero model, boutique hotel with canopy, gallery showroom 12 x 14 m, 10 generic parked luxury cars, delivery van.
Brands: all invented, listed with checks in `BRANDS.md` (couture, leather, tailoring, jewellery, watches, patisserie, chocolate, perfume, art, boutique hotel, gallery). Signs in Turkish (Kuyumcu, Saatci, Terzi, Eczane, Acik/Kapali), brass lettering, blade signs lettered on both faces.

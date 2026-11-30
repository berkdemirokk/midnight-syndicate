# Taksim (ridge-top hub)

Centreline: `tracks/taksim_centerline.json` (closed, 82 points, 2 003 m, 88 to 103.5 m, max 2.1 % in 40 m).

## Evidence
Overpass failed three times (429/502), so no OSM figures were used. Facts come from Wikipedia (Taksim Square, Gezi Park, Istiklal Avenue, Tarlabasi, Dolapdere). Elevations, widths and lane counts are estimates. Re-run one small query later (bbox 41.0335,28.9800,41.0435,28.9915) and sample a DEM. Credit line for later OSM use: (c) OpenStreetMap contributors (ODbL, reference only).

## Fix made to the source line
The research return carriageway overlapped the outbound one (same road twice). It is rebuilt as a 14 m offset with a Harbiye sweeper; the loop is schematic and needs hand tuning in the layout pass.

## Character
- Taksim Square (41.0369 N, 28.9858 E) on the Beyoglu ridge, about 85-95 m. Ground falls west to Tarlabasi, Dolapdere and Kasimpasa, south-east to Gumussuyu and Kabatas, rises gently north-east to Harbiye and Nisantasi (about 100-105 m). So: downhill to Dolapdere, mild climb to Nisantasi.
- Layout: hotel to the south, cultural centre (AKM) east, Gezi Park north, mosque west, monument in the middle. Roads: Gumussuyu, Cumhuriyet, Tarlabasi Bulvari, Istiklal (pedestrian), Siraselviler.
- Cumhuriyet Caddesi: real section about 3 lanes each way plus median (est. 28-32 m); game 2+2 lanes of 9-10 m per direction. Stone-clad 6-9 storey blocks, hotel towers (invented names), plane and linden trees. Tarlabasi Bulvari: four lanes, 19th-century row houses behind, 1980s slab flanks, open setbacks.
- Architecture rule: pre-1950 tall narrow plots (6-9 m, 5-7 storeys, rusticated ground floor, cast-iron balconies, cornices, shutters, awnings); post-1950 modernist 8-10 storeys, ribbon windows, travertine. 6-8 facade families per block, heights vary 1-3 storeys.
- Light: ridge sky, long cross-street shadows, warm limestone; sunset low along the Cumhuriyet axis; night warm sodium-white, lit hotel windows, tram headlamp, restrained shop glow, wet asphalt after rain.
- Avoid: real brand signs; copying public-building facade textures from photos (model from own measurements); political or crowd context (sensitive civic site); flat six-lane boulevards.

## Track: Taksim Ridge Loop (closed, about 2.0 km, schematic)
Square south apron, half-lap round the monument island (12 m wide road), past the cultural-centre frontage, north-east on Cumhuriyet (about +15 m, 2 % average, 3.5 % steepest), adapted 180-degree Harbiye sweeper (virtual, about 16 m, slightly banked), return on the opposite carriageway behind a 2 m median, past the mosque to the finish. Width 9-11 m, 2 lanes, 3 m kerb band as hard boundary. Checkpoints: start, AKM, Cumhuriyet 0.6 km, Harbiye turn, return midpoint.

Spine links (separate lines, to author): Tarlabasi down-link to Dolapdere (about 1.0 km, 5-6 % average, steepest about 8 %, 2+2 lanes), Cumhuriyet up-link to Nisantasi (hand-off at Harbiye, [465,-750,103.5]). Reversible, so both climbing and descending events exist.

Safe play: pedestrians are non-collidable silhouettes on pavements only, no crowds on the square; the Istiklal mouth is closed by bollards and a slow red tram prop on its own 3 m track, never on the racing line; low-friction guard rails at drops.
AI hazards: tram crossing the apron with a bell, parked dolmus and taxis on laybys, vans backing out of hotel forecourts, a contraflow bus lane, wet patches, brief cones.
Events: Cumhuriyet sprint, 3-lap circuit, time attack, downhill run (Tarlabasi), drift zone (apron), duel at the Harbiye sweeper.

## Kit
Square apron tiles (granite bands, bollard ring, ramps), original monument sculpture (about 12 m, own design), cultural-hall facade (120 m wide, 6 m bays, original), mosque set (22 m dome, two 55 m minarets, original), 3 hotel tower families (18-24 storeys) with podium and lobby canopy, Cumhuriyet apartman family (9 m module, 4 railings, 3 cornices, awnings), Tarlabasi row-house family (6-7 m, Art Nouveau balconies, shuttered, boarded variants) and slab flanks, Istiklal mouth (bollards, inset rails, wire span, original 12 m red and cream tram), 3 lamp heads, tree pits, bus shelter, kiosk, original dolmus minibus, taxi bar prop, barrier rails, park terrace with 20 tree variants.
Invented signs: Akasya Eczanesi, Sedef Kirtasiye, Kuzey Yildizi Oteli, Basaran Optik, Lale Pastanesi, Kalender Doner Evi, Ceylan Saat Tamir, Gunes Gazete Bayii, Ada Sigorta Acentesi, Tepe Palas Otel, Yildiz Simitcisi, Karanfil Cicekcilik, Deniz Kuruyemis, Bora Ayakkabi Tamiri, Pinar Kuafor (see `BRANDS.md`).

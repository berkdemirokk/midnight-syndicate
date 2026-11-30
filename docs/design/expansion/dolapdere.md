# Dolapdere (with the climb to Taksim)

Centreline: `tracks/dolapdere_centerline.json` (60 points, 1 364 m, 28 to 74.9 m adapted; real-estimate profile kept in the file, 28 to 95 m, steepest 11.9 %).

## Evidence
One Overpass query (bbox 41.0395-41.0510 N, 28.9715-28.9850 E, 326 named ways) gave street names, classes, lanes, surfaces. Two geometry queries failed (HTTP 502), so the line is hand-simplified. Elevations are estimates (Taksim about 90-100 m, Golden Horn 0 m, Kurtulus stream floor about 25-35 m); verify with a DEM before building. (c) OpenStreetMap contributors, ODbL, reference only. Context: Wikipedia and Wikimedia Commons pages for Dolapdere.

## Character
- Sits in the Kurtulus stream valley, falling south-west to Kasimpasa. Irmak Caddesi follows the valley floor (OSM primary, one-way, 3 lanes, about 11-12 m real). Dolapdere-Taksim Caddesi (tertiary) climbs the flank; Feridiye (sett surface) and Abdulhak Hamit Caddesi top out near Taksim.
- Side streets are mostly 4-6 m, one-way, steps and dead ends, many in setts or paving stones. Street names show the trades (Dericiler, Hortumcu, Keresteci, Kaytanci): used as theme hints for signs, not as shop names.
- Architecture: late-Ottoman stone and brick blocks 4-6 storeys, 1950s-70s concrete apartman 5-7 storeys, 1-3 storey sanayi sheds on the valley floor. Faded plaster in ochre, grey, cream, rust, washed green. Plot frontage 5-9 m, storey 2.8-3.2 m, ground floor 3.5-4 m, zero setbacks, neighbours differ by 1-2 storeys. Roll-down shutters, cumba bays on old blocks, balconies on new, water tanks, dishes, AC units, overhead cables.
- Valley floor: auto-parts, tyre, exhaust, panel-beating shops with stock on the pavement. Mixed community; show laundry lines, plastic stools at tea houses, pigeon coops, stray cats, small mosques, bakkal. Dignified, no exaggerated poverty or crime.
- Light: valley floor in shade in the morning, warm bounce from ochre walls, orange sunset down the valley, sodium plus cool-LED mix at night, no neon wash. Wet asphalt reflects lit shopfronts.
- Recognition cues: wide one-way avenue in a narrow valley, workshop frontage, hillside stacking, Taksim skyline at the top, setts near the top.

## Track: Dolapdere Cikisi (virtual, adapted)
- Start Kurtulus Deresi foot (28 m), valley run up Irmak, gentle left at about 0.28 km, R=14 m right hairpin at about 0.52 km (kerbs and wall on the outside), 11.7 % real climb after it (8.3 % adapted), sweeping left-right at about 0.85 km, fast right near the top, finish at Feridiye / Abdulhak Hamit.
- Width: real Irmak 11 m, game 8 m road plus 2 m pavements; climb 6.5-7 m; never over 9 m.
- Role in the hill loop: top end hands off to the Taksim apron (88 m global) and the loop returns by the Tarlabasi down-link.
- Checkpoints (6): Irmak foot, workshop block 280 m, junction 520 m, hairpin exit 600 m, mid climb 900 m, top.
- Safe play: solid kerbs and walls, no stairs on the line, parked cars only on the outer 2 m strip, side streets closed by shutters, crates and tarpaulin.
- AI hazards: slow delivery vans on Irmak, tyre-stack chicanes, a hand cart at the hairpin exit, taxis pulling out at the Taksim end. Uphill AI top speed reduced, downhill raised (needs the slope term, `ENGINE_ELEVATION.md`).
- Events: street sprint, hairpin drift, hill-climb time trial, valley pursuit, tuner meet at the workshop strip.

## Kit (beyond the shared kit)
Workshop strip sheds (4 variants: tyre, exhaust, panel-beating, parts) with open bays, tyre stack, oil drums, parts shelf, hand cart; apartman 5-7 storey in 3 colourways with balcony sets; older stone block with cumba and cornice; chamfered corner for the hairpin; 3-5 m stone retaining wall and stepped lane (1.2 m, 17 cm risers); sett strip; broken kerbs; hillside stacked houses; small single-minaret mosque; Taksim-end transition with 6-8 storey stone facades.
Invented signs: Yesilvadi Oto Yedek, Arslantas Egzoz, Bereket Lastik, Kirmizi Cekic Kaporta, Dereboyu Bakkal, Ustalar Cay Ocagi, Gunes Rot Balans, Karakus Yedek Parca, Tepebasi Ekmek Firini, Cinaralti Kirtasiye, Nalbant Kaynak Atolyesi, Sazlidere Oto Elektrik (see `BRANDS.md`).

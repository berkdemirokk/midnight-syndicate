# Lane cars2: traffic faces and car tails (14 Dec 2026)

What a player sees
- Traffic and parked sedans have a face: head lamps, grille, plate. At night oncoming lamps are lit, near and far.
- Vantaro: the second maker's emblem is gone, the plate is 4:1 and readable, the tail lamps are lit.
- Aurelion: no badge smear and no slivers above the wing; the tail panel is dark grey, not a black hole.
- Vantaro, Aurelion and Lumessa keep a readable plate on LOD1 (the rival distance).
- Garage: the Aurelion's head lamps are lit like every other car's (separate commit, game/ui/showroom/car_roof.gd).

Why it was broken
- The sedan's lamps were built on the full shell; decimation then moved the paint up to 80 mm in front of them.
  build_traffic.py now places lamps, grille and plates on the decimated shell of each LOD.

Cost
- Sedan 7000 / 2500 / 800 triangles, same budgets. No new light. Lit lens and halo are one additive mesh, one shared
  material; switching lamps changes visibility, not a material.
- Two new plate pictures (LOD1 of Aurelion and Lumessa), compressed in video memory.

Sources: assets_src/vehicles/arden_civic/build_traffic.py and assets_src/vehicles/hero_reshape/hero_defects.py.

Still weak
- Traffic is still one plain sedan shape, with small dark nicks at the nose; its wheels and glass are simple.
- The Aurelion's rear badge is small and sits low under the exhaust tips.
- With nitro on, the flame light washes out the Vantaro's badge and plate.
- The LOD1 plate of the Kagero is untouched (other lanes rebuild that car).
- Not measured on an iPhone; all frames are from a desktop PC. Before and after frames are not at the same spot.

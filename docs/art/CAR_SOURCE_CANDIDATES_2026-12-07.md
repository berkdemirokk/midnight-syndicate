# Car source candidates, 2026-12-07

Free 3D cars that could replace the weakest car bodies. Requirements: CC0 or CC BY 4.0 only, original design (no real make, model, badge or "inspired by X" lookalike), free download, clean body surface.

How this was checked: Sketchfab public API metadata (licence label, face count, downloadable flag, description, tags) and model pages. **Nobody has looked at wireframes or renders yet.** The "surface" column is inferred from face count, tags and author description, so every candidate needs a viewer check (wireframe + matcap) before download. Sketchfab labels "CC Attribution" without a version number on the page; Sketchfab's CC BY is 4.0, but confirm the version on the download dialog. Face count is Sketchfab "faceCount" (triangles as shown on the page).

No Sketchfab model in the cars category carried a CC0 label (API search returned none), so CC BY is the realistic pool. Credit lines must go into `game/ui/credits_third_party.txt` and `THIRD_PARTY_LICENSES.md` for all of them.

## Candidates

| # | Name | URL | Author | Licence (as stated) | Format | Tris | Body type | Surface quality note | Risk |
|---|---|---|---|---|---|---|---|---|---|
| 1 | Fictional supercar - V12 Goblin | https://sketchfab.com/3d-models/0a20e49ad5774d778567cb5c3f345786 | ollitei | CC Attribution | Sketchfab download (glTF/GLB, source) | 86,623 | Supercar, exterior only | Designed in 3ds Max ~2012 as a car-design project; "unique exterior". Face count suits smooth paint panels. Not viewed. | No interior (fine for game). Check the design does not echo a real supercar. Tags say "free". |
| 2 | Tear Design 9 (Custom Car Design) | https://sketchfab.com/3d-models/9b8e57b7549f45d9b382a53c7c4cf92a | Ricy (ngon_3d) | CC Attribution; "any purpose if credited" | Sketchfab download | 65,864 | Low, sleek custom coupe | Author says original design built in 3ds Max, calls it "low poly" yet 66k faces, so likely smooth. Not viewed. | Author "low poly" remark: check for faceting. Ko-fi link in description only. |
| 3 | Tear 2021 (Custom Car Design) | https://sketchfab.com/3d-models/15c64408bdbf460d8ebab9f5a7d95919 | Ricy (ngon_3d) | CC Attribution | Sketchfab download | 35,237 | Sleek custom coupe | Drawn 2017, modelled 2021 for a Unity car configurator, so built to be shown close up. Lighter than Tear 9. Not viewed. | Same author as #2, consistent pair. Author's other uploads are real-brand cars: do not use those. |
| 4 | Future Car | https://sketchfab.com/3d-models/hliAt7xc6YU2XjXh5G4lzmQwFmR | 3DHaupt (dennish2010) | Creative Commons Attribution (CC BY 4.0 per page) | Sketchfab download | 130,636 | Futuristic coupe, rigged | Modelled, textured, rigged in Blender; used in a racing-game test and short film. Not viewed. | Concept is by Piotr Kupsc (credit him too if possible). Page carries a NoAI notice: fine for a game, do not feed to generative AI. Heavy for mobile, needs decimation. |
| 5 | Supercar | https://sketchfab.com/3d-models/d25caa005af84c6d963506c0ccaac124 | sid1304 | Creative Commons Attribution (CC BY 4.0 per page) | Sketchfab download (66 downloads) | 218,274 | Supercar / hypercar | "Made in Fusion 360 and blender": CAD-style surfacing, likely clean panels. Tags: supercars, hypercars. Not viewed. | No description of originality; check silhouette against real hypercars. Very heavy, needs decimation and likely retopo for mobile. |
| 6 | Orion Skylark GT | https://sketchfab.com/3d-models/b1cc3110ed6e41248b0ccadb28e41e54 | dark_igorek | CC Attribution | Sketchfab download | 492,744 | Retro GT coupe (jet-inspired concept) | Tags "originaldesign", "highpoly", "conceptcar". Same author makes several concept cars, consistent style. Not viewed. | Built from a sketch by Fernando Correa: derivative of another artist's concept art, not the modeller's own design. Far too heavy raw. "Skylark" was a Buick name but the design is a concept. |
| 7 | IRON HOWL V8 | https://sketchfab.com/3d-models/47a361137a3749858d21b2ce8bcbe21e | dark_igorek | Creative Commons Attribution | Sketchfab download | 409,113 | Retro-futuristic muscle pickup | Same author and style as #6. Not viewed. | Based on artwork by Andrey Tkachenko (derivative). Pickup, not a car. Heavy. |
| 8 | Vintage Racing Car | https://sketchfab.com/3d-models/0b4cd62e8620486f9b62c32d87d3ed0e | SpatialNeglect (jeandiz) | CC Attribution | Sketchfab download | 85,977 | Vintage open-wheel/racer | Made for a competition in Blender, tags "pbr", "4k", "interior". Not viewed. | Description does not say original; vintage racers resemble real 1930s cars. Page links a paid Fab version: the free Sketchfab file is what is licensed. |
| 9 | Futuristic racing car "Molnia" | https://sketchfab.com/3d-models/738a78a4c9154614b90029bf8bb80d61 | TuppsM | CC Attribution | Sketchfab download | 18,330 | Futuristic racer | Blender + Substance Painter. Light enough for mobile. Not viewed. | Tags "hovercar", "f1": may have no wheels or exposed open-wheel layout. Check before relying on it. |
| 10 | Stylized Off-Road Sports Car: Superfluo | https://sketchfab.com/3d-models/e4689d264e6e48fbb9763411ada9b1d5 | wyattbertz | CC Attribution | Sketchfab download | 168,038 | Off-road roadster / convertible | "Original Superfluo design". Tags roadster, sportscar. Not viewed. | Author marks it work in progress and "stylized"; inspired by custom cars seen in NYC. Convertible, needs checking for a roof. |
| 11 | Asset of low-poly cars (Qualix_studio) | https://sketchfab.com/3d-models/9ecf9b46cd5f4ce483feed56116599f2 | Qualix_studio (steam813) | CC Attribution (also redistributed as CC BY 4.0 on summerengine.com) | Sketchfab download; GLB copies on Summer Engine | 57,582 for 3 cars (~19k each) | Wedge supercar, sports sedan, truck | Cartoon/arcade low poly, 512 px single texture. Wedge supercar and sports sedan fit a street racer. | Stylised toon look probably clashes with realistic target: use only if the fleet needs filler. Only 3 cars. |

Three further entries under review are in the rejected list. Only 11 survive, and #6, #7 and #10 carry real caveats: treat the clean shortlist as #1, #2, #3, #4, #5.

## Best five to inspect first

1. Goblin V12 (#1): fictional supercar, mid-weight, designer-style project.
2. Tear Design 9 (#2) and Tear 2021 (#3): original sleek coupes by one author, ready-made as a pair.
3. Future Car (#4): Blender, proven in a racing-game test, needs decimation.
4. Supercar by sid1304 (#5): CAD-built surfacing, heaviest of the five.

## Rejected but tempting

- Sidra "Sport car 2025" (sketchfab 46.8k / 42.1k tris): licence not stated on the page (sold on Fab), and the tags include "zenvo", a real maker.
- Unity Fan "FREE Concept Car 025" (https://sketchfab.com/3d-models/e3a65443d3e44c33b594cec591c01c05): Sketchfab licence label is "Free Standard"; CC0 appears only in the description, so the licence is unclear; 484k tris; same author as cars already in the fleet.
- mint.gg "Electric Hypercar" and "Gullwing Door Supercar": CC0 but generated by an AI model, which the brief excludes.
- Summer Engine "midnight blue sports car": made with Meshy-6 from a text prompt (AI).
- Rayback Mohawk (Swiss_Fox): fan recreation of a car from Split/Second.
- Yellow Muscle Car (animanyarty): tagged mustang, camaro, chevrolet.
- Warthog (joshuawatt811): Halo vehicle, third-party IP.
- RaceCar RC-09 (dahie): F1 car built on BAR 002 / Ferrari F2000 meshes.
- Ares GT-Concept (reupload, WIP): Ares Design is a real coachbuilder, work in progress.
- Ferrante Design Dose Elytron (bluspycrab): not verified as a fictional car; likely a licensed game vehicle.
- DanielZhabotinsky low-poly series (Fairheaven, Negotiator, Phoenix 455 '71, Bokaroo '67, Lasley '67, Asti Stradale '89, ~18-28k tris, CC BY): one consistent author, but the designs are fictional-brand copies of real cars (Bokaroo '67 is described as inspired by early suburban utility vehicles, Phoenix 455 is a Pontiac name) and are low-poly faceted.
- Jorma Rysky "Low Poly Sports Car": CC BY, 500 tris, pixel-texture style: far too coarse.
- Summer Engine "Rally Cars Pack" (jsa201077 / r34maxpro, 57k tris, CC BY 4.0): rally hatches likely replicate real rally cars, no description to confirm originality.
- Kenney Car Kit / Racing Kit (CC0) and Quaternius cars (CC0): clean licence, but flat-shaded cartoon low poly, not paint-panel quality.
- Lotus 7 (CC0/CC BY conflict), Han66st "Super Car" (Lamborghini Murcielago SV), all real-brand Sketchfab results (Porsche, BMW, McLaren, Corvette etc.): real makes.
- OpenGameArt "Sports Car (lowpoly)", "3D Car Low Poly Free", "car 0": CC0 but low poly; the sports-car page returned HTTP 403 so it was not checked.
- itch.io jaspior "car model" (CC0, car.glb): generic car, not verified as a sports body.

## Not checked

Poly Haven and ambientCG have no cars. BlendSwap pages could not be reached by search. OpenGameArt blocked page fetches (403). Wireframes and renders were not viewed for any model.

## Viewer check, 2026-12-07 (lead, Sketchfab viewer in the app browser, no login, nothing downloaded)

All five pages link CC BY 4.0 (creativecommons.org/licenses/by/4.0/).

| # | Verdict | What the viewer showed |
|---|---|---|
| 1 V12 Goblin | **Take first** | Continuous highlights on bonnet, wings and doors, clean panel breaks, textured wheels and lamps, no badge seen. Original wedge supercar. |
| 5 Supercar (sid1304) | **Take second** | Untextured white body, smooth CAD surfaces, big rear wing. 218k tris: needs decimation/retopo to the 90k hero cap; we paint it ourselves. Check the silhouette again at download size. |
| 2 Tear Design 9 | Maybe | Reflections wobble on bonnet and front wing; small mark on the bonnet nose to check (badge-like). |
| 3 Tear 2021 | Reject | Lumpy, toy-like surfaces, soft shapes. |
| 4 Future Car | Reject for the street fleet | Open-wheel dune buggy, not a street car. |

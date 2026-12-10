# Sketchfab CC BY 4.0 cars - licence evidence

Downloaded 2026-11-29 with the owner's Sketchfab account (GLB, converted format, 1k textures). Each model page showed
"License: CC Attribution" (Creative Commons Attribution 4.0) on that date. The credit lines are in
`game/ui/credits_third_party.txt` (shown in the game) and in THIRD_PARTY_LICENSES.md.

| folder | model | author | page |
|---|---|---|---|
| sedan | Generic Sedan Car | MMC Works (@mmcworks) | https://sketchfab.com/3d-models/generic-sedan-car-58c33766470d46e7b2aed542650494e5 |
| coupe | Generic Sport Coupé Car | MMC Works (@mmcworks) | https://sketchfab.com/3d-models/generic-sport-coupe-car-820a13c4831c41959ce75e6c2014e882 |
| gourami | Gourami - Luxury Saloon | Fishboe (@ministephen) | https://sketchfab.com/3d-models/gourami-luxury-saloon-bf29aca039c447ab913608e3f6818875 |
| goblin | Fictional supercar - V12 Goblin | ollitei | https://sketchfab.com/3d-models/0a20e49ad5774d778567cb5c3f345786 |
| firestorm | Modern Sport Car 3D Concept - Firestorm Inferno | jojoclaim | https://sketchfab.com/3d-models/modern-sport-car-3d-concept-firestorm-inferno-92cf1159a0314ad8880dbc720be6880c |

Removed from the Gourami source at ingest: the showroom set (background, floor), the author's "GOURAMI" logo meshes and
the number plates. Textures are not shipped: the game uses its own car materials.

Goblin: downloaded 2026-12-07 with the owner's approval (GLB, 5,370,864 bytes); the page showed "License: CC Attribution"
on that date. A fictional design (no real make or badge). The atlas texture is not shipped: split_atlas.py samples it
into solid part colours, so the author's plate and badge artwork do not reach the game. Used for Kestrel Revenant.

Firestorm: downloaded 2026-12-07 with the owner's approval through the Sketchfab download button (Blender file ConceptCarRender02.blend, 2,214,964 bytes, kept in firestorm/source/); the page showed "CC Attribution", author jojoclaim, published 2023-10-14, 88,472 faces. Used only as a base mesh: the car was redesigned (assets_src/vehicles/redesign_firestorm/) and ships as Kestrel Strike.

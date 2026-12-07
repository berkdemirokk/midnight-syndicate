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
| tokii | Tokii Abyss GT.7 V12 | Nyx421 (@fiendishfarlander76) | https://sketchfab.com/3d-models/tokii-abyss-gt7-v12-c399568541104e0e903cf138b1e24908 |

Removed from the Gourami source at ingest: the showroom set (background, floor), the author's "GOURAMI" logo meshes and
the number plates. Textures are not shipped: the game uses its own car materials.

Goblin: downloaded 2026-12-07 with the owner's approval (GLB, 5,370,864 bytes); the page showed "License: CC Attribution"
on that date. A fictional design (no real make or badge). The atlas texture is not shipped: split_atlas.py samples it
into solid part colours, so the author's plate and badge artwork do not reach the game. Used for Kestrel Revenant.

Tokii: downloaded 2026-12-07 by the owner (GLB, 10,113,596 bytes); the file's own asset block names the licence
CC-BY-4.0, the author and the page above. A fictional design. Removed at ingest: the maker badge meshes (Object_73,
Object_85), the sticker labels (Object_111, material StickerLabels) and a stray icosphere. Textures are not shipped.
Used for Velmar Fulmen (car id bosfor_yildirim).

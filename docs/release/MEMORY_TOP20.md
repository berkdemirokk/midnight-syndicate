# Largest shipped textures and meshes (2026-12-08, lane F)

Measured on the Windows desktop from the import cache of branch `claude/lane-f-release-44b6dc` (base 98644356), after
a clean `godot --headless --path game --import`. These are file sizes on disk and VRAM estimates, not iPhone numbers.
The iPhone figures come from the perf card (docs/release/IPHONE_TEST_SHEET.md).

## Memory diet state

- `py -3.10 tools/texture_diet.py`: **0 textures left to change**. Every 3D texture outside the owner's kept set is
  VRAM compressed (ETC2/ASTC on iOS).
- `test_memory_diet`: **6 tests, 0 failed** (`--only=test_memory_diet`, Godot 4.7.2 headless).

## What ships

The iOS preset exports `all_resources`, minus `tests/*`, `devtools/*` and `garage_room.glb`. Godot ships the
imported resource (`.ctex`, `.scn`), not the source `.glb` or `.jpg`.

| Class | Files | Imported size on disk |
|---|---|---|
| Textures under `game/assets` (iOS `etc2.astc` variant where one exists) | 954 | 632.2 MB |
| Meshes and scenes from `.glb` (imported `.scn`) | 907 | 198.9 MB |

Not counted: textures embedded in `.glb` files (extracted by the importer, not listed under `game/assets`), audio and fonts.
Everything ships, but only one track's set is loaded at a time.

## Top 20 textures (imported `.ctex`, iOS variant)

A 2048x2048 ASTC/ETC2 texture with mipmaps is 5.33 MB on disk and about the same in VRAM.

| Texture | ctex MB | Compression | source MB |
|---|---|---|---|
| assets/world/kits/event_photo/crowd_cards_atlas.png | 5.33 | VRAM | 2.43 |
| assets/world/istanbul_taksim/crowd/taksim_crowd_atlas.png | 5.33 | VRAM | 3.46 |
| assets/textures/cc0/white_plaster_02/normal.jpg | 5.33 | VRAM | 3.22 |
| assets/textures/cc0/seaworn_sandstone_brick/normal.jpg | 5.33 | VRAM | 3.71 |
| assets/textures/cc0/sandstone_blocks_05/normal.jpg | 5.33 | VRAM | 3.99 |
| assets/textures/cc0/red_brick_plaster_patch_02/normal.jpg | 5.33 | VRAM | 1.85 |
| assets/textures/cc0/asphalt_07/normal.jpg | 5.33 | VRAM | 4.64 |
| assets/textures/cc0/asphalt_04/normal.jpg | 5.33 | VRAM | 4.37 |
| assets/textures/cc0/asphalt_02/normal.jpg | 5.33 | VRAM | 4.94 |
| assets/world/yildirim/trim/yd_trim_normal.png | 4.00 | VRAM | 0.11 |
| assets/vehicles/shared/street_pano_day.jpg | 3.56 | lossless | 0.73 |
| assets/vehicles/shared/street_pano_city_01_night.jpg | 3.44 | lossless | 0.64 |
| assets/vehicles/shared/street_pano_night.jpg | 2.96 | lossless | 0.55 |
| assets/vehicles/shared/street_pano_istanbul_maslak_night.jpg | 2.67 | lossless | 0.54 |
| assets/world/kits/photo_fronts/tower_row_01_night.jpg | 2.67 | VRAM | 0.53 |
| assets/world/kits/photo_fronts/tower_row_01.jpg | 2.67 | VRAM | 0.70 |
| assets/world/kits/photo_fronts/neon_row_01_night.jpg | 2.67 | VRAM | 0.65 |
| assets/world/kits/photo_fronts/neon_row_01.jpg | 2.67 | VRAM | 0.79 |
| assets/world/kits/photo_fronts/mosque_wall_01_night.jpg | 2.67 | VRAM | 0.75 |
| assets/world/kits/photo_fronts/mosque_wall_01.jpg | 2.67 | VRAM | 0.74 |

### The kept-lossless set in VRAM (estimate)

Lossless textures are small on disk but upload uncompressed. Estimate: width x height x 4 bytes (RGBA8) x 4/3 for mipmaps.

| Texture | Size | Mipmaps | VRAM MB (est.) |
|---|---|---|---|
| street_pano_day.jpg | 2048x1024 | yes | 10.7 |
| street_pano_night.jpg | 2048x1024 | yes | 10.7 |
| street_pano_city_01_night.jpg | 2048x1024 | yes | 10.7 |
| street_pano_istanbul_maslak_night.jpg | 2048x1024 | yes | 10.7 |
| workshop_pano.jpg | 2048x1024 | yes | 10.7 |
| tail_atlas_day.jpg | 2048x1024 | yes | 10.7 |
| tail_atlas_lit.jpg | 2048x1024 | yes | 10.7 |
| car_tyre_face.jpg | 1024x1024 | yes | 5.3 |
| car_tyre_face_normal.png | 1024x1024 | yes | 5.3 |
| **Total if all are resident** | | | **85.3** |

One race should hold about one street pano, both tail atlases and the tyre pair: about 43 MB. ASTC would cut that to
about 11 MB. The owner kept them lossless on 2026-12-03 (commit 5110e4ec) for the garage look. Reopen that only if the
iPhone card shows memory warnings or a high `vram` reading.

## Top 20 meshes (imported `.scn`)

| Mesh | scn MB | source glb MB |
|---|---|---|
| assets/world/istanbul_taksim/istanbul_taksim_road.glb | 6.36 | 18.40 |
| assets/world/istanbul_dolapdere/istanbul_dolapdere_road.glb | 5.86 | 18.72 |
| assets/world/istanbul_nisantasi/istanbul_nisantasi_road.glb | 5.06 | 12.72 |
| assets/world/istanbul_bogaz/istanbul_bogaz_road.glb | 3.71 | 14.40 |
| assets/world/city_01/city_01_road.glb | 3.66 | 13.48 |
| assets/world/istanbul_maslak/istanbul_maslak_road.glb | 3.62 | 14.06 |
| assets/world/istanbul_yildirim/istanbul_yildirim_road.glb | 3.12 | 10.42 |
| assets/world/barcelona_garraf/barcelona_garraf_road.glb | 3.11 | 10.89 |
| assets/world/barcelona_montjuic/barcelona_montjuic_road.glb | 2.75 | 8.78 |
| assets/world/barcelona_sitges/barcelona_sitges_road.glb | 2.74 | 9.80 |
| assets/vehicles/kestrel_apex/kestrel_apex_lod0.glb | 2.57 | 3.00 |
| assets/vehicles/bosfor_yildirim/bosfor_yildirim_lod0.glb | 2.52 | 2.94 |
| assets/world/barcelona_eixample/barcelona_eixample_road.glb | 2.48 | 9.03 |
| assets/vehicles/arden_bruiser/arden_bruiser_lod0.glb | 2.46 | 2.78 |
| assets/vehicles/noctra_meridian/noctra_meridian_lod0.glb | 2.46 | 2.89 |
| assets/vehicles/noctra_azure/noctra_azure_lod0.glb | 2.45 | 2.56 |
| assets/vehicles/kestrel_revenant/kestrel_revenant_lod0.glb | 2.40 | 2.47 |
| assets/vehicles/police_suv/police_suv_lod0.glb | 2.40 | 3.44 |
| assets/vehicles/noctra_sable/noctra_sable_lod0.glb | 2.40 | 2.78 |
| assets/vehicles/noctra_volta/noctra_volta_lod0.glb | 2.35 | 3.30 |

## Reading

- No single file is large. The weight is in the count: 954 textures and 907 meshes. App size, not runtime memory,
  is the first risk. Check the IPA size in the next `build-ios` log.
- Taksim, Dolapdere and Nisantasi roads are the heaviest meshes. Two of them are in the iPhone test.
- The four Barcelona road meshes (11.1 MB scn) ship with every build. Leave them out of the 1.0 export only if the
  Barcelona pack is not in 1.0 (lead decision).

Method: a Python script over `game/assets/**.import` that reads each import destination under `game/.godot/imported`;
kept-set sizes from PIL. Re-run after the next `--import`.

# Car source batch 2, 2026-12-07

Follow-up to CAR_SOURCE_CANDIDATES_2026-12-07.md (11 candidates, not repeated here except the two picks V12 Goblin and sid1304 Supercar).

## How this was checked, and what it does NOT prove

- Source: Sketchfab public API (search and model endpoints, filters: downloadable, licence CC BY or CC0, cars category, 25k-350k faces) read through the web-fetch tool, 2026-12-07. Fields seen: name, author, licence label and licence URL, faceCount, likes, tags, description, publish date.
- The API labels "CC Attribution". The model endpoint returned the licence URL `creativecommons.org/licenses/by/4.0/` for every model marked "4.0 confirmed" below. Others are shown as the search label "CC Attribution" only: confirm the version on the download dialog.
- Nobody has looked at a wireframe, matcap or render of any model in this batch. "Why topology looks clean" is inferred from author text, tags and face count only. Every row is UNVERIFIED for surface quality until the viewer check (wireframe + matcap, same as the first batch).
- Separate body/paint, glass, wheel and light materials: not visible through the API for any row. UNVERIFIED for all, except where the author text says "objects are separated" (Coupeox).
- Sketchfab has no CC0 car model: the CC0 filter returned only unrelated items (museum scans, a catalytic converter). Kenney, Quaternius and OpenGameArt cars are CC0 but flat-shaded low poly (already rejected in batch 1). Poly Haven and ambientCG have no cars (batch 1). The OpenGameArt/itch pages found by search (jaspior car.glb, kag3d old sedan) were not opened.
- **Result: 14 candidates accepted for viewer check, not 24.** The free CC BY pool of original (non-brand, non-AI, non-fan-art) cars is small: most Sketchfab cars carry a real maker name. Reaching 24 would mean accepting brand lookalikes or AI models, which the rules exclude.

## Roster (car ids and classes, from game/vehicles/car_catalog.gd)

| class | ids |
|---|---|
| hyper | bosfor_yildirim, kestrel_revenant |
| super | kestrel_vanta, noctra_titan, kestrel_strike, kestrel_apex |
| gt | kestrel_gtr, noctra_meridian, noctra_volta, noctra_azure |
| sport | kestrel_marten, noctra_sovereign, noctra_regent, kestrel_lynx |
| muscle | arden_bruiser, arden_havoc, arden_shaker |
| street | noctra_sable, arden_ramjet, bosfor_vali |
| hatch | noctra_vela, bosfor_kivilcim, bosfor_serce |
| classic | atmaca_modified, bosfor_kartal, bosfor_lale, bosfor_galata, bosfor_moda, bosfor_pera, bosfor_sahil |

## Candidates

All licences below are what the page/API showed. Likes in brackets are not in the table; tris = Sketchfab faceCount.

| # | candidate | URL | author | licence | tris | class | could replace | why topology might be clean | risk notes |
|---|---|---|---|---|---|---|---|---|---|
| A1 | Fictional supercar - V12 Goblin (batch 1 pick) | https://sketchfab.com/3d-models/0a20e49ad5774d778567cb5c3f345786 | ollitei | CC Attribution (CC BY 4.0 per batch 1 viewer check) | 86,623 | hyper | kestrel_revenant | Batch 1 viewer: continuous highlights, clean panel breaks. Tags: fictional, 3dsmax, design | Batch 1 notes apply. Only one car by this author |
| A2 | Supercar (batch 1 pick) | https://sketchfab.com/3d-models/d25caa005af84c6d963506c0ccaac124 | sid1304 | CC Attribution (CC BY 4.0 per batch 1) | 218,274 | hyper | bosfor_yildirim | "Made in Fusion 360 and blender" per batch 1; viewer: smooth CAD surfaces | Needs decimation to the 90k hero cap |
| B1 | Kralzfiller Vendettacollecto SVT.50R | https://sketchfab.com/3d-models/3bd6f817d9134102bc179d90e430b964 | Dave Love SketchFab (Tyler_Dave) | CC Attribution, 4.0 confirmed | 130,153 | hyper (tags: supercars, hypercars, roadcar) | kestrel_revenant or bosfor_yildirim | Mid face count, a road-car body. Vertex data not seen | Description says "built on a linked base model", credits another designer: the real author and the right to relicense are UNVERIFIED. Does not state a real car as base |
| B2 | Kralzfiller Vendettacollecto SVT.50R Evo | https://sketchfab.com/3d-models/56cca508c5854ddd8fd1d003ab35673e | Dave Love SketchFab | CC Attribution, 4.0 confirmed | 138,136 | hyper | noctra_titan, kestrel_strike | Evolution of B1, same family so one set of materials | Same provenance risk as B1 |
| B3 | Kralzfiller Vendettacollecto SVT.50R Evo II | https://sketchfab.com/3d-models/a816f59a4a88406cb9783a8e12e6f02c | Dave Love SketchFab | CC Attribution, 4.0 confirmed (verified this batch) | 333,379 | super | kestrel_vanta | Same family | Over the 300k guideline; decimation needed |
| B4 | Kralzfiller Oxeontrocollecto XSR Oprettòrium | https://sketchfab.com/3d-models/61502e501b85485dae3fa5a2cbb6aa7b | Dave Love SketchFab | CC Attribution, 4.0 confirmed | 97,860 | super (author: "fictional high-performance racing prototype", V10) | kestrel_strike, kestrel_apex | 55,244 vertices for 97,860 faces, a light model for the shape | Track prototype, may have open wheels or racing aero; not a street body. Wheels may need check |
| B5 | 2026 Kralzfiller Oxeontrocollecto XSR Èspectraul | https://sketchfab.com/3d-models/1044aee9457c4245b95c6f3877c82af1 | Dave Love SketchFab (credits Qwertyazzertyx) | CC Attribution, 4.0 confirmed | 138,058 | super ("fictional high-performance concept car") | kestrel_vanta | 79,924 vertices; sibling of B4 | Tags include f1, f1car: may be open-wheel. Check |
| B6 | Kralzfiller P. Deoversity Rotto d'Ormo World 5RX | https://sketchfab.com/3d-models/68b90d04d0334c5fab95344ee24b53cc | Dave Love SketchFab (fan-made by Qwertyazzertyx) | CC Attribution, 4.0 confirmed | 263,841 | super/hyper (tags hypercar, f1norules) | kestrel_apex | None seen | Tags f1, aero-heavy; "fan-made" with unstated base; heavy. Lowest priority of the Kralzfiller set |
| C1 | Gourami - Luxury Saloon | https://sketchfab.com/3d-models/bf29aca039c447ab913608e3f6818875 | Fishboe (ministephen) | CC Attribution, 4.0 confirmed | 107,768 | gt/street (luxury saloon) | noctra_meridian, noctra_sable, noctra_regent | Author calls it a practice project for 3D car modelling; tags: sedan, chrome, fictional. Same author is known for road-car models (Jaguar, Rover, Triumph: real brands, not used) | Description does not say it is based on a real car, but a British luxury saloon silhouette may echo a real one. Check silhouette. Models from 2020 |
| C2 | Tear Design 9 (batch 1 "Maybe") | https://sketchfab.com/3d-models/9b8e57b7549f45d9b382a53c7c4cf92a | Ricy (ngon_3d) | CC Attribution (batch 1) | 65,864 | gt/sport | noctra_volta | Original coupe design, 3ds Max | Batch 1 viewer: reflections wobble on bonnet and front wing |
| C3 | Coupeox futuristic vehicle | https://sketchfab.com/3d-models/f4eeef5af2804647b933207303461e84 | kolani3d (future3designer) | CC Attribution, 4.0 confirmed | 46,744 | sport (coupe concept) | kestrel_marten, kestrel_lynx | Author: made in Blender from own sketch, "objects are separated", intended for games; tag noai | Built in Blender 2.49b (2018): older modelling habits. Futuristic styling may look off in a street roster |
| C4 | Concept car | https://sketchfab.com/3d-models/a4a27b16a57240fa818da3c6750d9cca | LagzDesign | CC Attribution, 4.0 confirmed | 65,802 | sport/gt (EV concept) | noctra_sovereign, noctra_azure | Author says own design; light, one author | Author calls it "low-poly" and tags low-poly: faceting likely. High risk for this exact problem |
| C5 | My Futuristic Concept Car | https://sketchfab.com/3d-models/2b0c4c23cd6046ac82f04b1b5be28a67 | Ar3Designer | CC Attribution, 4.0 confirmed | 36,266 | sport | kestrel_lynx | Author text: "smooth curves", "clean edges", textured, hardsurface | Basic account, 7 likes, 5-day project. Hypercar-inspired but not named |
| C6 | Futuristic car (subdivision) | https://sketchfab.com/3d-models/4f7df27e42ba48da9c191fc9f5197777 | LubedLegs | CC Attribution, 4.0 confirmed | 42,232 | sport | noctra_sovereign | Tags: subdivision, subd, pbr; subdivision modelling gives smooth panels | Author: "geometry problems were left in", doors underdeveloped, beauty-render only |
| D1 | Retro coupe | https://sketchfab.com/3d-models/b356898aa8e246fd9c59f6b8abd36791 | zhe_kan | CC Attribution, 4.0 confirmed | 157,426 | classic | atmaca_modified, bosfor_kartal | Tag fictional; mid-high face count | Author says it is inspired by MG, Shelby and Ferrari 1950s-60s cars: a lookalike risk. Compare silhouette before use |
| D2 | Vintage racing car 1910 | https://sketchfab.com/3d-models/46c8fe2f4b9445e9a8aa49f0af715b2f | Blendoriano | CC Attribution, 4.0 confirmed | 299,021 | classic (pre-war racer) | bosfor_pera (only if a roadster is acceptable) | "inspired by early 20th century cars", no real car named | Author's first model, "may have technical errors". Open-wheel pre-war look, poor fit for a street roster |
| D3 | Value Beyond Victory (rally car) | https://sketchfab.com/3d-models/d0ce3e99c5d945d79c65da3582f5e04c | FJMachinations | CC Attribution, 4.0 confirmed | 35,787 | hatch/sport (rally car, tags fictional) | noctra_vela | Light; tagged fictional, original story | Abandoned-in-garage story: may be dirty/damaged textures. Asks not to be used for AI training (fine). Author text does not state wheels are separate |

Carried from batch 1 with the batch 1 verdict unchanged: Tear 2021 (reject), Future Car (reject, open-wheel buggy).

## Verification 2026-12-07

Method: the Sketchfab model pages mostly returned no readable text through the web-fetch tool, so the facts below come from the public model API (`api.sketchfab.com/v3/models/<id>`) for 13 rows and from the page for A1. Fields: licence label and URL, isDownloadable, faceCount, vertexCount, description, tags, material count, user. Material names were not returned by the API for any row (counts only). **Topology (wireframe or quad/subdivision inspector) was NOT checked for any row: the viewer is not readable by the fetch tool.** So no row here has a topology verdict; the viewer check is still owed by the owner.

Status rules applied: REJECT if provenance is unclear (credited base model, credited other designer, "inspired by" a real car, AI-made, fan art), if it carries a real brand, or if the licence is not CC0 / CC BY 4.0. VERIFIED-PAGE only means the page facts are clean. It does not claim surface quality.

| candidate | status | licence as shown | tris | provenance notes | URL |
|---|---|---|---|---|---|
| A1 V12 Goblin | VERIFIED-PAGE | "CC Attribution", licence link creativecommons.org/licenses/by/4.0/; download button shown | 86,623 (46.8k verts per page) | Description: "fictional car design project created some time in 2012"; "featured at seriouswheels.com", credit slug names Olli Teittinen (uploader ollitei). No base model, brand, "inspired by" or AI wording. Tags: goblin, supercar, fictional, v12, 3dsmax | https://sketchfab.com/3d-models/0a20e49ad5774d778567cb5c3f345786 |
| A2 Supercar (sid1304) | VERIFIED-PAGE | CC Attribution, 4.0 link; isDownloadable true | 218,274 (112,181 verts); materialCount 21 | Description: "a car that i made in fusion 360 and blender". No credit lines. Tags: supercars, fusion360, hypercars, blender3d. Author sid1304 | https://sketchfab.com/3d-models/d25caa005af84c6d963506c0ccaac124 |
| B1 SVT.50R | REJECT | CC Attribution, 4.0 link | 130,153 (75,681 verts) | Description: "Base model: https://skfb.ly/p9CFQ"; "Special Credit to: @ddiaz-design"; other designer @Tyler_Dave. Built on someone else's base model | https://sketchfab.com/3d-models/3bd6f817d9134102bc179d90e430b964 |
| B2 SVT.50R Evo | REJECT | CC Attribution, 4.0 link | 138,136 (82,096 verts) | Description: "last minute evolution of the last Kralzfiller machine"; no credit line, but it is a derivative of B1 (base model unstated) and the chain of provenance is unclear | https://sketchfab.com/3d-models/56cca508c5854ddd8fd1d003ab35673e |
| B3 SVT.50R Evo II | REJECT | CC Attribution, 4.0 link | 333,379 (188,491 verts) | Description: "All credits to: @Qwertyazzertyx"; base model credit to @Qwertyazzertyx. Built on another designer's car; over 300k | https://sketchfab.com/3d-models/a816f59a4a88406cb9783a8e12e6f02c |
| B4 Oprettòrium | VERIFIED-PAGE | CC Attribution, 4.0 link | 97,860 (55,244 verts) | Description: fictional V10 racing prototype, no credit lines, no base model, no AI wording. Tags: racecar, kralzfillercollection. Open-wheel risk: a racing prototype, not a street body | https://sketchfab.com/3d-models/61502e501b85485dae3fa5a2cbb6aa7b |
| B5 Èspectraul | REJECT | CC Attribution, 4.0 link | 138,058 (79,924 verts) | Only credit line: "All Credits to: @Qwertyazzertyx" (another designer's work, same as B3). Tags f1, f1car: may be open-wheel | https://sketchfab.com/3d-models/1044aee9457c4245b95c6f3877c82af1 |
| C1 Gourami | VERIFIED-PAGE | CC Attribution, 4.0 link | 107,768 (62,348 verts); materialCount 23 | Description: creator designed it "from home", named after a pet fish, a practice project. No base model credit. Mentions a separate Jaguar X300 project (not used). Tags: sedan, luxury, saloon, chrome. Silhouette still to check against real saloons | https://sketchfab.com/3d-models/bf29aca039c447ab913608e3f6818875 |
| C2 Tear Design 9 | VERIFIED-PAGE, flagged LOW POLY | CC Attribution, 4.0 link (ver. "CC BY" per batch 1) | 65,864 (35,343 verts) | Description: "An original design ... created in 3ds max. It's low poly, I know". Credit requested ("do credit me"). No base model, brand or AI wording. Low poly is the author's own word: expect faceting unless the viewer shows smooth shading | https://sketchfab.com/3d-models/9b8e57b7549f45d9b382a53c7c4cf92a |
| C3 Coupeox | VERIFIED-PAGE | CC BY 4.0, "Author must be credited. Commercial use is allowed." | 46,744 (24,909 verts; page file stats say 46,680 faces / 27,287 verts) | Description: own design from own sketch, Blender 2.49b, "objects are separated", for games. No credit lines, no AI wording. Tags include noai. Minor count mismatch between metadata and the page stats line | https://sketchfab.com/3d-models/f4eeef5af2804647b933207303461e84 |
| C5 My Futuristic Concept Car | VERIFIED-PAGE | CC Attribution, 4.0 link | 36,266 (18,129 verts); materialCount 1, textureCount 4 | Description: own design, Blender, 5 days; "inspired by next-gen hypercars" (generic, no real car named). Textures included. No base model or AI wording | https://sketchfab.com/3d-models/2b0c4c23cd6046ac82f04b1b5be28a67 |
| C6 Futuristic car (subdivision) | VERIFIED-PAGE, flagged FLAWED | CC Attribution, 4.0 link | 42,232 (23,318 verts); materialCount 12 | Description: "One of the earliest SubD modelling adventures"; author admits geometry problems left in, doors underdeveloped. No credit lines, no AI wording. Tags: subdivision, subd | https://sketchfab.com/3d-models/4f7df27e42ba48da9c191fc9f5197777 |
| D1 Retro coupe | REJECT | CC Attribution, 4.0 link | 157,426 (86,177 verts) | Description: "Fictional design, inspired by MG, Shelby, Ferrari cars of the 50s and 60s". Names real makes as inspiration | https://sketchfab.com/3d-models/b356898aa8e246fd9c59f6b8abd36791 |
| D3 Value Beyond Victory | REJECT | CC BY 4.0 link | 35,787 (19,154 verts) | Page adds "I do not condone any use of this model to be used for training AI" and "please credit me". CC BY 4.0 does not let the licensor add that restriction, so the licence terms are in conflict. Owner may override after a decision | https://sketchfab.com/3d-models/d0ce3e99c5d945d79c65da3582f5e04c |

Count for the 14: 8 VERIFIED-PAGE (A1, A2, B4, C1, C2, C3, C5, C6), 6 REJECT (B1, B2, B3, B5, D1, D3). B6, C4 and D2 were not in the 14 and were not re-checked.

## Other platforms (Task 2, 2026-12-07)

Searched BlendSwap, OpenGameArt, Poly Pizza, itch.io, Smithsonian 3D and GitHub. Kenney, Quaternius and the Eclair Kenney repack are CC0 but flat-shaded low poly (rejected for style, batch 1). Several Sketchfab/CGTrader/Fab results are paid or non-CC0 and were not pursued.

Status rules are the same as for the batch 2 set. Several pages returned HTTP 403 or empty content; those rows stay NOT VERIFIED and are not in the owner list.

| candidate | status | licence as shown | tris | provenance notes | URL |
|---|---|---|---|---|---|
| N1 Cars - Low Poly Massive Car Pack (RG Poly, itch.io) | CANDIDATE, low-poly flag | CC0 1.0 Universal, no attribution needed | average 1,266 polys (per page) | Author RG Poly. No real brand names on the page. "No generative AI was used". Free version: 26 cars in FBX and glTF (GLB not confirmed). Shading not shown | https://rg-poly.itch.io/cars-low-poly-massive-car-pack |
| N2 Low Poly Car - Randomness A01 Turbo (Kaytomasu, itch.io) | CANDIDATE, low-poly flag, thin | "Use it as you want. (CC0)" | not shown | Author Kaytomasu. GLB listed in the zip (A01Tv1.zip, 138 kB). No AI wording. Very small download; polycount and shading not shown | https://kaytomasu.itch.io/low-poly-car-randomness-a01-turbo |
| N3 Low Poly American Muscle Car (T Allen Studios, OpenGameArt) | NOT VERIFIED (page 403) | CC-BY 4.0 (search snippet only) | 2,020 (snippet) | Fills the muscle gap (no muscle candidate in batch 2). Snippet: UV mapped, PNG textures, FBX files. No GLB listed. Page could not be opened | https://opengameart.org/content/low-poly-american-muscle-car |
| N4 Super Retro Compact Car Pack (Geibu3D, OpenGameArt) | NOT VERIFIED (page 403) | CC-BY 4.0 (search snippet only) | not shown | Stylised low-poly compact car. Not a sports or muscle shape. Page could not be opened | https://opengameart.org/content/super-retro-compact-car-pack |
| N5 Vehicle topology kit CC0 (Sketchfab) | NOT VERIFIED (page empty) | CC0 (search title only) | not shown | Could be a car base mesh kit, unknown. Page text not readable | https://sketchfab.com/3d-models/vehicle-topology-kit-cc0-c13e54a5c560400cb343f2284e9961e4 |
| REJECT: Free Low Poly Porsche 911 (VOXEL DEV, itch.io) | REJECT | CC0 1.0 | not shown | Real brand (Porsche 911) in the title | https://voxel-dev.itch.io/cc0-free-low-poly-sport-car-game-ready-3d-model |
| REJECT: BlendSwap "Sports car made in cycles" (trifold) | REJECT | CC-BY label, no version or licence text shown | not shown | Author shows only a profile link, no display name; no credit text; mid-poly, 0 likes, 69 downloads, 13 years old. Provenance unclear | https://blendswap.com/blend/9959 |
| REJECT: Lotus 7 (Sketchfab, CC0) | REJECT | CC0 (search snippet) | not shown | Real brand | https://sketchfab.com/3d-models/lotus-7-cc0-fb54f03709894f31897b228391449cf5 |
| REJECT: Eclair Car Kit GLB Pack (Kenney repack, CC0) | REJECT (style) | CC0 | not shown | Flat-shaded Kenney low poly, same reason as batch 1 | https://eclair-assets.itch.io/car-kit-glb-pack-50-free-cc0-3d-models |

Not added: Khronos glTF ToyCar (CC0-1.0, a toy car, not a sports car); Quaternius Cars Bundle (CC0, flat low poly); Poly Pizza Ferrari and Mazda pages (real brands; not opened); Smithsonian 3D (no vehicle found in search, only non-car CC0 objects).

New candidates from Task 2: 5 (N1 to N5). New rejects: 4 (Porsche 911, BlendSwap 9959, Lotus 7, Eclair Kenney repack).

## Owner download list (VERIFIED-PAGE only, priority order)

Download from the Sketchfab page: "Download 3D model" then glTF/GLB (original source format if offered). Save the licence screenshot and the author name next to each file. Record each in ASSET_MANIFEST.json and THIRD_PARTY_LICENSES.md, and add the credit line to game/ui/credits_third_party.txt.

Folder pattern: `assets_src/third_party/vehicles/<snake_case_name>/`

| prio | model | folder | note |
|---|---|---|---|
| 1 | A1 V12 Goblin | assets_src/third_party/vehicles/v12_goblin/ | batch 1 pick: heroes. Page facts clean |
| 2 | A2 Supercar (sid1304) | assets_src/third_party/vehicles/sid1304_supercar/ | batch 1 pick: heroes. Decimate to the 90k cap |
| 3 | C1 Gourami Luxury Saloon | assets_src/third_party/vehicles/gourami_luxury_saloon/ | only saloon/GT-shape verified. Silhouette check first |
| 4 | C5 My Futuristic Concept Car | assets_src/third_party/vehicles/ar3designer_concept/ | sport class, author claims clean edges |
| 5 | B4 Oprettòrium | assets_src/third_party/vehicles/kralzfiller_oprettorium/ | racing prototype: check closed wheel arches and open-wheel look |
| 6 | C3 Coupeox | assets_src/third_party/vehicles/kolani_coupeox/ | separate objects per author; Blender 2.49b |
| 7 | C2 Tear Design 9 | assets_src/third_party/vehicles/tear_design_9/ | self-described low poly: viewer must show smooth shading |
| 8 | C6 Futuristic car (LubedLegs) | assets_src/third_party/vehicles/lubedlegs_futuristic_car/ | author admits geometry faults; last |

Removed from the download list after verification (REJECT): B1, B2, B3, B5 (credited base model or other designer), D1 (real-make inspiration), D3 (AI-training restriction conflicts with CC BY 4.0; owner may override).

Not yet on the list (new candidates N1 to N5): candidates only. Verify the viewer and licence first, then add them to this table if they pass.

Do not download first: B6, C4, D2 (not verified in this batch).

Open the viewer first (no login, nothing saved) and look at wireframe and matcap for each. Skip any whose body shows flat facets or dents. Topology has not been checked for any row yet.

## Roster classes left uncovered

- muscle (arden_bruiser, arden_havoc, arden_shaker): no verified candidate. N3 (OpenGameArt muscle car, CC-BY 4.0) is a lead but its page could not be opened.
- hatch (noctra_vela, bosfor_kivilcim, bosfor_serce): only D3, a rally car, and it is now REJECT. No hatch candidate.
- street (arden_ramjet, bosfor_vali, noctra_sable): only C1 as a saloon.
- classic (7 cars): only D1 (now REJECT) and D2 (pre-war racer, not verified). No classic candidate.

## Rejected

| model | reason |
|---|---|
| -X-ScornGames cars (X-Sports-Car-Tw0 https://sketchfab.com/3d-models/e4dc361a2079437bb05b8084de762671, Car-X-xx, Sports-Car-F0uR, Obsidian Premium Sedan, Kitt, Knight Rider) | The Tw0 page tags: createdwithai, sloyd, sloydai. F0uR and others tagged rodin. AI-generated. Kitt / Knight Rider are third-party IP |
| Kralzfiller Authocollecto XSR Finaleé (844k), IC20 Evorevoluzioné (1.13M), Trackday V10 (1.17M), Bicktacollecto TSS (1.29M), Intercollecto Intercorrência GTR (766k), Project Deoversity (606k), Aeromaxx (602k), Leptocollecto DLR LM (396k), Authocollecto LT Hyperspecialeé (984k), Bicktacollecto Trackday Supersport (776k), Trackday Evo (383k) | Above the ~300k triangle guideline, mostly race prototypes. Finaleé page: uploader apologises for re-uploading without permission |
| Swiss_Fox cars (Rayback Mohawk, Italia Velocita, Patriot P10-XR, Ozutsu Daimyo/Ronin, Wulf Revo, Jester Butane) | Tags fanart, motorstorm, split second: fan recreations of game vehicles |
| VAW Kaveria Gran Coupe M-2K | Description: "Inspired by the BMW M8 Gran Coupe". 313,817 tris |
| Speed Racer's Mach 6 | Film property |
| Fishboe Jaguar, Rover, Triumph models | Real makes |
| Dave Love SketchFab real-car reuploads (Ferrari, Lotus, McLaren etc.) | Real makes |
| 3DHaupt Future Car | Open-wheel buggy (batch 1) |
| Futuristic Sci-Fi Car (dylanheyes, 47,488) | Tags: flying, steampunk. Not a street car |
| Retro Car (dylanheyes) | Tag: ford |
| Lightbody Lifted '85, Lasley '67, Milano '95, Asti Stradale '89, Ace '11 (Daniel Zhabotinsky) | Low poly, faceted by design (batch 1 reason) |
| 54 Vehicle Pack, Generic passenger car pack, Free Low Poly Vehicles Pack | Low-poly packs, not paint-quality bodies |
| Cars Big Quality Pack / HiGen3D Cars (WornoxGames) | 2M faces, name suggests AI generation (UNVERIFIED), not checked |
| BlenderMaster1 "Sport car / Sci-fi car Free 3D model" (52-86k) | Not checked beyond tags; 1-4 likes, no description seen. UNVERIFIED, candidates only if everything above fails |
| Sci-Fi Buggy (TiyaMakes), Cyber Vehicle, Futuristic racing "Molnia" (batch 1) | Buggy/open layout or sci-fi vehicles |
| Daewoo Nubira, Hyundai Accent (teenlin3) | Real makes, tag ai_generated / 3dhunyuan |
| Sloyd.ai sedans | AI generated |
| CC0 Sketchfab search | Only non-car results |
| OpenGameArt / itch.io CC0 low poly cars (jaspior, kag3d, PSX cars) | Low poly; pages not opened |
| Batch 2 rejects, 2026-12-07: B1, B2, B3, B5, D1, D3 | See Verification table |
| Porsche 911 (VOXEL DEV, itch.io), Lotus 7 (Sketchfab), BlendSwap 9959 (trifold), Eclair Kenney repack | See Other platforms table |

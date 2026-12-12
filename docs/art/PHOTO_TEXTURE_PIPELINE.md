# Photo-texture pipeline (generated pictures on simple geometry)

Owner decision, night of 2026-11-26: move the look from low-poly stylised to photo-like, at zero cost. What works:
a picture made by ChatGPT image generation (owner's Plus account) is mapped on very simple geometry, and a second
picture of the same thing at night is its glow map. First use: `game/world/street_fronts/photo_fronts.gd`,
`game/world/street_fronts/photo_facade.gdshader`, `game/tests/test_photo_fronts.gd` (commit 077a3db). Read those three
files before writing code and copy their pattern.

## Getting a picture
1. Chrome is reached with the `mcp__claude-in-chrome__*` tools. Open your OWN new tab (`tabs_create_mcp`), go to
   https://chatgpt.com/ and start a NEW chat. Never reuse another session's chat or tab.
2. Type the request, press Return, wait 60 to 120 s (check that no stop button is shown).
3. Save it by running this in the page (the file lands in `C:\Users\berk\Downloads`):
   `const imgs=[...document.querySelectorAll('main img[alt^="Oluşturulan"]')]; const b=await fetch(imgs.at(-1).src).then(r=>r.blob()); const a=document.createElement('a'); a.href=URL.createObjectURL(b); a.download='<name>.png'; document.body.appendChild(a); a.click(); a.remove();`
4. Copy it to `assets_src/ai_generated/chatgpt/<name>.png` (the source is kept). Write the shipped texture as JPG (PNG
   when it needs alpha) with power-of-two sides, for example 2048x1024, under `game/assets/...`.
5. Run `--import` once, set `mipmaps/generate=true` in the new `.import` file, run `--import` again.
6. Night version: in the same chat ask "Edit the image you just made, pixel-aligned, same framing and size; everything
   nearly black, only the lights glow". It is used as the emission map.
If Chrome or ChatGPT cannot be reached after three tries, stop and say so in the report. Never fake a texture.

## Prompt rules for every picture
- Orthographic straight-on view, zero perspective, the subject fills the frame edge to edge, flat even light, no cast
  shadows, photorealistic materials.
- No real brand names, no logos, no real car makes, no recognisable real people, no copyrighted characters.
- No text unless the brief lists the game's own words; then check every word letter by letter.
- Never upload an image to ChatGPT. Never use the owner's concept pictures as textures or backgrounds.

## PBR set and relief of a facade picture (Ortakoy pilot, 2026-12-10)
A flat picture on a box reads as a poster at the chase camera. The Bogaz group (`"pbr": true` in `PhotoFronts.SETS`)
shows the method that fixes it without a new picture and without a new draw call. Every map is optional: a group
without the key, or a picture without the files, keeps the old look.

0. Single elevations (one house a picture, like `assets_src/ai_generated/chatgpt/ortakoy_facades/facade_0N.png`) are
   first packed four to an atlas by `py -3.10 assets_src/ai_generated/chatgpt/build_ortakoy_rows.py`. Per picture the
   script holds the awning rows and the bays and balconies in source UV (`PICS`); it rescales every house so the
   awning lies on the same rows, pastes a shop interior from the older pictures behind the shop glass, derives the
   `_night.jpg` (dark walls, every pane lit) and writes the atlas entries into `facade_relief.json`. A picture can be
   used twice with a repaint rule (hue shift, mirrored). The per-picture layout (`upper`, `awning` rows) of an atlas
   is then named in `LAYOUT` of `build_facade_pbr.py`.
1. `py -3.10 assets_src/ai_generated/chatgpt/build_facade_pbr.py [name ...]` derives four maps from `<name>.jpg` and
   `<name>_night.jpg` (Pillow and numpy only):
   - `<name>_delit.jpg`: base colour with each house's light gradient flattened and soft wall shadows lifted, whites
     rolled off above sRGB 0.72 (white paint clipped in the day frames), and the wall behind every balcony railing
     painted in (the rows above the rail, mirrored: the railing itself is drawn by the shader). Hard cast shadows stay
     (a 2D pass cannot tell them from dark paint).
   - `<name>_nrm.jpg`: normal map at the picture's size: board, shutter and mortar lines, a bevel round the openings.
   - `<name>_pbr.jpg`: R roughness, G window-opening mask (inside an opening 0.55 + 0.45 x the height in it, sill 0,
     head 1), B baked shade under eaves, bays, slabs and window heads. Inside a balcony railing B is the railing's
     cut-out instead: 0 on the picture's own iron scrollwork, 1 where the wall shows (iron is darker than its light
     surroundings over the wall, darker than the local mean over glass).
   - `<name>_lights.jpg`: the night picture with one state per room (off, warm, drawn curtain, cool white, TV, dim).
   The window mask comes from the night picture (lamp-lit panes are bright and orange), so the night picture must
   show every window lit.
2. `game/assets/world/kits/photo_fronts/facade_relief.json` lists, per house of the picture, its bay windows
   (`box` or `cant`), balconies (`balc`) and the awning strip, in picture UV. Measure them once on a grid overlay.
   The script reads it for the baked shade; `Storefront.build_relief()` reads it for the geometry.
3. New `.import` files: copy the `[params]` block of `facade_row_01_pbr.jpg.import` (and `_nrm`, `_delit`) and run
   the import. `_pbr` is data: never give its sampler `source_color`.
4. At run time `photo_facade.gdshader` (uniform `pbr`) reads roughness and shade from the pack and sets the window
   openings `recess_m` behind the wall: the glass shifts with the view and the far jamb and the head show as a
   reveal in the casing's own colour, darker toward the glass and under the head. Near rows only (`recess_end_m`).
5. `Storefront.build_relief()` adds, in the row's own picture surface: the bays as real boxes or canted bays carrying
   their part of the picture (a box bay's sides repeat its centre post), a stone slab and a railing quad for each
   balcony, a cloth awning in the picture's own awning cloth over the 3D shop, and a square hanging blade sign
   (`shop_blades.png`, written by `tools/gen_shop_signs.py`, invented names only) that reads head-on from the road.
   About 20 triangles a house. The railing quad (vertex colour `Storefront.RAIL`) is the picture's own scrollwork,
   cut out by the pack's B: between the scrolls it shows the wall 0.6 m behind, so no alpha and no extra draw. Mip-mapped
   B stays the share of open wall, so a far railing reads as the picture's railing (the old bar pattern turned into a
   grey veil past about 25 m).
6. A relief house gets no generic stone ledges or eave cornice (`Storefront.build_depth()`): they did not line up
   with the picture's own mouldings. Wall-mounted layout props (`street_ac_*`) on the street face of a relief row are
   hidden by `PhotoFronts._hide_wall_units()`: they stood in front of the bays as black boxes. So are the layout box
   signs (`sign_box_*`): an 8 m box ran across the Ortakoy awnings and canopies.
7. After dark the shader puts a room behind each lit PBR opening (near rows, `room_end_m`): the view ray goes
   `room_depth_m` in and the opening mask says where it lands, back wall (brighter toward the ceiling, a darker
   furniture band at its foot), ceiling (the lamp's hot spot halfway in), floor or side wall, and the pane is brighter
   at its head than at its sill from any angle (what still reads past 30 m). Three windows in four get wide, dark
   tied-back curtain panels (edge test on a fixed sharp mip, so they survive a grazing view), and about one flat in
   twelve is dark. The room colour is the `_lights.jpg` state (about four rooms in five lit). Up the wall the glow of a
   PBR set is kept where its G says there is a window (mip-mapped G = the window share), not where the glow is bright:
   far windows blended with their wall in the mips had dropped under the brightness test and the street 40 to 70 m
   ahead went dark.
8. Bogaz grouping: the Ortakoy group takes every frontage from the grid to `s_before` (860 m), so the start reads as one
   row; `keep_aspect` puts half a slot's squash into the height (sqrt), the house is 6.6 x 13.2 m like its
   512 x 1024 px, the houses of a frontage share one eave line (`height_vary` 0) and stand 0.12 m apart at most: full
   aspect and the old 0.36 m setback stepped up to 2.7 m between neighbours and bared tall brick party walls.
9. Shop glass of the packed Ortakoy rows (`build_ortakoy_rows.py whole_panes()`): every glass patch, and every dark
   neutral patch with its hairline beads kept, is filled to its bounding box, and only long straight painted bars are
   cut back out as frames. The first mask had holes at reflections and took facade_05's black frames for glass, so the
   pasted interior came out torn into strips.

Limits to know: the railing cut-out is derived from the picture, so iron over dark glass is only partly found; the reveal colour is the
picture's own blurred tone, not a measured wall colour; the de-light pass is mild; the night picture of a packed atlas
is derived, not generated, so its rooms have no furniture (only curtains and light).

## Records
One record per shipped texture in `ASSET_MANIFEST.json`: `"source": "generated:ai"`, `"license": "project-owned"`, a
note that says it was generated with ChatGPT image generation from a text prompt for this project and names the source
PNG. Pattern: the `photo_front_facade_row_01*` records. `py -3.10 tools/asset_factory.py validate` must end with
`0 failing`.

## Rules for a parallel session
- Work only in your worktree and only in the files your task names. Commit on your own branch; messages end with
  `Co-Authored-By: Claude Haiku 5.5 <noreply@anthropic.com>`. Never push, never merge, never touch `main`, never delete
  other people's files.
- Do not edit `game/project.godot`, `game/tests/run_tests.gd`, `game/race/race_scene.gd`, or anything under
  `evidence/screens/ortakoy_benchmark/` (after a benchmark capture copy the shots you need into your own
  `evidence/screens/<name>/` folder and restore that folder with `git checkout -- evidence/screens/ortakoy_benchmark`).
- Do not loosen an existing test to make it pass.
- Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`. Every run uses `--audio-driver Dummy` and a
  shell `timeout`. A new worktree has no `.godot` folder: run
  `godot --headless --audio-driver Dummy --path game --import` once first (several minutes).
- Frame budget: at most 500 draw calls and 450000 primitives (read `perf` in the capture JSON).
- Tokens: the owner is short on usage. Read only the files you need, never dump whole logs, look at no more than six
  images in total and prefer cropped or half-size views, start no subagents. Final report under 200 words: branch,
  commit SHAs, what changed, capture paths, draw calls and primitives, what is still weak.

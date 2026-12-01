# TASKS — STREET EMPIRE final completion (queue, newest state first)

Branch `claude/street-empire-final-completion-2cf624` (from release/rc-2026-11-28 c305ec7d). Lead and workers: Fable 5.2 only (owner, 2026-11-29).
Workers run in their own worktrees and report a branch; only the lead merges. Full suite runs once at integration.

## Done this session
- [x] Factory front end `assets_src/pipeline/ingest_vehicle.py` (+ `ingest_configs/`): any glb/gltf/blend/fbx/obj -> prepare_vehicle source layout.
- [x] Kestrel Apex (Khronos Car Concept, CC BY 4.0): LODs 86k/27k/6.7k, catalog (super, 60000), licence records, tests. Fleet 24.
- [x] Showroom on the Poly Haven Studio Small 08 HDRI (CC0): image-based light, softbox paint mirror, lit cyclorama, closer camera.
- [x] Quality gate frames: `evidence/screens/quality_gate/`, `evidence/screens/ortakoy_benchmark/*_kestrel_apex.png`.

- [x] City domination merged (4 districts, crews, boss rep gate, conquest rewards, player level, city map, save v5).
- [x] Gameplay worker merged (traffic sensing, drift exit defaults, smoke, engine type by mass, pursuit demo order).
- [x] Night bridge towers, Apex tail light bar, soak_boot BOM.

## Queue (lead)
1. Owner: sign in to BlendSwap for TYPE 4 (B16); device session on an iPhone; `ios-release-N` tag; App Store Connect steps.
2. Galata into the career ladder and the city map (needs a save-compatible district 5); Besiktas and Levent are not built.
3. Hitches in the 30 s after GO (track meshes entering view), lossless photo textures of 1024 px and more, garage floor mirror at LOD0.
4. Captures still missing: under-attack city map, defended/lost results line, Low preset on Galata.
5. Preview video (real capture); a results screenshot from a real race for the store set.
6. Human playtest: boss and defence races, Galata, the six new cars, the drift defaults; a listening pass on the audio.

## Commands
- Ingest: `blender -b --factory-startup --disable-autoexec -P assets_src/pipeline/ingest_vehicle.py -- assets_src/pipeline/ingest_configs/<id>.json`
- Build LODs: `py -3.10 assets_src/pipeline/rebuild_vehicles.py <id>` then `godot --headless --audio-driver Dummy --path game --import`
- Gate frames: capture `quality_gate` and `ortakoy_benchmark --car=<id> --tod=day`

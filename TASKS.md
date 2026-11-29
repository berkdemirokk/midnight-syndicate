# TASKS — STREET EMPIRE final completion (queue, newest state first)

Branch `claude/street-empire-final-completion-2cf624` (from release/rc-2026-11-28 c305ec7d). Lead and workers: Fable 5.2 only (owner, 2026-11-29).
Workers run in their own worktrees and report a branch; only the lead merges. Full suite runs once at integration.

## Done this session
- [x] Factory front end `assets_src/pipeline/ingest_vehicle.py` (+ `ingest_configs/`): any glb/gltf/blend/fbx/obj -> prepare_vehicle source layout.
- [x] Kestrel Apex (Khronos Car Concept, CC BY 4.0): LODs 86k/27k/6.7k, catalog (super, 60000), licence records, tests. Fleet 24.
- [x] Showroom on the Poly Haven Studio Small 08 HDRI (CC0): image-based light, softbox paint mirror, lit cyclorama, closer camera.
- [x] Quality gate frames: `evidence/screens/quality_gate/`, `evidence/screens/ortakoy_benchmark/*_kestrel_apex.png`.

## In progress (workers)
- [ ] City domination (districts, crews, leaders, boss races, ownership, player level, map screen, save migration).
- [ ] Rival AI senses traffic, stuck recovery, drift exit, collision feedback, smoke, pursuit completion, engine audio.

## Queue (lead)
1. Merge the two worker branches; fix conflicts; targeted tests.
2. Vehicles to 30: blocked on B16/B17 (owner sign-in to BlendSwap / Sketchfab). Then one ingest config + vehicle config per car.
3. Kestrel Apex polish: tail lamps readable from the chase camera, day paint saturation in the race scene.
4. Garage framing: car clear of the side panels; garage room look (not only the menu stage).
5. Istanbul: night bridge towers, facade depth on the foreground rows, sea wall and kerb; Besiktas/Galata/Levent are not built.
6. Economy check with the larger roster (`tools/economy_sim.py`, test_economy band 1.5-2.0).
7. Mobile: draw calls per car (22 surfaces at LOD0), frame spikes; no iPhone numbers exist.
8. Full regression, Windows package, iOS dry export, PROGRESS session 14, PR update. Owner-only: tags, TestFlight, device test.

## Commands
- Ingest: `blender -b --factory-startup --disable-autoexec -P assets_src/pipeline/ingest_vehicle.py -- assets_src/pipeline/ingest_configs/<id>.json`
- Build LODs: `py -3.10 assets_src/pipeline/rebuild_vehicles.py <id>` then `godot --headless --audio-driver Dummy --path game --import`
- Gate frames: capture `quality_gate` and `ortakoy_benchmark --car=<id> --tod=day`

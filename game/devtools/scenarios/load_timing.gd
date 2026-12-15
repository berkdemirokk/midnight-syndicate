extends "res://devtools/capture_scenario.gd"
## Race load, step by step (devtools, windowed GPU run): the milliseconds of every RaceScene build step, the warm-up, the
## longest frame during the load, and texture / video / static memory before the load, in the race and after leaving it.
## --event=<id> (default neon_strip_circuit), --hold=<s in the race, default 5>, --textures=<n> lists the n largest textures in the race,
## --leave=retry: also retries once and prints the load time of the retry. Add --spread-load to run the spread build in a capture.

const SCENE: String = "res://race/race_scene.tscn"
const MENU: String = "res://ui/menus/main_menu.tscn"
const MB: float = 1048576.0


func run() -> void:
	var event_id: String = _arg("--event=", "neon_strip_circuit")
	var hold: float = float(_arg("--hold=", "5"))
	var top: int = int(_arg("--textures=", "25"))
	var cfg: RaceConfig = EventCatalog.config_for(event_id)
	if cfg == null:
		cap.fail("load_timing: unknown event %s" % event_id)
		return
	cfg.autopilot = true
	cfg.use_garage_paint = false
	cfg.tutorial = true
	MSTheme.set_phone(true)
	cap.set_size(2556, 1179)
	await cap.wait_frames(30)
	_mem("harness")
	var menu0: Node = (load(MENU) as PackedScene).instantiate()  # the menus the player starts from: the level to fall back to
	tree.root.add_child(menu0)
	await cap.wait_seconds(4.0)
	_mem("menu_before")
	menu0.queue_free()
	await cap.wait_frames(30)
	_mem("before")
	var t0: int = Time.get_ticks_msec()
	var scene: RaceScene = (load(SCENE) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	tree.root.add_child(scene)
	var built_ms: int = -1
	var warm_ms: int = -1
	var frames: PackedInt64Array = PackedInt64Array()
	var last: int = Time.get_ticks_usec()
	var wait_max: int = 120000
	while Time.get_ticks_msec() - t0 < wait_max:
		await tree.process_frame
		var now: int = Time.get_ticks_usec()
		frames.append(now - last)
		last = now
		if built_ms < 0 and not scene._building and scene.race != null and scene.camera != null:
			built_ms = Time.get_ticks_msec() - t0
		if built_ms >= 0 and warm_ms < 0 and scene.get_node_or_null("RaceWarmup") == null:
			warm_ms = Time.get_ticks_msec() - t0
			break
	frames.sort()
	print("load_timing: spread=%s built_ms=%d until_warmup_gone_ms=%d frames=%d longest_frame_ms=%.1f second_longest_ms=%.1f warm_stats=%s" % [
		str(scene._spread), built_ms, warm_ms, frames.size(), frames[frames.size() - 1] / 1000.0, frames[frames.size() - 2] / 1000.0, str(RaceWarmup.last_stats)])
	for st: Dictionary in RaceScene.load_steps:
		print("load_timing: step %s %.1f ms" % [st["step"], float(st["ms"])])
	await cap.wait_seconds(hold)
	_mem("race")
	await cap.shot("load_timing_race")
	var lm: Vector2 = PerfCard.lightmap_usage(scene)
	print("load_timing: lightmaps %d, %.1f MB" % [int(lm.x), lm.y])
	if top > 0:
		_textures(scene, top)
	if _arg("--leave=", "") == "retry":
		var r0: int = Time.get_ticks_msec()
		scene.retry()
		await cap.wait_frames(5)
		while (scene._building or scene.race == null) and Time.get_ticks_msec() - r0 < 60000:
			await tree.process_frame
		print("load_timing: retry built_ms=%d" % (Time.get_ticks_msec() - r0))
		for st: Dictionary in RaceScene.load_steps:
			print("load_timing: retry step %s %.1f ms" % [st["step"], float(st["ms"])])
		await cap.wait_seconds(2.0)
		_mem("race_after_retry")
	scene.queue_free()
	await cap.wait_frames(10)
	var menu: Node = (load(MENU) as PackedScene).instantiate()  # what the player sees after leaving: the main menu
	tree.root.add_child(menu)
	await cap.wait_seconds(4.0)
	_mem("menu")
	if _arg("--experiments=", "") != "":
		await _experiments()
	menu.queue_free()


## What falls when a cache is cleared (texture MB after each step, 20 frames of settling).
func _experiments() -> void:
	var steps: Array[Array] = [
		["MaterialLibrary", func() -> void: MaterialLibrary.clear_cache()],
		["Greenery", func() -> void: Greenery.clear_cache()],
		["RailPanels", func() -> void: RailPanels.clear_cache()],
		["CarMaterials._shared", func() -> void: CarMaterials._shared.clear(); CarMaterials._tex.clear()],
		["CarWheelBatch+DrawMerge+TrafficModels", func() -> void: CarWheelBatch.clear_cache(); CarDrawMerge._cache.clear(); TrafficModels._cache.clear()],
		["preloaded_track", func() -> void: RaceScene.release_preloaded_track()],
	]
	for path: String in ["res://world/istanbul_taksim/istanbul_taksim.tscn", "res://race/race_scene.tscn", "res://assets/textures/cc0/asphalt_02/normal.jpg",
			"res://assets/world/istanbul_taksim/crowd/taksim_crowd_atlas.png", "res://assets/vehicles/shared/tail_atlas_lit.jpg", "res://assets/world/kits/buildings/textures/window_atlas_basecolor.png"]:
		var cached: bool = ResourceLoader.has_cached(path)
		var refs: int = -1
		if cached:
			var r: Resource = load(path)
			refs = r.get_reference_count() - 1
		print("load_timing: cached %s %s refs_besides_cache_and_me %d" % [path.get_file(), str(cached), refs])
	for st: Array in steps:
		(st[1] as Callable).call()
		await cap.wait_frames(20)
		_mem("after_clear_" + str(st[0]))


func _mem(tag: String) -> void:
	print("load_timing: mem %s texture_mb %.1f video_mb %.1f buffer_mb %.1f static_mb %.1f objects %d resources %d nodes %d" % [
		tag,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / MB,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / MB,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / MB,
		OS.get_static_memory_usage() / MB,
		int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))])


## The textures the live tree holds (mesh materials, shader parameters, sprites), the largest first, sized from the image data.
## RenderingServer has no per-texture listing in a release build, so this walks the nodes under root.
func _textures(root: Node, top: int) -> void:
	var seen: Dictionary = {}
	var rows: Array[Dictionary] = []
	for n: Node in root.find_children("*", "", true, false):
		var mats: Array[Material] = []
		if n is GeometryInstance3D:
			var gi := n as GeometryInstance3D
			mats.append(gi.material_override)
			mats.append(gi.material_overlay)
			if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
				var m: Mesh = (n as MeshInstance3D).mesh
				for k: int in m.get_surface_count():
					mats.append((n as MeshInstance3D).get_surface_override_material(k))
					mats.append(m.surface_get_material(k))
			elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null and (n as MultiMeshInstance3D).multimesh.mesh != null:
				var mm: Mesh = (n as MultiMeshInstance3D).multimesh.mesh
				for k: int in mm.get_surface_count():
					mats.append(mm.surface_get_material(k))
		for m: Material in mats:
			_scan_material(m, seen, rows)
		if n is Sprite3D and (n as Sprite3D).texture != null:
			_add_tex((n as Sprite3D).texture, seen, rows)
		elif n is TextureRect and (n as TextureRect).texture != null:
			_add_tex((n as TextureRect).texture, seen, rows)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["mb"]) > float(b["mb"]))
	var total: float = 0.0
	for r: Dictionary in rows:
		total += float(r["mb"])
	print("load_timing: textures_in_tree %d total_mb %.1f" % [rows.size(), total])
	for i: int in mini(top, rows.size()):
		var r: Dictionary = rows[i]
		print("load_timing: tex %.2f MB %dx%d %s" % [float(r["mb"]), int(r["w"]), int(r["h"]), str(r["path"])])


func _scan_material(m: Material, seen: Dictionary, rows: Array[Dictionary]) -> void:
	if m == null or seen.has(m.get_instance_id()):
		return
	seen[m.get_instance_id()] = true
	if m is BaseMaterial3D:
		for p: int in BaseMaterial3D.TEXTURE_MAX:
			var t: Texture2D = (m as BaseMaterial3D).get_texture(p as BaseMaterial3D.TextureParam)
			if t != null:
				_add_tex(t, seen, rows)
	elif m is ShaderMaterial and (m as ShaderMaterial).shader != null:
		for u: Dictionary in (m as ShaderMaterial).shader.get_shader_uniform_list():
			var v: Variant = (m as ShaderMaterial).get_shader_parameter(String(u["name"]))
			if v is Texture2D:
				_add_tex(v as Texture2D, seen, rows)
	if m.next_pass != null:
		_scan_material(m.next_pass, seen, rows)


func _add_tex(t: Texture2D, seen: Dictionary, rows: Array[Dictionary]) -> void:
	if seen.has(t.get_instance_id()):
		return
	seen[t.get_instance_id()] = true
	var img: Image = t.get_image()
	var bytes: int = img.get_data().size() if img != null else t.get_width() * t.get_height() * 4
	rows.append({"mb": float(bytes) / MB, "w": t.get_width(), "h": t.get_height(), "path": t.resource_path if t.resource_path != "" else str(t)})


func _arg(prefix: String, fallback: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.trim_prefix(prefix)
	return fallback

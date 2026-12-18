extends "res://devtools/capture_scenario.gd"
## Texture memory attribution (devtools, windowed GPU run): start menu, one race, back to the menu, then each renderer
## allocation that could be left behind is released one at a time and the texture memory printed after it, and again after
## it is re-created. --event=<id> (default taksim_dusk_drift), --hold=<s>,.

const SCENE: String = "res://race/race_scene.tscn"
const MENU: String = "res://ui/menus/main_menu.tscn"
const MB: float = 1048576.0


func run() -> void:
	var event_id: String = _arg("--event=", "neon_strip_circuit")
	var hold: float = float(_arg("--hold=", "3"))
	MSTheme.set_phone(true)
	cap.set_size(2556, 1179)
	await cap.wait_frames(30)
	var menu0: Node = (load(MENU) as PackedScene).instantiate()
	tree.root.add_child(menu0)
	await cap.wait_seconds(3.0)
	print("mem_attrib: start_menu %s" % _mem())
	menu0.queue_free()
	await cap.wait_frames(20)
	print("mem_attrib: start_menu_freed %s" % _mem())
	var cfg: RaceConfig = EventCatalog.config_for(event_id)
	cfg.autopilot = true
	cfg.use_garage_paint = false
	cfg.tutorial = true
	var scene: RaceScene = (load(SCENE) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	tree.root.add_child(scene)
	var t0: int = Time.get_ticks_msec()
	while (scene._building or scene.race == null or scene.get_node_or_null("RaceWarmup") != null) and Time.get_ticks_msec() - t0 < 120000:
		await tree.process_frame
	await cap.wait_seconds(hold)
	print("mem_attrib: in_race %s probes %d" % [_mem(), _count_probes(scene)])
	scene.queue_free()
	await cap.wait_seconds(2.0)
	print("mem_attrib: after_race_before_menu %s" % _mem())
	var menu: Node = (load(MENU) as PackedScene).instantiate()
	tree.root.add_child(menu)
	await cap.wait_seconds(3.0)
	print("mem_attrib: menu_after_race %s" % _mem())
	menu.queue_free()
	await cap.wait_seconds(1.0)
	print("mem_attrib: menu_freed %s" % _mem())
	var root: Window = tree.root
	var base: float = _tex()
	# one candidate at a time: release, measure, re-create, measure
	var pos: int = root.positional_shadow_atlas_size
	await _try("positional_shadow_atlas_0 (was %d)" % pos, func() -> void: root.positional_shadow_atlas_size = 0,
		func() -> void: root.positional_shadow_atlas_size = pos)
	await _try("directional_shadow_16", func() -> void: RenderingServer.directional_shadow_atlas_set_size(16, false),
		func() -> void: RenderingServer.directional_shadow_atlas_set_size(int(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size.mobile", 1024)), false))
	var msaa: int = root.msaa_3d
	await _try("msaa_off (was %d)" % msaa, func() -> void: root.msaa_3d = Viewport.MSAA_DISABLED,
		func() -> void: root.msaa_3d = msaa as Viewport.MSAA)
	_census()
	var env: Environment = null
	print("mem_attrib: root_world_env %s" % str(env))
	print("mem_attrib: done base %.1f now %.1f" % [base, _tex()])


## Texture2D the static variables of every script class and the autoload nodes hold (nothing is released), largest holders first.
func _census() -> void:
	var rows: Array = []
	var seen: Dictionary = {}
	for c: Dictionary in ProjectSettings.get_global_class_list():
		var scr: Script = load(c["path"]) as Script
		if scr == null:
			continue
		for pr: Dictionary in scr.get_script_property_list():
			if not (pr["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE):
				continue
			var v: Variant = scr.get(pr["name"])
			if v == null:
				continue
			var acc: Array = [0.0, 0]
			_walk(v, seen, acc, 0)
			if acc[1] > 0:
				rows.append([acc[0], acc[1], "%s.%s" % [c["class"], pr["name"]]])
	for n: Node in tree.root.get_children():
		var acc: Array = [0.0, 0]
		_walk(n, seen, acc, 0)
		rows.append([acc[0], acc[1], "node " + n.name])
	rows.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	for r: Array in rows.slice(0, 40):
		print("mem_attrib: HOLDER %.1f MB %d tex %s" % [r[0], r[1], r[2]])


func _walk(v: Variant, seen: Dictionary, acc: Array, depth: int) -> void:
	if depth > 7:
		return
	if v is Dictionary:
		for k: Variant in (v as Dictionary):
			_walk((v as Dictionary)[k], seen, acc, depth + 1)
	elif v is Array:
		for e: Variant in (v as Array):
			_walk(e, seen, acc, depth + 1)
	elif v is Object and is_instance_valid(v):
		var o: Object = v
		if seen.has(o.get_instance_id()):
			return
		seen[o.get_instance_id()] = true
		if o is Texture2D:
			var t: Texture2D = o
			acc[0] += t.get_width() * t.get_height() * 4.0 * 1.33 / MB
			acc[1] += 1
			return
		if o is ShaderMaterial and (o as ShaderMaterial).shader != null:
			for u: Dictionary in (o as ShaderMaterial).shader.get_shader_uniform_list():
				_walk((o as ShaderMaterial).get_shader_parameter(u["name"]), seen, acc, depth + 1)
		if o is Mesh:
			for k: int in (o as Mesh).get_surface_count():
				_walk((o as Mesh).surface_get_material(k), seen, acc, depth + 1)
		if o is Node:
			for ch: Node in (o as Node).get_children():
				_walk(ch, seen, acc, depth + 1)
		for pr: Dictionary in o.get_property_list():
			if pr["type"] == TYPE_OBJECT or pr["type"] == TYPE_DICTIONARY or pr["type"] == TYPE_ARRAY:
				if pr["name"] in ["owner", "multiplayer", "script"]:
					continue
				_walk(o.get(pr["name"]), seen, acc, depth + 1)


func _try(label: String, release: Callable, restore: Callable) -> void:
	var a: float = _tex()
	release.call()
	await cap.wait_frames(10)
	await cap.wait_seconds(0.5)
	var b: float = _tex()
	restore.call()
	await cap.wait_frames(10)
	await cap.wait_seconds(0.5)
	var c: float = _tex()
	print("mem_attrib: CAND %s before %.1f released %.1f (%.1f MB) recreated %.1f" % [label, a, b, a - b, c])


func _count_probes(n: Node) -> int:
	var k: int = 1 if n is ReflectionProbe else 0
	for ch: Node in n.get_children():
		k += _count_probes(ch)
	return k


func _tex() -> float:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / MB


func _mem() -> String:
	return "texture_mb %.1f video_mb %.1f buffer_mb %.1f static_mb %.1f" % [_tex(),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / MB,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / MB, OS.get_static_memory_usage() / MB]


func _arg(prefix: String, fallback: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.trim_prefix(prefix)
	return fallback

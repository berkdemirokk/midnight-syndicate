extends "res://devtools/capture_scenario.gd"
## Memory over many races (devtools, windowed GPU run): race after race on the tracks given, back to the main menu after
## each one, and texture / video / static memory and object counts at every menu. A rise from round to round on the same
## tracks is a leak the phone pays for (iOS ends an app that grows too big, without a crash report).
## --events=<a,b,...> (default: one event per track), --rounds=<n> (default 2), --hold=<s in each race, default 3>.

const SCENE: String = "res://race/race_scene.tscn"
const MENU: String = "res://ui/menus/main_menu.tscn"
const MB: float = 1048576.0
const EVENTS: String = "neon_strip_circuit,harbour_run,ortakoy_night,wharf_sprint,midnight_time_trial,maslak_sprint,dolapdere_sprint"


func run() -> void:
	var events: PackedStringArray = _arg("--events=", EVENTS).split(",", false)
	var rounds: int = int(_arg("--rounds=", "2"))
	var hold: float = float(_arg("--hold=", "3"))
	MSTheme.set_phone(true)
	cap.set_size(2556, 1179)
	await cap.wait_frames(30)
	await _menu("start")
	var n: int = 0
	for r: int in rounds:
		for id: String in events:
			var cfg: RaceConfig = EventCatalog.config_for(id)
			if cfg == null:
				cap.fail("memory_loop: unknown event %s" % id)
				return
			cfg.autopilot = true
			cfg.use_garage_paint = false
			cfg.tutorial = true
			var t0: int = Time.get_ticks_msec()
			var scene: RaceScene = (load(SCENE) as PackedScene).instantiate() as RaceScene
			scene.config = cfg
			tree.root.add_child(scene)
			while (scene._building or scene.race == null or scene.get_node_or_null("RaceWarmup") != null) and Time.get_ticks_msec() - t0 < 120000:
				await tree.process_frame
			if scene._building or scene.race == null or scene.get_node_or_null("RaceWarmup") != null:
				cap.fail("memory_loop: %s did not finish loading" % id)
				scene.queue_free()
				return
			var load_ms: int = Time.get_ticks_msec() - t0
			await cap.wait_seconds(hold)
			n += 1
			print("memory_loop: race %d %s load_ms %d %s" % [n, id, load_ms, _mem()])
			scene.queue_free()
			await cap.wait_frames(10)
			await _menu("menu_after %d round %d %s" % [n, r + 1, id], n == events.size() * rounds)


func _menu(tag: String, last: bool = false) -> void:
	var menu: Node = (load(MENU) as PackedScene).instantiate()
	tree.root.add_child(menu)
	await cap.wait_seconds(3.0)
	print("memory_loop: %s %s" % [tag, _mem()])
	# Read back only after the last sample so screenshot allocations cannot affect the trend.
	if last:
		await cap.shot("last_menu")
	menu.queue_free()
	await cap.wait_frames(10)


func _mem() -> String:
	return "texture_mb %.1f video_mb %.1f buffer_mb %.1f static_mb %.1f objects %d resources %d nodes %d" % [
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / MB,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / MB,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / MB,
		OS.get_static_memory_usage() / MB,
		int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))]


func _arg(prefix: String, fallback: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.trim_prefix(prefix)
	return fallback

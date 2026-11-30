extends Node
## Leak bisect (devtools, headless, not a test). Builds and frees the real race scene back to back and prints static memory
## and object counts after every cycle, to tell a build-time leak (grows with no race ticks) from a per-tick one.
##   godot --headless --audio-driver Dummy --path game -s res://devtools/scenarios/leak_probe.gd -- --cycles=6 [--ticks=0] [--track=res://...]
## --ticks=N runs N physics frames per cycle (default 0: build and free only).

const RACE_SCENE: String = "res://race/race_scene.tscn"
const TRACK_SCENE: String = "res://world/istanbul_bogaz/istanbul_bogaz.tscn"
const MB: float = 1048576.0

var _cycles: int = 6
var _ticks: int = 0
var _track: String = TRACK_SCENE
var _opp: int = 5
var _clear_caches: bool = false  ## --clear: empty the static car mesh caches after every cycle
var _only_track: bool = false  ## --only=track: instance the track scene alone (no race, no cars)


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--cycles="):
			_cycles = a.trim_prefix("--cycles=").to_int()
		elif a.begins_with("--ticks="):
			_ticks = a.trim_prefix("--ticks=").to_int()
		elif a == "--clear":
			_clear_caches = true
		elif a.begins_with("--opp="):
			_opp = a.trim_prefix("--opp=").to_int()
		elif a == "--only=track":
			_only_track = true
		elif a.begins_with("--track="):
			_track = a.trim_prefix("--track=")
	get_node("/root/GameState").call("open_profile", "user://leak_probe_save.json")
	_run()


func _mem() -> String:
	return "static_mb %.2f objects %d nodes %d orphans %d resources %d" % [Performance.get_monitor(Performance.MEMORY_STATIC) / MB,
		int(Performance.get_monitor(Performance.OBJECT_COUNT)), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))]


func _run() -> void:
	print("leak_probe start: ", _mem())
	for k: int in _cycles:
		if _only_track:
			var t: Node = (load(_track) as PackedScene).instantiate()
			add_child(t)
			for i: int in 10:
				await get_tree().process_frame
			t.queue_free()
			for i: int in 30:
				await get_tree().process_frame
			print("leak_probe track-only cycle %d: %s" % [k + 1, _mem()])
			continue
		var cfg := RaceConfig.new()
		cfg.event_id = "leak_probe"
		cfg.track_scene = _track
		cfg.car_scene = CarCatalog.scene_path("noctra_sable")
		cfg.car_spec_path = CarCatalog.spec_path("noctra_sable")
		cfg.laps = 2
		cfg.opponent_count = _opp
		cfg.rival_mix = false
		cfg.traffic_enabled = false
		cfg.autopilot = true
		cfg.time_of_day = "night"
		var scene: RaceScene = (load(RACE_SCENE) as PackedScene).instantiate() as RaceScene
		scene.config = cfg
		add_child(scene)
		for i: int in 10:
			await get_tree().process_frame
		for i: int in _ticks:
			await get_tree().physics_frame
		scene.queue_free()
		for i: int in 30:
			await get_tree().process_frame
		if _clear_caches:
			CarWheelBatch._cache.clear()
			CarDrawMerge._cache.clear()
			for i: int in 5:
				await get_tree().process_frame
		print("leak_probe cycle %d: %s caches wheel %d merge %d" % [k + 1, _mem(), CarWheelBatch._cache.size(), CarDrawMerge._cache.size()])
	get_tree().quit(0)





extends "res://tests/test_case.gd"
## The soak devtool (devtools/soak.gd) is run only on the GPU by hand, so no other test loads it: a parse error would
## surface only in the middle of a perf session. This keeps it compiling.


func test_soak_script_compiles() -> void:
	var s: GDScript = load("res://devtools/soak.gd") as GDScript
	check(s != null and s.can_instantiate(), "devtools/soak.gd compiles")


func test_grid_during_build_is_load() -> void:
	var soak = load("res://devtools/soak.gd").new()
	var scene := RaceScene.new()
	scene.race = RaceManager.new()
	scene.add_child(scene.race)
	soak._scene = scene
	scene._building = true
	soak._update_phase()
	check(soak._phase == "load", "spread build is still under the loading card")
	scene._building = false
	soak._update_phase()
	check(soak._phase == "countdown", "do not hide real grid stalls")
	scene.free()
	soak.free()


func test_render_buckets_use_elapsed_time_including_stalls() -> void:
	var soak = load("res://devtools/soak.gd").new()
	soak._wall_ms = PackedFloat64Array([150.0, 10.0, 30.0])
	soak._frame_minute = PackedInt32Array([0, 0, 0])
	soak._wall_race = PackedByteArray([0, 1, 1])
	soak._wall_phase = PackedStringArray(["countdown", "race", "race"])
	var minute: Dictionary = soak._per_minute()[0]
	check(minute.frames_over_33ms == 1 and minute.frame_ms_max == 150.0, "countdown stall was clipped")
	check(is_equal_approx(minute.fps_avg, 15.79), "average FPS must include the stall")
	check(soak._per_minute_race()[0].fps_avg == 50.0 and soak._per_phase().race.fps_avg == 50.0, "race FPS uses the whole 40 ms")
	soak.free()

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

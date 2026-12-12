extends "res://tests/test_case.gd"
## Per-track caches must not outlive the race scene (docs/art/review/final_rc/mem_cross_track_x10.txt: texture memory
## rose by one track's worth per new track). Builds and frees the real race scene on two tracks. Run at --fixed-fps 60.

const SCENE_PATH: String = "res://race/race_scene.tscn"
const TRACK_A: String = "res://world/city_01/city_01.tscn"
const TRACK_B: String = "res://world/istanbul_bogaz/istanbul_bogaz.tscn"
const SETTLE_FRAMES: int = 90
const RESOURCE_TOLERANCE: int = 40


func _run_and_free(track: String) -> void:
	var cfg := RaceConfig.new()
	cfg.autopilot = true
	cfg.laps = 1
	cfg.opponent_count = 2
	cfg.track_scene = track
	cfg.car_scene = CarCatalog.scene_path("noctra_sable")
	cfg.car_spec_path = CarCatalog.spec_path("noctra_sable")
	var scene: RaceScene = (load(SCENE_PATH) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	add(scene)
	await frames(30)
	scene.queue_free()
	await frames(SETTLE_FRAMES)


func _sizes() -> Dictionary:
	return {
		"material_library_shared": MaterialLibrary._shared.size(),
		"material_library_per_building": MaterialLibrary._per_building.size(),
		"rail_panels": RailPanels._materials.size(),
		"greenery_photo_materials": Greenery._photo_materials.size(),
		"greenery_leaf_materials": Greenery._leaf_materials.size(),
		"galata_lamps": GalataProps._lamps.size(),
	}


func test_freed_race_scene_leaves_no_per_track_cache() -> void:
	await _run_and_free(TRACK_A)
	var after_a: Dictionary = _sizes()
	var res_a: int = int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
	await _run_and_free(TRACK_B)
	var after_b: Dictionary = _sizes()
	var res_b: int = int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
	metric("caches_after_a", after_a)
	metric("caches_after_b", after_b)
	metric("resources_after_a", res_a)
	metric("resources_after_b", res_b)
	print("track_release: after A ", after_a, " res ", res_a, " | after B ", after_b, " res ", res_b)
	for k: String in after_b:
		check(int(after_b[k]) == 0, "%s still holds %d entries after the race scene was freed" % [k, int(after_b[k])])
	check(res_b <= res_a + RESOURCE_TOLERANCE, "resources after track B (%d) exceed track A (%d) by more than %d" % [res_b, res_a, RESOURCE_TOLERANCE])

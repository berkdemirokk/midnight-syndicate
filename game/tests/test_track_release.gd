extends "res://tests/test_case.gd"
## Per-track caches must not accumulate across tracks (docs/art/review/final_rc/mem_cross_track_x10.txt: texture memory
## rose by one track's worth per new track). Builds and frees the real race scene; the caches keep only the current
## track's entries and keep them across races on the same track (time-of-day restore relies on the shared materials).
## Run at --fixed-fps 60.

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


func _keys() -> Dictionary:
	return {
		"material_library_shared": MaterialLibrary._shared.keys(),
		"material_library_per_building": MaterialLibrary._per_building.keys(),
		"greenery_photo_materials": Greenery._photo_materials.keys(),
		"greenery_meshes": Greenery._meshes.keys(),
		"greenery_leaf_materials": Greenery._leaf_materials.size(),
		"rail_panels": RailPanels._materials.size(),
	}


func _sorted(d: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k: String in d:
		var v: Variant = d[k]
		if v is Array:
			var a: Array = (v as Array).duplicate()
			a.sort()
			out[k] = a
		else:
			out[k] = v
	return out


func test_caches_hold_only_the_current_track() -> void:
	RaceScene.release_on_exit = false  # these two tests are about races that keep the caches (retry, a devtool's race after race)
	RaceScene.release_track_caches_for("")  # a fresh start for this test
	await _run_and_free(TRACK_B)
	var b_alone: Dictionary = _sorted(_keys())
	var res_b: int = int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
	check(int((b_alone["material_library_shared"] as Array).size()) > 0, "track B built no shared materials (test is blind)")
	await _run_and_free(TRACK_A)
	var a_alone: Dictionary = _sorted(_keys())
	var res_a: int = int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
	await _run_and_free(TRACK_B)
	var b_again: Dictionary = _sorted(_keys())
	var res_b2: int = int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
	metric("caches_b", b_alone)
	metric("caches_a", a_alone)
	metric("resources", [res_b, res_a, res_b2])
	for k: String in b_alone:
		check(b_again[k] == b_alone[k], "%s after B, A, B differs from B alone: track A entries stayed resident (%s vs %s)" % [k, str(b_again[k]).left(200), str(b_alone[k]).left(200)])
	check(res_b2 <= res_b + RESOURCE_TOLERANCE, "resources after B, A, B (%d) exceed B alone (%d) by more than %d" % [res_b2, res_b, RESOURCE_TOLERANCE])
	RaceScene.release_on_exit = true


func test_same_track_keeps_its_shared_materials() -> void:
	RaceScene.release_on_exit = false
	RaceScene.release_track_caches_for("")
	await _run_and_free(TRACK_A)
	var road: Material = MaterialLibrary.get_material("M_Asphalt")
	await _run_and_free(TRACK_A)
	check(MaterialLibrary.get_material("M_Asphalt") == road, "a second race on the same track rebuilt the shared road material")
	RaceScene.release_on_exit = true


## Changed on purpose (2026-12-15): a race left for the menus drops the whole track's caches, so the textures do not stay
## resident under the menus and the next load (iOS kills an app that only grows).
func test_leaving_a_race_releases_the_track_caches() -> void:
	RaceScene.release_on_exit = true
	RaceScene.release_track_caches_for("")
	await _run_and_free(TRACK_A)
	var k: Dictionary = _keys()
	check((k["material_library_shared"] as Array).is_empty() and (k["material_library_per_building"] as Array).is_empty(), "the library still holds materials after the race was left")
	check((k["greenery_meshes"] as Array).is_empty() and (k["greenery_photo_materials"] as Array).is_empty(), "the trees still hold meshes and materials after the race was left")
	check(int(k["greenery_leaf_materials"]) == 0 and int(k["rail_panels"]) == 0, "leaf or rail materials still cached after the race was left")
	check(CarMaterials._carved.is_empty() and CarMaterials._reverse_split.is_empty(), "previous grid still retains split meshes")
	# CarMaterials is kept on purpose (the first car of the next race builds 0.2 s faster); MemoryRelief drops it on a memory warning
	check(CarWheelBatch._cache.is_empty() and CarDrawMerge._cache.is_empty() and TrafficModels._cache.is_empty(), "car or traffic caches still held after the race was left")
	check(RaceScene.preloaded_track == null, "the preloaded track is still held")
	# the next race on the same track builds again from nothing
	await _run_and_free(TRACK_A)
	check(MaterialLibrary.get_material("M_Asphalt") != null, "the library does not rebuild after a release")

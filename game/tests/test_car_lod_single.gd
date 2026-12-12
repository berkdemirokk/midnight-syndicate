extends "res://tests/test_case.gd"
## Low preset car LOD rule (CarLod.script_switch): one LOD root draws per car at every camera distance, never two,
## never none; a rival (min_lod 1) never shows LOD0; the shown LOD follows lod_for_distance up to the hysteresis; a
## camera held at a boundary does not make the car swap meshes; the shown LOD's meshes carry no engine visibility range
## (a per-mesh range switched wheels, glass and body at different distances: parts vanished or doubled).

const DISTANCES_M: Array[float] = [0.5, 3.0, 5.9, 6.1, 8.0, 11.9, 12.1, 13.5, 20.0, 40.0, 69.0, 71.5, 100.0, 139.0, 141.5, 220.0]
const LOD1_START_M: float = 6.0
const LOD2_START_M: float = 12.0

var _spawned: Array[Node] = []


func _spawn(id: String, rival: bool) -> Array:
	var root := Node3D.new()
	add(root)
	_spawned.append(root)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	var car: CarLod = (load(CarCatalog.scene_path(id)) as PackedScene).instantiate() as CarLod
	root.add_child(car)
	car.lod1_start_m = LOD1_START_M
	car.lod2_start_m = LOD2_START_M
	car.fade_margin_m = 0.0
	car.script_switch = true
	if rival:
		car.min_lod = 1
	car.set_forced(-1)
	return [car, cam]


func _visible_roots(car: CarLod) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i: int in CarLod.LOD_NAMES.size():
		var n: Node3D = car.get_node_or_null(CarLod.LOD_NAMES[i]) as Node3D
		if n != null and n.visible:
			out.append(i)
	return out


func _place(cam: Camera3D, d: float) -> void:
	cam.global_position = Vector3(0.0, 0.0, d)  # the car origin is at 0: camera distance = d


func test_every_car_draws_exactly_one_lod_on_low() -> void:
	for entry: Dictionary in CarCatalog.DEFAULT_CARS:
		var id: String = String(entry["id"])
		for rival: bool in [false, true]:
			var pair: Array = _spawn(id, rival)
			var car: CarLod = pair[0]
			var cam: Camera3D = pair[1]
			var sweep: Array[float] = DISTANCES_M.duplicate()
			var back: Array[float] = DISTANCES_M.duplicate()
			back.reverse()
			sweep.append_array(back)
			for d: float in sweep:
				_place(cam, d)
				await frames(1)
				var shown: PackedInt32Array = _visible_roots(car)
				check(shown.size() == 1, "%s rival=%s at %.1f m shows LODs %s" % [id, rival, d, shown])
				if shown.size() != 1:
					continue
				var want_near: int = car.lod_for_distance(maxf(d - car.hysteresis_m, 0.0))
				var want_far: int = car.lod_for_distance(d + car.hysteresis_m)
				check(shown[0] >= want_near and shown[0] <= want_far, "%s rival=%s at %.1f m shows LOD%d, rule says %d..%d" % [id, rival, d, shown[0], want_near, want_far])
				check(not (rival and shown[0] == 0), "%s rival shows LOD0 at %.1f m" % [id, d])
				check(car.lods_drawn_at(d) == shown, "%s lods_drawn_at(%.1f) %s, shown %s" % [id, d, car.lods_drawn_at(d), shown])
				check(car.get_wheel_nodes().size() == 4, "%s at %.1f m: active LOD has %d wheel nodes" % [id, d, car.get_wheel_nodes().size()])
	await cleanup(_spawned)
	_spawned.clear()


func test_shown_lod_meshes_have_no_engine_range() -> void:
	var pair: Array = _spawn("noctra_sable", true)
	var car: CarLod = pair[0]
	await frames(1)
	for lod_name: String in CarLod.LOD_NAMES:
		var lod: Node = car.get_node_or_null(lod_name)
		if lod == null:
			continue
		for n: Node in lod.find_children("*", "GeometryInstance3D", true, false):
			var gi: GeometryInstance3D = n as GeometryInstance3D
			check(gi.visibility_range_begin == 0.0 and gi.visibility_range_end == 0.0, "%s/%s has range %.1f-%.1f" % [lod_name, gi.name, gi.visibility_range_begin, gi.visibility_range_end])
	await cleanup(_spawned)
	_spawned.clear()


func test_boundary_jitter_does_not_swap_meshes() -> void:
	var pair: Array = _spawn("kestrel_apex", true)
	var car: CarLod = pair[0]
	var cam: Camera3D = pair[1]
	_place(cam, LOD2_START_M - 2.0)
	await frames(1)
	check(_visible_roots(car) == PackedInt32Array([1]), "start on LOD1")
	var swaps: int = 0
	var last: PackedInt32Array = _visible_roots(car)
	for k: int in 20:
		_place(cam, LOD2_START_M + (0.4 if k % 2 == 0 else -0.4))
		await frames(1)
		var now: PackedInt32Array = _visible_roots(car)
		if now != last:
			swaps += 1
		last = now
	check(swaps <= 1, "jitter of 0.4 m at the LOD1/LOD2 boundary swapped meshes %d times" % swaps)
	_place(cam, LOD2_START_M + 2.0)
	await frames(1)
	check(_visible_roots(car) == PackedInt32Array([2]), "past the hysteresis the car is on LOD2, got %s" % _visible_roots(car))
	await cleanup(_spawned)
	_spawned.clear()


func test_forced_lod_still_wins_over_script_switch() -> void:
	var pair: Array = _spawn("noctra_sable", true)
	var car: CarLod = pair[0]
	var cam: Camera3D = pair[1]
	_place(cam, 3.0)
	car.set_forced(2)
	await frames(1)
	check(_visible_roots(car) == PackedInt32Array([2]), "forced LOD2 at 3 m, shown %s" % _visible_roots(car))
	car.set_forced(-1)
	await frames(1)
	check(_visible_roots(car) == PackedInt32Array([1]), "back to the rule at 3 m: rival LOD1, shown %s" % _visible_roots(car))
	await cleanup(_spawned)
	_spawned.clear()


## A new current camera (the warm-up handing back to the chase camera) must not draw a frame with the LOD the old
## camera picked: refresh() switches at once, without waiting for the next _process.
func test_refresh_switches_at_once_for_a_new_camera() -> void:
	var pair: Array = _spawn("noctra_sable", false)
	var car: CarLod = pair[0]
	var cam: Camera3D = pair[1]
	_place(cam, 100.0)
	await frames(1)
	check(_visible_roots(car) == PackedInt32Array([2]), "far camera: LOD2, shown %s" % _visible_roots(car))
	var near := Camera3D.new()
	(pair[0] as Node).get_parent().add_child(near)
	near.global_position = Vector3(0.0, 0.0, 3.0)
	near.current = true
	car.refresh()
	check(_visible_roots(car) == PackedInt32Array([0]), "refresh at 3 m from the new camera: LOD0 at once, shown %s" % _visible_roots(car))
	await cleanup(_spawned)
	_spawned.clear()

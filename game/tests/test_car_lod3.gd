extends "res://tests/test_case.gd"
## LOD3 of every catalog car (very far): present, 1.5 to 3k triangles, at most 3 materials, wheel nodes for CarVisual,
## inside the LOD0 box, switched in at lod3_start_m with LOD2 ending there.

const TRI_MIN: int = 1500
const TRI_MAX: int = 3000
const MAX_MATERIALS: int = 3
const BOX_MARGIN_M: float = 0.1

var _spawned: Array[Node] = []


func _ids() -> Array[String]:
	var out: Array[String] = []
	for d: Dictionary in CarCatalog.DEFAULT_CARS:
		out.append(String(d["id"]))
	return out


func _spawn(id: String) -> CarLod:
	var car: CarLod = (load(CarCatalog.scene_path(id)) as PackedScene).instantiate() as CarLod
	add(car)
	_spawned.append(car)
	return car


func _meshes(root: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for n: Node in root.find_children("*", "MeshInstance3D", true, false):
		out.append(n as MeshInstance3D)
	return out


func _box(car: Node3D, lod_name: String) -> AABB:
	var box := AABB()
	var first: bool = true
	var inv: Transform3D = car.global_transform.affine_inverse()
	for mi: MeshInstance3D in _meshes(car.get_node(lod_name)):
		if mi.name == "col_body" or mi.mesh == null:
			continue
		var b: AABB = (inv * mi.global_transform) * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


func test_every_catalog_car_has_a_small_lod3() -> void:
	for id: String in _ids():
		var car: CarLod = _spawn(id)
		await frames(1)
		var lod3: Node3D = car.get_node_or_null("LOD3") as Node3D
		check(lod3 != null, "%s has no LOD3" % id)
		if lod3 == null:
			continue
		var tris: int = 0
		var mats: Dictionary = {}
		for mi: MeshInstance3D in _meshes(lod3):
			if mi.name == "col_body":
				continue
			for s: int in mi.mesh.get_surface_count():
				var idx: int = mi.mesh.surface_get_array_index_len(s)
				tris += (idx if idx > 0 else mi.mesh.surface_get_array_len(s)) / 3
				var m: Material = mi.get_active_material(s)
				mats[m.resource_name if m != null else "?"] = true
		check(tris >= TRI_MIN and tris <= TRI_MAX, "%s LOD3 has %d triangles, want %d to %d" % [id, tris, TRI_MIN, TRI_MAX])
		check(mats.size() <= MAX_MATERIALS and not mats.has("?"), "%s LOD3 materials %s" % [id, mats.keys()])
		for w: String in CarLod.WHEEL_NAMES:
			check(lod3.find_child(w, true, false) != null, "%s LOD3 has no %s" % [id, w])
		var box0: AABB = _box(car, "LOD0").grow(BOX_MARGIN_M)
		check(box0.encloses(_box(car, "LOD3")), "%s LOD3 leaves the LOD0 box" % id)
		check(car.lod_for_distance(car.lod3_start_m - 0.1) == 2 and car.lod_for_distance(car.lod3_start_m + 0.1) == 3, "%s LOD2/LOD3 boundary" % id)
		var body: MeshInstance3D = lod3.find_child("body", true, false) as MeshInstance3D
		var body2: MeshInstance3D = car.get_node("LOD2").find_child("body", true, false) as MeshInstance3D
		check(is_equal_approx(body.visibility_range_begin, car.lod3_start_m) and is_equal_approx(body2.visibility_range_end, car.lod3_start_m), "%s LOD3 ranges" % id)
	await cleanup(_spawned)
	_spawned.clear()


func test_forced_lod3_drives_its_wheels() -> void:
	var car: CarLod = _spawn("noctra_sable")
	await frames(1)
	car.set_forced(3)
	await frames(2)
	check(car.get_active_lod() == 3, "forced 3 gives LOD %d" % car.get_active_lod())
	var w: Array[Node3D] = car.get_wheel_nodes()
	check(w.size() == 4 and w[0].get_parent().name == "LOD3", "wheel set is not LOD3's")
	check(car.get_brake_nodes().is_empty(), "LOD3 has no brakes")
	await cleanup(_spawned)
	_spawned.clear()

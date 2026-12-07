extends SceneTree
## Where does a car's worst 1% paint noise sit? For each vertex above the car's noise p99: on an open edge (a panel
## border) or inside, and split into copies at its position (a UV seam or hard edge the weld could join) or single.
## Prints the shares and the ten densest 10 cm cells, so the fix can be picked (weld / paint_unify_deg / geometry).
## godot --headless --path game -s res://devtools/paint_noise_probe.gd -- --car=<id>


func _init() -> void:
	process_frame.connect(_run, CONNECT_ONE_SHOT)  # autoloads (CarCatalog needs GameState) exist from the first frame


func _run() -> void:
	var CarPaintMetrics: GDScript = load("res://tests/car_paint_metrics.gd")
	var id: String = ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--car="):
			id = a.trim_prefix("--car=")
	var root: Node = (load(CarPaintMetrics.lod0_path(id)) as PackedScene).instantiate()
	var rows: Array = []  # [noise, position, open_edge, copies]
	for n: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi.mesh == null:
			continue
		var xf: Transform3D = mi.global_transform if mi.is_inside_tree() else _world(mi)
		for s: int in mi.mesh.get_surface_count():
			var m: Material = mi.mesh.surface_get_material(s)
			if m == null or not m.resource_name.begins_with("M_Paint"):
				continue
			var arr: Array = mi.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var index: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var noise: PackedFloat32Array = CarPaintMetrics.noise(arr)
			var edge_use: Dictionary = {}
			for t: int in range(0, index.size(), 3):
				for k: int in 3:
					var a: int = index[t + k]
					var b: int = index[t + (k + 1) % 3]
					var key: Vector2i = Vector2i(mini(a, b), maxi(a, b))
					edge_use[key] = int(edge_use.get(key, 0)) + 1
			var open: Dictionary = {}
			for key: Vector2i in edge_use:
				if edge_use[key] == 1:
					open[key.x] = true
					open[key.y] = true
			var copies: Dictionary = {}
			for v: Vector3 in verts:
				var w: Vector3i = Vector3i((v / CarPaintMetrics.WELD_M).round())
				copies[w] = int(copies.get(w, 0)) + 1
			for i: int in verts.size():
				var w2: Vector3i = Vector3i((verts[i] / CarPaintMetrics.WELD_M).round())
				rows.append([noise[i], xf * verts[i], open.has(i), int(copies[w2])])
	root.free()
	rows.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var cut: int = int(rows.size() * 0.99)
	var worst: Array = rows.slice(cut)
	var n_open: int = 0
	var n_split: int = 0
	var cells: Dictionary = {}
	for r: Array in worst:
		n_open += int(r[2])
		n_split += int(r[3] > 1)
		var c: Vector3i = Vector3i((r[1] / 0.1).floor())
		cells[c] = int(cells.get(c, 0)) + 1
	print("PROBE %s verts=%d p99=%.1f worst=%d open_edge=%.0f%% split_copies=%.0f%% interior_single=%.0f%%" % [
		id, rows.size(), rows[cut][0], worst.size(), 100.0 * n_open / worst.size(), 100.0 * n_split / worst.size(),
		100.0 * worst.filter(func(r: Array) -> bool: return not r[2] and r[3] == 1).size() / worst.size()])
	var keys: Array = cells.keys()
	keys.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return cells[a] > cells[b])
	for c: Vector3i in keys.slice(0, 10):
		print("  cell %s m: %d" % [Vector3(c) * 0.1, cells[c]])
	quit(0)


func _world(n: Node3D) -> Transform3D:
	var t: Transform3D = n.transform
	var p: Node = n.get_parent()
	while p is Node3D:
		t = (p as Node3D).transform * t
		p = p.get_parent()
	return t

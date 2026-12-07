extends "res://tests/test_case.gd"
## Car quality round gate (docs/superpowers/plans/2026-12-07-car-and-road-quality.md, Task 1): paint normals on one
## smooth panel agree at every welded vertex. Cars in CarPaintMetrics.CARS_FIXED must pass; every catalog car is
## measured so the roll-out can see where it stands.


func test_disagreement_math_on_a_known_surface() -> void:
	# two copies of one position on one panel, 10 degrees apart: each is 5 degrees from the mean
	var a: Vector3 = Vector3.UP
	var b: Vector3 = Vector3.UP.rotated(Vector3.RIGHT, deg_to_rad(10.0))
	# a third copy across a 90 degree crease is its own panel: 0
	var c: Vector3 = Vector3.RIGHT
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([a, b, c])
	var d: PackedFloat32Array = CarPaintMetrics.disagreement(arrays)
	check(d.size() == 3, "one value per vertex")
	check_range(d[0], 4.9, 5.1, "copy a is 5 deg from its panel mean")
	check_range(d[1], 4.9, 5.1, "copy b is 5 deg from its panel mean")
	check(d[2] == 0.0, "a copy across a crease is its own panel")


func test_noise_is_zero_on_a_sphere_cap_and_high_on_a_dent() -> void:
	# a fan round vertex 0 on a sphere: neighbours are symmetric, so the centre normal equals their mean
	var verts: PackedVector3Array = PackedVector3Array([Vector3.UP])
	var norms: PackedVector3Array = PackedVector3Array([Vector3.UP])
	var index: PackedInt32Array = PackedInt32Array()
	for k: int in 8:
		var dir: Vector3 = Vector3.UP.rotated(Vector3.RIGHT, deg_to_rad(10.0)).rotated(Vector3.UP, TAU * k / 8.0)
		verts.append(dir)
		norms.append(dir)
		index.append_array(PackedInt32Array([0, 1 + k, 1 + (k + 1) % 8]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_INDEX] = index
	check(CarPaintMetrics.noise(arrays)[0] < 0.01, "sphere cap centre: no noise")
	norms[0] = Vector3.UP.rotated(Vector3.RIGHT, deg_to_rad(8.0))  # a dent tilts the centre normal
	arrays[Mesh.ARRAY_NORMAL] = norms
	check_range(CarPaintMetrics.noise(arrays)[0], 7.5, 8.5, "a tilted centre reads its tilt as noise")


func test_fixed_cars_paint_normals_agree() -> void:
	for id: String in CarPaintMetrics.CARS_FIXED:
		var p99: float = CarPaintMetrics.lod0_paint_p99(id)
		metric("paint_p99_deg_" + id, snappedf(p99, 0.1))
		var noise: float = CarPaintMetrics.lod0_paint_noise_p99(id)
		metric("paint_noise_p99_deg_" + id, snappedf(noise, 0.1))
		check(p99 >= 0.0, "%s has an M_Paint surface at LOD0" % id)
		check(noise <= CarPaintMetrics.GATE_NOISE_P99_DEG, "%s paint surface noise p99 %.1f deg (gate %.0f)" % [id, noise, CarPaintMetrics.GATE_NOISE_P99_DEG])
		check(p99 <= CarPaintMetrics.GATE_P99_DEG, "%s paint normals disagree p99 %.1f deg (gate %.0f)" % [id, p99, CarPaintMetrics.GATE_P99_DEG])


func test_every_catalog_car_is_measured() -> void:
	for id: String in CarCatalog.garage_ids():
		var p99: float = CarPaintMetrics.lod0_paint_p99(id)
		metric("paint_p99_deg_" + id, snappedf(p99, 0.1))
		metric("paint_noise_p99_deg_" + id, snappedf(CarPaintMetrics.lod0_paint_noise_p99(id), 0.1))
		check(p99 >= 0.0, "%s has an M_Paint surface at LOD0" % id)

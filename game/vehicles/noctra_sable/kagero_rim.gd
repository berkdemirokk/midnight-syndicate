extends RefCounted
## Replacement alloy for the Kagero's wide fan blades. Keep the original tyre
## surface (including its imported LODs), material slots and physical pivots.
## The cache is shared by the fleet: four corners at each of two detail levels.
static var _wheels: Dictionary = {}


static func clear_cache() -> void:
	_wheels.clear()


static func fit(car: Node) -> void:
	for level: int in 2:
		var root := car.get_node_or_null("LOD%d" % level)
		if root == null:
			continue
		for corner: String in ["FL", "FR", "RL", "RR"]:
			var wheel := root.get_node_or_null("wheel_" + corner) as MeshInstance3D
			if wheel == null or not wheel.mesh is ArrayMesh:
				continue
			var key := "%d%s" % [level, corner]
			if not _wheels.has(key):
				var source := wheel.mesh as ArrayMesh
				var alloy := ArrayMesh.new()
				for s: int in source.get_surface_count():
					var mat := source.surface_get_material(s)
					if mat != null and mat.resource_name == "M_Rim":
						alloy.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,
							_spokes(signf(wheel.position.x), corner.begins_with("R"), level))
					else:
						var arr := source.surface_get_arrays(s)
						var lods := CarDrawMerge.merged_lods([[0, arr[Mesh.ARRAY_INDEX], CarDrawMerge.surface_lods(source, s)]])
						alloy.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], lods)
					alloy.surface_set_material(s, mat)
				_wheels[key] = alloy
			wheel.mesh = _wheels[key]


static func _spokes(side: float, rear: bool, level: int) -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var axis := Vector3.RIGHT * side
	var lip := 0.155 if rear else 0.125
	var radius := 0.287 if rear else 0.277
	var hub := 0.096 if rear else 0.082
	var segments := 96 if level == 0 else 24
	# Cross section from the machined lip down into the graphite barrel.
	var profile := [Vector3(lip - 0.006, radius, 1.0), Vector3(lip, radius - 0.005, 0.84)]
	if level == 0:
		# Two-piece rim with a polished bead, inset fastener seat and inner bevel.
		profile.append_array([Vector3(lip, radius - 0.007, 0.42),
			Vector3(lip - 0.003, radius - 0.009, 0.26),
			Vector3(lip - 0.003, radius - 0.018, 0.76),
			Vector3(lip - 0.001, radius - 0.020, 0.98),
			Vector3(lip - 0.001, radius - 0.021, 0.38)])
		const FASTENERS := 15
		for j: int in FASTENERS:
			var bolt := Vector3.UP.rotated(axis, TAU * j / FASTENERS) * (radius - 0.0135)
			_ring(st, axis, bolt, 6, [Vector3(lip - 0.0035, 0.004, 0.38),
				Vector3(lip, 0.004, 0.95), Vector3(lip + 0.001, 0.003, 0.78),
				Vector3(lip + 0.001, 0.0018, 0.09), Vector3(lip - 0.001, 0.0018, 0.04),
				Vector3(lip - 0.001, 0.0, 0.04)])
	else:
		profile.append(Vector3(lip, radius - 0.013, 0.38))
	profile.append_array([Vector3(lip - 0.008, radius - 0.022, 0.095),
		Vector3(-0.11, radius - 0.022, 0.1)])
	_ring(st, axis, Vector3.ZERO, segments, profile)
	_ring(st, axis, Vector3.ZERO, segments >> 1, [
		Vector3(hub - 0.036, 0.063, 0.35), Vector3(hub, 0.063, 0.62),
		Vector3(hub + 0.005, 0.055, 0.21), Vector3(hub + 0.005, 0.027, 0.88),
		Vector3(hub + 0.008, 0.024, 0.09), Vector3(hub + 0.008, 0.0, 0.1)])
	for i: int in 5:
		var radial := Vector3.UP.rotated(axis, TAU * i / 5.0)
		var tangent := axis.cross(radial)
		if level == 0:
			_ring(st, axis, radial * 0.042, 6, [Vector3(hub, 0.009, 0.24),
				Vector3(hub + 0.011, 0.008, 1.0), Vector3(hub + 0.011, 0.0, 1.0)])
		for direction: float in [-1.0, 1.0]:
			var a := axis * (hub - 0.001) + radial * 0.052 + tangent * direction * 0.012
			var b := axis * (lip - 0.005) + radial * (radius - 0.024) + tangent * direction * 0.069
			var mid := a.lerp(b, 0.42) - axis * 0.012 - tangent * direction * 0.013
			if level == 0:
				_blade(st, axis, tangent, a, mid, 0.015, 0.013)
				_blade(st, axis, tangent, mid, b, 0.013, 0.009)
			else:
				_blade(st, axis, tangent, a, b, 0.016, 0.010)
	st.generate_normals()
	st.index()
	return st.commit_to_arrays()


## Axial offset, radius and linear brightness for each station.
static func _ring(st: SurfaceTool, axis: Vector3, center: Vector3, count: int, profile: Array) -> void:
	for j: int in count:
		var a := Vector3.UP.rotated(axis, TAU * j / count)
		var b := Vector3.UP.rotated(axis, TAU * (j + 1) / count)
		for k: int in range(1, profile.size()):
			var p: Vector3 = profile[k - 1]
			var q: Vector3 = profile[k]
			var start := center + axis * p.x
			var end := center + axis * q.x
			_quad(st, start + a * p.y, end + a * q.y, end + b * q.y, start + b * p.y, p.z)


static func _blade(st: SurfaceTool, axis: Vector3, tangent: Vector3, a: Vector3, b: Vector3, wa: float, wb: float) -> void:
	var ap := a + tangent * wa
	var an := a - tangent * wa
	var bp := b + tangent * wb
	var bn := b - tangent * wb
	var crest := axis * 0.004
	var depth := axis * 0.020
	_quad(st, ap, bp, b + crest, a + crest, 1.0)
	_quad(st, a + crest, b + crest, bn, an, 0.72)
	_quad(st, ap - depth, bp - depth, bp, ap, 0.26)
	_quad(st, an, bn, bn - depth, an - depth, 0.26)
	_quad(st, an - depth, bn - depth, bp - depth, ap - depth, 0.15)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, shade: float) -> void:
	st.set_color(Color(shade, shade, shade))
	for v: Vector3 in [a, b, d]:
		st.add_vertex(v)
	if b != c:
		for v: Vector3 in [b, c, d]:
			st.add_vertex(v)

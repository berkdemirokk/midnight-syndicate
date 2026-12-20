class_name KageroDetails
extends RefCounted
## Kagero (noctra_sable) front corner intakes and rear diffuser read as flat black cut shapes (R4-CAR-03). This adds slim satin
## slats across each intake and fins plus a lit lower lip on the diffuser, as one extra mesh per LOD0 and LOD1. Positions are
## measured on the shipped LOD0 trim (corner panel from (0.685, 2.002) to (0.846, 1.782) in x/z, y 0.30..0.48; diffuser
## x +-0.64, y 0.23..0.48, z -1.90..-2.08). Corner aprons continue the bumper around the exposed rear tyres.
## Vertex tint keeps dark vent recesses, satin fins and polished exhaust tips in the same draw at LOD0 and LOD1.

const NODE_NAME: String = "KageroDetails"
const SLAT_Y: Array[float] = [0.325, 0.365, 0.405, 0.445]
const FIN_X: Array[float] = [0.2, 0.3, 0.4, 0.5, 0.6]

static var _mesh: ArrayMesh = null
static var _mat: StandardMaterial3D = null


static func attach(car: Node) -> void:
	for lod_name: String in ["LOD0", "LOD1"]:
		var lod: Node3D = car.get_node_or_null(lod_name) as Node3D
		if lod == null or lod.get_node_or_null(NODE_NAME) != null:
			continue
		var mi := MeshInstance3D.new()
		mi.name = NODE_NAME
		mi.mesh = _build_mesh()
		mi.material_override = _material()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lod.add_child(mi)


static func _material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.resource_name = "KageroSlat"
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.metallic = 0.8
		_mat.roughness = 0.34
	return _mat


static func _build_mesh() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for side: float in [1.0, -1.0]:
		var t := Vector3(0.596 * side, 0.0, -0.803)  # along the corner panel
		var n := Vector3(0.803 * side, 0.0, 0.596)  # out of it
		var mid := Vector3(0.755 * side, 0.0, 1.9076)
		_intake(st, mid, t, n, side)
		st.set_color(Color(0.40, 0.42, 0.46))
		for y: float in SLAT_Y:
			var left := -0.102 - 0.25 * (y - 0.325)
			var right := 0.145
			var centre := mid + Vector3.UP * y + t * ((left + right) * 0.5) + n * 0.030
			_box(st, centre, t, Vector3.UP, n, Vector3((right - left) * 0.5, 0.005, 0.008))
	for side: float in [1.0, -1.0]:
		for x: float in FIN_X:
			_box(st, Vector3(x * side, 0.3275, -2.09), Vector3.RIGHT, Vector3.UP, Vector3.BACK, Vector3(0.004, 0.0925, 0.012))
	_box(st, Vector3(0.0, 0.232, -2.098), Vector3.RIGHT, Vector3.UP, Vector3.BACK, Vector3(0.62, 0.005, 0.012))
	for side: float in [-1.0, 1.0]:
		_rear_corner(st, side)
		_exhaust_lip(st, side)
	st.generate_normals()
	_mesh = st.commit()
	return _mesh


## Seat the four blades in one tapered intake. Its rolled edge returns into
## the curved bumper, hiding the gaps around the original recessed opening.
static func _intake(st: SurfaceTool, mid: Vector3, t: Vector3, n: Vector3, side: float) -> void:
	# Tangential offset, height and outward depth. The top corner wraps forward to meet the running light.
	var profile: Array[Vector3] = [
		Vector3(-0.149, 0.448, 0.026), Vector3(-0.144, 0.474, 0.026), Vector3(-0.113, 0.489, 0.026),
		Vector3(0.020, 0.489, 0.026), Vector3(0.071, 0.498, 0.071), Vector3(0.112, 0.501, 0.076),
		Vector3(0.148, 0.490, 0.078), Vector3(0.159, 0.462, 0.026),
		Vector3(0.159, 0.303, 0.026), Vector3(-0.097, 0.303, 0.026), Vector3(-0.119, 0.319, 0.026),
	]
	if side < 0.0:
		profile.reverse()
	var centre := mid + Vector3.UP * 0.458 + n * 0.026
	for i: int in profile.size():
		var p := profile[i]
		var q := profile[(i + 1) % profile.size()]
		var a := mid + t * p.x + Vector3.UP * p.y + n * p.z
		var b := mid + t * q.x + Vector3.UP * q.y + n * q.z
		var c := a + (a - centre) * 0.04 + n * 0.007
		var d := b + (b - centre) * 0.04 + n * 0.007
		st.set_color(Color(0.075, 0.080, 0.09))
		for v: Vector3 in [centre, a, b]:
			st.add_vertex(v)
		st.set_color(Color(0.22, 0.23, 0.25))
		for v: Vector3 in [a, c, d, a, d, b]:
			st.add_vertex(v)
		st.set_color(Color(0.12, 0.13, 0.14))
		for v: Vector3 in [c, c - n * 0.066, d - n * 0.066, c, d - n * 0.066, d]:
			st.add_vertex(v)


## Measured LOD0 lower bumper seam: y 0.525 at x 0.618, rising to 0.602 at x 0.95.
## Fold the outer wall forward, terminating behind the rear tyre (its aft edge is z -1.675).
static func _rear_corner(st: SurfaceTool, side: float) -> void:
	var sections := [
		[Vector3(0.594, 0.547, -2.064), Vector3(0.585, 0.229, -2.072)],
		[Vector3(0.700, 0.579, -2.050), Vector3(0.681, 0.249, -2.039)],
		[Vector3(0.826, 0.608, -2.013), Vector3(0.807, 0.278, -1.997)],
		[Vector3(0.894, 0.614, -1.957), Vector3(0.871, 0.293, -1.941)],
		[Vector3(0.940, 0.621, -1.844), Vector3(0.920, 0.303, -1.834)],
		[Vector3(0.965, 0.631, -1.742), Vector3(0.942, 0.294, -1.743)],
	]
	var mirror := Vector3(side, 1.0, 1.0)
	for i: int in sections.size() - 1:
		var a: Vector3 = sections[i][0] * mirror
		var b: Vector3 = sections[i][1] * mirror
		var c: Vector3 = sections[i + 1][1] * mirror
		var d: Vector3 = sections[i + 1][0] * mirror
		var along := (c - b).normalized()
		var out := Vector3.UP.cross(along).normalized() * side
		st.set_color(Color(0.19, 0.20, 0.225))
		# Wind both sides explicitly. The underside is visible in the low showroom orbit.
		for v: Vector3 in [a, b, c, a, c, d, c, b, a, d, c, a]:
			st.add_vertex(v)
		st.set_color(Color(0.45, 0.47, 0.50))
		_box(st, (b + c) * 0.5, along, Vector3.UP, out, Vector3(b.distance_to(c) * 0.5, 0.009, 0.014))
		if i == 1 or i == 2:
			for h: float in [0.42, 0.61, 0.80]:
				var l := b.lerp(a, h)
				var r := c.lerp(d, h)
				_box(st, (l + r) * 0.5 + out * 0.009, (r - l).normalized(), Vector3.UP, out,
						Vector3(l.distance_to(r) * 0.5, 0.007, 0.012))


## Flared satin steel sleeves follow the original twin outlets without capping their dark bores.
static func _exhaust_lip(st: SurfaceTool, side: float) -> void:
	const SEGMENTS := 24
	var centre := Vector3(0.076 * side, 0.366, -2.075)
	for i: int in SEGMENTS:
		var angle := TAU * i / SEGMENTS
		var radial := Vector3(cos(angle), sin(angle), 0)
		var next := radial.rotated(Vector3.BACK, TAU / SEGMENTS)
		var a := centre + radial * 0.050
		var b := centre + next * 0.050
		var c := centre + radial * 0.060 + Vector3.FORWARD * 0.030
		var d := centre + next * 0.060 + Vector3.FORWARD * 0.030
		var e := centre + radial * 0.046 + Vector3.FORWARD * 0.030
		var f := centre + next * 0.046 + Vector3.FORWARD * 0.030
		st.set_color(Color(0.45, 0.47, 0.51))
		for v: Vector3 in [a, b, c, c, b, d, a, e, b, b, e, f]:
			st.add_vertex(v)
		st.set_color(Color(0.85, 0.87, 0.90))
		for v: Vector3 in [c, d, e, e, d, f]:
			st.add_vertex(v)


## A box centred on c with half sizes h along the axes ax, ay, az (unit vectors).
static func _box(st: SurfaceTool, c: Vector3, ax: Vector3, ay: Vector3, az: Vector3, h: Vector3) -> void:
	var p: Array[Vector3] = []
	for i: int in 8:
		p.append(c + ax * h.x * (1.0 if i & 1 else -1.0) + ay * h.y * (1.0 if i & 2 else -1.0) + az * h.z * (1.0 if i & 4 else -1.0))
	# each quad: corner indices in a loop, wound so the face looks away from the centre whatever the axes' handedness
	for q: Array in [[0, 1, 3, 2], [4, 6, 7, 5], [0, 2, 6, 4], [1, 5, 7, 3], [0, 4, 5, 1], [2, 3, 7, 6]]:
		var mid: Vector3 = (p[q[0]] + p[q[2]]) * 0.5
		var flip: bool = (p[q[1]] - p[q[0]]).cross(p[q[2]] - p[q[0]]).dot(mid - c) > 0.0  # Godot: clockwise is the front
		for tri: Array in [[0, 1, 2], [0, 2, 3]]:
			for k: int in (tri if not flip else [tri[0], tri[2], tri[1]]):
				st.add_vertex(p[q[k]])

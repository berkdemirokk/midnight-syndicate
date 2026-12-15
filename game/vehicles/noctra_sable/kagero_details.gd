class_name KageroDetails
extends RefCounted
## Kagero (noctra_sable) front corner intakes and rear diffuser read as flat black cut shapes (R4-CAR-03). This adds slim satin
## slats across each intake and fins plus a lit lower lip on the diffuser, as one extra mesh per LOD0 and LOD1. Positions are
## measured on the shipped LOD0 trim (corner panel from (0.685, 2.002) to (0.846, 1.782) in x/z, y 0.30..0.48; diffuser
## x +-0.64, y 0.23..0.48, z -1.90..-2.08). LOD2 and LOD3 draw too far away to show them.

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
		_mat.albedo_color = Color(0.34, 0.35, 0.38)  # satin dark alloy: the garage lamps and the sun leave a lit edge on it
		_mat.metallic = 0.8
		_mat.roughness = 0.34
	return _mat


static func _build_mesh() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [1.0, -1.0]:
		var t := Vector3(0.596 * side, 0.0, -0.803)  # along the corner panel
		var n := Vector3(0.803 * side, 0.0, 0.596)  # out of it
		var mid := Vector3(0.755 * side, 0.0, 1.9076) + n * 0.014
		for y: float in SLAT_Y:
			_box(st, mid + Vector3(0.0, y, 0.0), t, Vector3.UP, n, Vector3(0.145, 0.007, 0.008))
	for side: float in [1.0, -1.0]:
		for x: float in FIN_X:
			_box(st, Vector3(x * side, 0.3275, -2.09), Vector3.RIGHT, Vector3.UP, Vector3.BACK, Vector3(0.004, 0.0925, 0.012))
	_box(st, Vector3(0.0, 0.232, -2.098), Vector3.RIGHT, Vector3.UP, Vector3.BACK, Vector3(0.62, 0.005, 0.012))
	st.generate_normals()
	_mesh = st.commit()
	return _mesh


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

class_name TaxiCab
extends RefCounted
## The yellow cab of Istanbul: the traffic sedan in cab yellow with a lit TAKSİ box on its roof. Every cab shares one sign
## mesh (box and letters in vertex colours) and one paint, so a cab costs one draw more than a plain traffic car.

const EVERY: int = 3  ## one traffic car in three
const PAINT: Color = Color(0.92, 0.71, 0.07)  ## 0.55 green read orange under the warm day sun
const SIGN_SIZE: Vector3 = Vector3(0.64, 0.17, 0.2)
const SIGN_LIGHT: Color = Color(1.0, 0.8, 0.28)
const LETTERS: Color = Color(0.02, 0.02, 0.02)
const LETTER_PROUD_M: float = 0.006  ## letters stand in front of the box face
const SIGN_END_M: float = 90.0
const ROOF_BOX_M: float = 0.35  ## the roof height is read this close to the middle of the cabin

static var _paint: StandardMaterial3D = null
static var _sign: ArrayMesh = null


static func is_cab(index: int) -> bool:
	return index % EVERY == 1


## Turns a built traffic sedan into a cab.
static func dress(car: TrafficCar) -> void:
	for mi: Node in car.find_children("paint", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = paint_material()
	var box := MeshInstance3D.new()
	box.name = "TaxiSign"
	box.mesh = sign_mesh()
	box.layers = TrafficCar.MIRROR_SKIP_BIT
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	box.position = roof_point()
	box.visibility_range_end = SIGN_END_M
	car.get_node("Visual").add_child(box)


static func paint_material() -> StandardMaterial3D:
	if _paint == null:
		_paint = TrafficModels.paint_material(0).duplicate() as StandardMaterial3D
		_paint.albedo_color = PAINT
		_paint.metallic = 0.0
	return _paint


## Top of the cabin roof of the traffic sedan, in the space of its Visual node (wheels on y = 0).
static func roof_point() -> Vector3:
	var lod: Dictionary = TrafficModels.lod(1, 0)
	var best := Vector3(0.0, -INF, 0.0)
	for key: String in ["paint", "body"]:
		var m: ArrayMesh = lod[key] as ArrayMesh
		for s: int in m.get_surface_count():
			for v: Vector3 in (m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				if absf(v.x) < ROOF_BOX_M and v.y > best.y:
					best = Vector3(0.0, v.y, v.z)
	best.y -= (lod["aabb"] as AABB).position.y
	return best


static func sign_mesh() -> ArrayMesh:
	if _sign != null:
		return _sign
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box := BoxMesh.new()
	box.size = SIGN_SIZE
	_add(st, box.get_mesh_arrays(), Transform3D(Basis.IDENTITY, Vector3(0.0, SIGN_SIZE.y * 0.5, 0.0)), SIGN_LIGHT)
	var text := TextMesh.new()
	text.text = "TAKSİ"
	text.font = MSTheme.font("display")  # Inter and Manrope have crossing outlines: TextMesh cannot fill them
	text.font_size = 32
	text.depth = 0.0
	var wide: float = text.get_aabb().size.x
	var k: float = SIGN_SIZE.x * 0.8 / maxf(wide, 0.001)
	for turn: float in [0.0, PI]:
		var face := Basis(Vector3.UP, turn)
		var at: Vector3 = face * Vector3(0.0, 0.0, SIGN_SIZE.z * 0.5 + LETTER_PROUD_M) + Vector3(0.0, SIGN_SIZE.y * 0.5, 0.0)
		_add(st, text.get_mesh_arrays(), Transform3D(face.scaled_local(Vector3.ONE * k), at), LETTERS)
	_sign = st.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	_sign.surface_set_material(0, mat)
	return _sign


static func _add(st: SurfaceTool, arrays: Array, xf: Transform3D, colour: Color) -> void:
	var pts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(pts.size()))
	for i: int in idx:
		st.set_color(colour)
		st.add_vertex(xf * pts[i])

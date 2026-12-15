class_name TrafficModels
extends RefCounted
## Shared meshes of the civilian traffic cars: the traffic sedan LODs (same GLBs as ParkedCars) and three CC BY 4.0 vans
## and cabs (LOD1 and LOD2 only). Each model is split per LOD into body (everything except paint and lamps), paint
## (one material per colour), head and tail lamp surfaces. Baked once per process and model, shared by every TrafficCar.

const CIVIC_RIM := preload("res://traffic/civic_rim.gdshader")
const HEAD_NAME: String = "M_LightFront"
const TAIL_NAME: String = "M_LightRear"
const LOD_COUNT: int = 3
## Head lamps at night: one additive surface per LOD holds the lit lens and a soft halo round it, so the
## whole light is the one draw the lamp always had. All traffic cars share one material; lights off hides the surface, and
## the lamp's silver reflector (part of "body") stays.
const HEAD_COLOUR: Color = Color(3.0, 2.8, 2.45)
const HALO_R_M: Array[float] = [0.36, 0.46, 0.66]  ## per LOD: a far lamp stays a visible point of light
const HALO_CORE: float = 0.14  ## share of the lens light in the middle of the halo
const HALO_SEGMENTS: int = 16
const HALO_RINGS: Array[Vector2] = [Vector2(0.0, 1.0), Vector2(0.15, 0.6), Vector2(0.3, 0.28), Vector2(0.5, 0.09), Vector2(0.75, 0.02), Vector2(1.0, 0.0)]  ## radius, light: steep core, wide skirt without a rim

## Pool order: index 0 is the traffic sedan (ParkedCars), the rest are the prepared traffic models by car id.
const DARK_PAINT_LUM: float = 0.16  ## paints darker than this get the night floor below
const DARK_PAINT_FLOOR_LUM: float = 0.16  ## ... a charcoal at least this bright (linear)
const DARK_PAINT_METALLIC: float = 0.2
const DARK_PAINT_RIM: float = 0.8
const MODEL_IDS: Array[String] = ["arden_civic", "traffic_cab", "traffic_van", "traffic_panel_van"]

static var _cache: Dictionary = {}  ## "model:lod" -> bake
static var _paints: Array[StandardMaterial3D] = []
static var _head_mat: StandardMaterial3D = null


## shortcut: only the traffic sedan is in the pool. The three CC BY traffic models are baked and recorded but fail the
## studio gate (boxy read, paint not tinted in evidence/screens/car_studio_traffic). upgrade: fix the bake, then return MODEL_IDS.size().
static func model_count() -> int:
	return 1


static func lod_path(model: int, index: int) -> String:
	if model == 0:
		return ParkedCars.LOD_PATHS[clampi(index, 0, LOD_COUNT - 1)]
	var id: String = MODEL_IDS[posmod(model, MODEL_IDS.size())]
	return "res://assets/vehicles/%s/%s_lod%d.glb" % [id, id, clampi(index, 0, LOD_COUNT - 1)]


## The cabs and vans ship without LOD0 (traffic draws LOD1 and LOD2 only): their first LOD is 1.
static func first_lod_of(model: int) -> int:
	return 0 if ResourceLoader.exists(lod_path(model, 0)) else 1


## {body, paint, head, tail: ArrayMesh, lens: PackedVector3Array (head lamp triangles), aabb: AABB} of the LOD (0 = most detail) of a model, model space, nose +Z.
static func lod(index: int, model: int = 0) -> Dictionary:
	var key: String = "%d:%d" % [model, clampi(index, 0, LOD_COUNT - 1)]
	if not _cache.has(key):
		_cache[key] = _bake(clampi(index, 0, LOD_COUNT - 1), model)
	return _cache[key]


## Shared clear-coat paint of colour slot i (ParkedCars.paint_colours order).
static func paint_material(i: int) -> StandardMaterial3D:
	if _paints.is_empty():
		for c: Color in ParkedCars.paint_colours():
			var mat := StandardMaterial3D.new()
			# Traffic gets no daylight albedo boost, but 0.72 white at metallic 0.7 blew out, 0.45 read as chrome: pull white and silver in.
			mat.albedo_color = Color(c.r * 0.6, c.g * 0.6, c.b * 0.6) if c.get_luminance() > 0.4 else c
			mat.metallic = 0.12 if c.get_luminance() > 0.4 else 0.7
			if c.get_luminance() < DARK_PAINT_LUM:
				# Black, navy and dark grey at metallic 0.7 had no diffuse and nothing to mirror at night: a cut-out with median
				# brightness 0 (R3-CAR-03). A charcoal floor, less metal and a rim sheen keep the doors, sills and wheel arches readable.
				var k: float = maxf(DARK_PAINT_FLOOR_LUM / maxf(c.get_luminance(), 0.001), 1.0)
				mat.albedo_color = Color(minf(c.r * k, 1.0), minf(c.g * k, 1.0), minf(c.b * k, 1.0))
				mat.metallic = DARK_PAINT_METALLIC
				mat.rim_enabled = true
				mat.rim = DARK_PAINT_RIM
				mat.rim_tint = 0.3
			mat.roughness = 0.3
			mat.clearcoat_enabled = true
			mat.clearcoat = 1.0
			mat.clearcoat_roughness = 0.05
			_paints.append(mat)
	return _paints[posmod(i, _paints.size())]


static func head_material() -> StandardMaterial3D:
	if _head_mat == null:
		_head_mat = StandardMaterial3D.new()
		_head_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_head_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_head_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_head_mat.vertex_color_use_as_albedo = true
		_head_mat.albedo_color = HEAD_COLOUR
		_head_mat.disable_fog = true  # fog on an additive quad adds the fog colour over its whole area
	return _head_mat


static func paint_count() -> int:
	return ParkedCars.paint_colours().size()


static func _bake(index: int, model: int) -> Dictionary:
	var root: Node3D = (load(lod_path(model, index)) as PackedScene).instantiate() as Node3D
	var meshes: Dictionary = {"body": ArrayMesh.new(), "paint": ArrayMesh.new(), "head": ArrayMesh.new(), "tail": ArrayMesh.new()}
	var box := AABB()
	var first: bool = true
	var lens := PackedVector3Array()
	for mi: MeshInstance3D in ParkedCars._mesh_instances(root):
		var rel: Transform3D = ParkedCars._rel_xf(mi, root)
		for s: int in mi.mesh.get_surface_count():
			var mat: Material = mi.get_active_material(s)
			var nm: String = mat.resource_name if mat != null else ""
			var arrs: Array = mi.mesh.surface_get_arrays(s)
			ParkedCars._xform_arrays(arrs, rel)
			for v: Vector3 in (arrs[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				box = AABB(v, Vector3.ZERO) if first else box.expand(v)
				first = false
			var key: String = "body"
			if nm == ParkedCars.PAINT_NAME:
				key = "paint"
			elif nm == HEAD_NAME:
				var pts: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
				if arrs[Mesh.ARRAY_INDEX] == null:
					lens.append_array(pts)
				else:
					for i: int in (arrs[Mesh.ARRAY_INDEX] as PackedInt32Array):
						lens.append(pts[i])
				continue
			elif nm == TAIL_NAME:
				key = "tail"
			var target: ArrayMesh = meshes[key]
			target.add_surface_from_arrays(mi.mesh.surface_get_primitive_type(s), arrs)
			if key == "body":
				# The sedan is a single mesh. Keep the reflector and four alloys in one draw.
				if model == 0 and index < 2 and nm == "M_Rim" and mat is StandardMaterial3D:
					var metal := mat as StandardMaterial3D
					var rotating := ShaderMaterial.new()
					rotating.shader = CIVIC_RIM
					rotating.set_shader_parameter("alloy", metal.albedo_color)
					rotating.set_shader_parameter("metallic", metal.metallic)
					rotating.set_shader_parameter("roughness", metal.roughness)
					mat = rotating
				target.surface_set_material(target.get_surface_count() - 1, mat)
	root.free()
	if not lens.is_empty():
		meshes["head"] = _head_mesh(lens, index)
	meshes["lens"] = lens
	meshes["aabb"] = box
	return meshes


## The lit surface: the lens triangles at full light, a halo fan in front of each lamp. Nose +Z.
static func _head_mesh(lens: PackedVector3Array, index: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in range(0, lens.size(), 3):
		_tri(st, [lens[i], lens[i + 1], lens[i + 2]], [1.0, 1.0, 1.0], Vector3.BACK)
	for side: float in [-1.0, 1.0]:
		var c := Vector3.ZERO
		var n: int = 0
		var front: float = -INF
		for v: Vector3 in lens:
			if v.x * side > 0.0:
				c += v
				n += 1
				front = maxf(front, v.z)
		if n == 0:
			continue
		c = Vector3(c.x / n, c.y / n, front + 0.04)
		for k: int in HALO_SEGMENTS:
			var a: Vector3 = Vector3.RIGHT.rotated(Vector3.BACK, TAU * k / HALO_SEGMENTS) * HALO_R_M[index]
			var b: Vector3 = Vector3.RIGHT.rotated(Vector3.BACK, TAU * (k + 1) / HALO_SEGMENTS) * HALO_R_M[index]
			for r: int in HALO_RINGS.size() - 1:
				var p: Vector2 = HALO_RINGS[r]
				var q: Vector2 = HALO_RINGS[r + 1]
				_tri(st, [c + a * p.x, c + a * q.x, c + b * q.x], [p.y * HALO_CORE, q.y * HALO_CORE, q.y * HALO_CORE], Vector3.BACK)
				if r > 0:
					_tri(st, [c + a * p.x, c + b * q.x, c + b * p.x], [p.y * HALO_CORE, q.y * HALO_CORE, p.y * HALO_CORE], Vector3.BACK)
	return st.commit()


## One triangle turned to face `facing`; light is the brightness at each corner.
static func _tri(st: SurfaceTool, p: Array[Vector3], light: Array[float], facing: Vector3) -> void:
	var order: Array[int] = [0, 1, 2]
	if (p[2] - p[0]).cross(p[1] - p[0]).dot(facing) < 0.0:
		order = [0, 2, 1]
	for i: int in order:
		st.set_color(Color(light[i], light[i], light[i]))
		st.add_vertex(p[i])

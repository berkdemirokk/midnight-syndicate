class_name ParkedCars
extends RefCounted
## Shared meshes for the parked cars of city 01, baked from the traffic sedan traffic sedan (LOD0-2) in model space.
## "body" holds every non-paint surface (the light of the head lamps left out: a parked car shows the
## dark housing and the reflector, which are M_Trim and M_Rim), "paint" holds the M_Paint surfaces so one
## MultiMesh per colour can colour them with a material override. Placement is done by CityBuilder.

const LOD_PATHS: PackedStringArray = [
	"res://assets/vehicles/arden_civic/arden_civic_lod0.glb",
	"res://assets/vehicles/arden_civic/arden_civic_lod1.glb",
	"res://assets/vehicles/arden_civic/arden_civic_lod2.glb",
]
const PAINT_NAME: String = "M_Paint"
const HEADLIGHT_NAME: String = "M_LightFront"  ## parked cars have their headlights off


## Muted night paints, one MultiMesh each. Order matches paint_names(). Traffic cars use these.
static func paint_colours() -> Array[Color]:
	# dark_grey, navy and maroon lifted (R4-CAR-07): parked paint is metallic 0.7 and at night mirrors the black street, panel lines were lost. Traffic floors these at 0.16 anyway.
	return [Color(0.12, 0.125, 0.14), Color(0.05, 0.08, 0.19), Color(0.30, 0.05, 0.07),
		Color(0.72, 0.73, 0.75), Color(0.45, 0.47, 0.50), Color(0.015, 0.015, 0.02)]


## Parked cars: as paint_colours, but white and silver are darker. TimeOfDay multiplies parked paint by 2.2 in daylight,
## which clipped 0.72 white and 0.45 silver to flat white (bogaz_day). shortcut: the day boost belongs in TimeOfDay
## (parked_albedo, time_of_day.gd); upgrade to that when it is tuned, then return paint_colours().
static func parked_paint_colours() -> Array[Color]:
	var out: Array[Color] = paint_colours()
	out[paint_names().find("white")] = Color(0.30, 0.30, 0.31)
	out[paint_names().find("silver")] = Color(0.26, 0.27, 0.29)
	return out


static func paint_names() -> PackedStringArray:
	return PackedStringArray(["dark_grey", "navy", "maroon", "white", "silver", "black"])


## True when the Low preset is active (Settings autoload; false when it is absent, e.g. a bare test run).
static func _low_preset() -> bool:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null or not tree.root.has_node("Settings"):
		return false
	return str(tree.root.get_node("Settings").call("get_preset_id")) == "low"


## Low only: the mesh LOD a parked-car slot really bakes.
## slot 0 (to 14 m on Low) uses the LOD1 mesh: 2.5k instead of 7.0k triangles a car.
## slot 1 (14-40 m) uses LOD2: 759 triangles, saving ~1.7k per car vs LOD1; at 14-40 m the
## lower detail is within the Low preset's accepted profile.
const LOW_LOD_SOURCE: Array[int] = [1, 2, 2]


## Returns {body: ArrayMesh, paint: ArrayMesh, aabb: AABB} with the model's own origin and orientation.
## low: -1 reads the active preset, 0 forces High/Medium, 1 forces Low. On Low, slot 0 bakes the LOD1 mesh (parked cars
## are drawn at LOD0 only within 14 m, and the 4 px race mesh LOD threshold already keeps LOD1 detail there) and the
## opaque body surfaces of slots 1 and 2 are merged into one draw (tyre, trim, rim, rear light: vertex colour).
static func bake(lod: int = 2, low: int = -1) -> Dictionary:
	var is_low: bool = _low_preset() if low < 0 else low == 1
	var slot: int = clampi(lod, 0, LOD_PATHS.size() - 1)
	var src: int = LOW_LOD_SOURCE[slot] if is_low else slot
	var merge: bool = is_low and slot >= 1
	var root: Node3D = (load(LOD_PATHS[src]) as PackedScene).instantiate() as Node3D
	var body := ArrayMesh.new()
	var paint := ArrayMesh.new()
	var box := AABB()
	var first: bool = true
	var m_verts := PackedVector3Array()
	var m_norms := PackedVector3Array()
	var m_cols := PackedColorArray()
	var m_idx := PackedInt32Array()
	var m_mat: BaseMaterial3D = null
	for mi: MeshInstance3D in _mesh_instances(root):
		var rel: Transform3D = _rel_xf(mi, root)
		var mesh: Mesh = mi.mesh
		for s: int in mesh.get_surface_count():
			var mat: Material = mi.get_active_material(s)
			var nm: String = mat.resource_name if mat != null else ""
			if nm == HEADLIGHT_NAME:
				continue
			var arrs: Array = mesh.surface_get_arrays(s)
			_xform_arrays(arrs, rel)
			var verts: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
			for v: Vector3 in verts:
				box = AABB(v, Vector3.ZERO) if first else box.expand(v)
				first = false
			var is_paint: bool = nm == PAINT_NAME
			if merge and not is_paint and arrs[Mesh.ARRAY_NORMAL] != null and _mergeable(mat, mesh.surface_get_primitive_type(s)):
				var base: int = m_verts.size()
				m_verts.append_array(verts)
				m_norms.append_array(arrs[Mesh.ARRAY_NORMAL] as PackedVector3Array)
				var col: Color = (mat as BaseMaterial3D).albedo_color
				var cols := PackedColorArray()
				cols.resize(verts.size())
				cols.fill(col)
				m_cols.append_array(cols)
				var idx: PackedInt32Array = arrs[Mesh.ARRAY_INDEX] if arrs[Mesh.ARRAY_INDEX] != null else _seq(verts.size())
				for i: int in idx:
					m_idx.append(base + i)
				if m_mat == null or nm == "M_Tire":
					m_mat = mat as BaseMaterial3D
				continue
			var target: ArrayMesh = paint if is_paint else body
			target.add_surface_from_arrays(mesh.surface_get_primitive_type(s), arrs)
			if not is_paint:
				target.surface_set_material(target.get_surface_count() - 1, mat)
	if not m_idx.is_empty():
		var marr: Array = []
		marr.resize(Mesh.ARRAY_MAX)
		marr[Mesh.ARRAY_VERTEX] = m_verts
		marr[Mesh.ARRAY_NORMAL] = m_norms
		marr[Mesh.ARRAY_COLOR] = m_cols
		marr[Mesh.ARRAY_INDEX] = m_idx
		body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, marr)
		var vm: BaseMaterial3D = m_mat.duplicate() as BaseMaterial3D
		vm.resource_name = "M_ParkedMerged"
		vm.albedo_color = Color.WHITE
		vm.vertex_color_use_as_albedo = true
		vm.vertex_color_is_srgb = true
		body.surface_set_material(body.get_surface_count() - 1, vm)
	root.free()
	return {"body": body, "paint": paint, "aabb": box}


## An opaque, untextured, un-emissive BaseMaterial3D can be folded into the vertex-coloured merged surface.
static func _mergeable(mat: Material, prim: int) -> bool:
	if not (mat is BaseMaterial3D) or prim != Mesh.PRIMITIVE_TRIANGLES:
		return false
	var b: BaseMaterial3D = mat as BaseMaterial3D
	return b.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and b.albedo_texture == null \
		and b.normal_texture == null and not b.emission_enabled and b.albedo_color.a >= 0.999


static func _seq(n: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(n)
	for i: int in n:
		out[i] = i
	return out


static func _mesh_instances(n: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		out.append(n)
	for c: Node in n.get_children():
		out.append_array(_mesh_instances(c))
	return out


static func _rel_xf(n: Node, root: Node) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var cur: Node = n
	while cur != root and cur is Node3D:
		xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf


## Bakes a surface's vertices, normals and tangents with rel. Normals use the inverse transpose.
static func _xform_arrays(arrs: Array, rel: Transform3D) -> void:
	var b: Basis = rel.basis
	var nb: Basis = b.inverse().transposed()
	var verts: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
	for i: int in verts.size():
		verts[i] = rel * verts[i]
	arrs[Mesh.ARRAY_VERTEX] = verts
	if arrs[Mesh.ARRAY_NORMAL] != null:
		var norms: PackedVector3Array = arrs[Mesh.ARRAY_NORMAL]
		for i: int in norms.size():
			norms[i] = (nb * norms[i]).normalized()
		arrs[Mesh.ARRAY_NORMAL] = norms
	if arrs[Mesh.ARRAY_TANGENT] != null:
		var tan: PackedFloat32Array = arrs[Mesh.ARRAY_TANGENT]
		for i: int in tan.size() / 4:
			var d: Vector3 = (b * Vector3(tan[4 * i], tan[4 * i + 1], tan[4 * i + 2])).normalized()
			tan[4 * i] = d.x
			tan[4 * i + 1] = d.y
			tan[4 * i + 2] = d.z
		arrs[Mesh.ARRAY_TANGENT] = tan

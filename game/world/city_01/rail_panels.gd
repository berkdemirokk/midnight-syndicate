class_name RailPanels
extends RefCounted
## LOD1 balcony railings with balusters (rail_panel.gdshader) instead of the kit's solid panels.
## The modular Istanbul kit draws, at LOD1, each railing as one iron box 0.75-1.15 m tall (iron_balcony / open_balcony
## with detail off). mesh_for() copies a LOD1 mesh and tags the vertical faces of those boxes in their UVs; material_for()
## gives the matching cut-out material. Same surfaces, same index buffers and the importer's LOD index lists: no new draw
## call, no new triangle.

const SHADER: String = "res://shaders/rail_panel.gdshader"
const MATS: PackedStringArray = ["M_Iron_Black", "M_Metal_Painted"]
const MIN_H: float = 0.75
const MAX_H: float = 1.15
const MIN_W: float = 0.5

static var _materials: Dictionary = {}


## {"mesh": copy with tagged UVs, "surfaces": indices of the surfaces that got panels}. Without panels "surfaces" is empty
## and "mesh" is the source mesh.
static func mesh_for(src: Mesh) -> Dictionary:
	var am: ArrayMesh = src as ArrayMesh
	if am == null:
		return {"mesh": src, "surfaces": []}
	var hits: Array[int] = []
	var tagged: Dictionary = {}
	for s: int in am.get_surface_count():
		var m: Material = am.surface_get_material(s)
		if m != null and MATS.has(m.resource_name) and am.surface_get_primitive_type(s) == Mesh.PRIMITIVE_TRIANGLES:
			var arr: Array = am.surface_get_arrays(s)
			if tag(arr) > 0:
				tagged[s] = arr
				hits.append(s)
	if hits.is_empty():
		return {"mesh": src, "surfaces": []}
	var out := ArrayMesh.new()
	out.resource_name = am.resource_name
	for s: int in am.get_surface_count():
		var arr: Array = tagged[s] if tagged.has(s) else am.surface_get_arrays(s)
		out.add_surface_from_arrays(am.surface_get_primitive_type(s), arr, [], _lods(am, s))
		out.surface_set_material(s, am.surface_get_material(s))
		out.surface_set_name(s, am.surface_get_name(s))
	out.shadow_mesh = am.shadow_mesh
	return {"mesh": out, "surfaces": hits}


## Tags the railing panels of one triangle surface in place. Returns the number of tagged faces.
## A face = the triangles joined by shared vertices; a panel face is vertical (flat across one horizontal axis),
## MIN_H..MAX_H tall and at least MIN_W wide.
static func tag(arr: Array) -> int:
	var pos: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	if pos.is_empty() or uv.size() != pos.size() or idx.is_empty():
		return 0
	var parent := PackedInt32Array()
	parent.resize(pos.size())
	for i: int in pos.size():
		parent[i] = i
	for t: int in range(0, idx.size(), 3):
		var a: int = _root(parent, idx[t])
		parent[_root(parent, idx[t + 1])] = a
		parent[_root(parent, idx[t + 2])] = a
	var groups: Dictionary = {}
	for i: int in pos.size():
		var r: int = _root(parent, i)
		if not groups.has(r):
			groups[r] = []
		(groups[r] as Array).append(i)
	var n: int = 0
	for r: int in groups:
		var vs: Array = groups[r]
		var box := AABB(pos[vs[0]], Vector3.ZERO)
		for i: int in vs:
			box = box.expand(pos[i])
		var h: float = box.size.y
		var w: float = maxf(box.size.x, box.size.z)
		if h < MIN_H or h > MAX_H or w < MIN_W or minf(box.size.x, box.size.z) > 0.02:
			continue
		var along: Vector3 = Vector3(1, 0, 0) if box.size.x >= box.size.z else Vector3(0, 0, 1)
		for i: int in vs:
			uv[i] = Vector2(pos[i].dot(along), 100.0 + (pos[i].y - box.position.y) / h)
		n += 1
	arr[Mesh.ARRAY_TEX_UV] = uv
	return n


static func clear_cache() -> void:
	_materials.clear()


## Cut-out copy of a library rail material (colour, roughness, metallic, vertex AO kept). One per source material.
static func material_for(base: Material) -> Material:
	var key: String = "%s|%d" % [base.resource_name, base.get_instance_id()]  # a track look is its own instance
	if not _materials.has(key):
		var sm := ShaderMaterial.new()
		sm.resource_name = key + "_RailCut"
		sm.shader = load(SHADER) as Shader
		var std: BaseMaterial3D = base as BaseMaterial3D
		if std != null:
			sm.set_shader_parameter("albedo", Vector3(std.albedo_color.r, std.albedo_color.g, std.albedo_color.b))
			sm.set_shader_parameter("roughness", std.roughness)
			sm.set_shader_parameter("metallic", std.metallic)
			sm.set_shader_parameter("ao_strength", 1.0 if std.vertex_color_use_as_albedo else 0.0)
		_materials[key] = sm
	return _materials[key]


static func _root(parent: PackedInt32Array, i: int) -> int:
	while parent[i] != i:
		parent[i] = parent[parent[i]]
		i = parent[i]
	return i


## The importer's LOD index lists of one surface, in the form add_surface_from_arrays takes ({edge length: indices}).
static func _lods(am: ArrayMesh, s: int) -> Dictionary:
	var out: Dictionary = {}
	var d: Dictionary = RenderingServer.mesh_get_surface(am.get_rid(), s)
	var wide: bool = int(d.get("vertex_count", 0)) > 65535
	for l: Variant in d.get("lods", []):
		var data: PackedByteArray = (l as Dictionary)["index_data"]
		var ids := PackedInt32Array()
		if wide:
			ids = data.to_int32_array()
		else:
			ids.resize(data.size() / 2)
			for k: int in ids.size():
				ids[k] = data.decode_u16(k * 2)
		out[float((l as Dictionary)["edge_length"])] = ids
	return out

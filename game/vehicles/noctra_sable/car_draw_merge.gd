class_name CarDrawMerge
extends RefCounted
## Load-time merge of static LOD0 parts that share a material, so they cost one draw instead of two: the underbody
## goes into the trim mesh (same M_Trim material object). The underbody node stays in the tree, hidden; the trim
## mesh is a cached copy shared by every car of the same scene. Paint is untouched (M_Paint never merges).

static var _cache: Dictionary = {}
## Keys hold mesh instance ids and pin their sources; a new race reloads the models, so old entries never hit again.
## Unbounded, that leaked about 7 MB per race with 6 cars (devtools/scenarios/leak_probe.gd).
const CACHE_MAX: int = 96  ## about 24 entries per race: a few races of slack, then the oldest generation goes
const MERGED_LOD_LEVELS: int = 4  ## mesh LOD levels a merged surface keeps (merged_lods)


## Merges `from_name` into `into_name` under lod0. False (and nothing changed) when either is missing or not a plain triangle ArrayMesh.
static func merge_into(lod0: Node3D, into_name: String, from_name: String) -> bool:
	var into: MeshInstance3D = lod0.find_child(into_name, true, false) as MeshInstance3D
	var from: MeshInstance3D = lod0.find_child(from_name, true, false) as MeshInstance3D
	if into == null or from == null or not _plain(into) or not _plain(from) or into.get_parent() != from.get_parent():
		return false
	var rel: Transform3D = into.transform.affine_inverse() * from.transform
	var groups: Dictionary = {}  ## material object id -> {material, items: Array of [mi, surface]}
	var key_parts: PackedStringArray = []
	for mi: MeshInstance3D in [into, from]:
		for s: int in mi.mesh.get_surface_count():
			var mat: Material = mi.get_active_material(s)
			var id: int = mat.get_instance_id()
			if not groups.has(id):
				groups[id] = {"material": mat, "items": []}
			(groups[id]["items"] as Array).append([mi, s])
			key_parts.append("%d:%d:%d" % [mi.mesh.get_instance_id(), s, id])
	var key: String = "%s|%s" % [";".join(key_parts), var_to_str(rel)]
	var group_list: Array = groups.values()
	var merged: ArrayMesh
	if _cache.has(key):
		merged = _cache[key]["mesh"]
	else:
		merged = ArrayMesh.new()
		for g: Dictionary in group_list:
			var lods: Dictionary = {}
			var arrays: Array = _merge(g["items"], into, rel, lods)
			if arrays.is_empty():
				return false
			merged.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods)
		if _cache.size() >= CACHE_MAX:
			_cache.clear()  # live cars keep their own references
		_cache[key] = {"mesh": merged, "pin": [into.mesh, from.mesh]}  # pin: the source ids must not be reused
	into.mesh = merged
	for si: int in group_list.size():
		into.set_surface_override_material(si, group_list[si]["material"] as Material)
	from.visible = false
	return true


static func _plain(mi: MeshInstance3D) -> bool:
	var am: ArrayMesh = mi.mesh as ArrayMesh
	if am == null:
		return false
	for s: int in am.get_surface_count():
		var f: int = am.surface_get_format(s)
		if am.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES or mi.get_active_material(s) == null:
			return false
		if f & (Mesh.ARRAY_FORMAT_CUSTOM0 | Mesh.ARRAY_FORMAT_CUSTOM1 | Mesh.ARRAY_FORMAT_CUSTOM2 | Mesh.ARRAY_FORMAT_CUSTOM3 | Mesh.ARRAY_FORMAT_BONES) != 0:
			return false
	return true


## Arrays of one merged surface; the `from` node's vertices are moved into the `into` node's space. Empty when the
## items disagree on which vertex arrays they carry. lods_out receives the parts' mesh LODs (merged_lods).
static func _merge(items: Array, into: MeshInstance3D, rel: Transform3D, lods_out: Dictionary) -> Array:
	var layout: int = -1
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var colours := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var index := PackedInt32Array()
	var parts: Array = []
	var basis: Basis = rel.basis
	var normal_basis: Basis = basis.inverse().transposed()
	for e: Array in items:
		var mi: MeshInstance3D = e[0]
		var am: ArrayMesh = mi.mesh as ArrayMesh
		var f: int = am.surface_get_format(e[1]) & (Mesh.ARRAY_FORMAT_NORMAL | Mesh.ARRAY_FORMAT_TANGENT | Mesh.ARRAY_FORMAT_COLOR | Mesh.ARRAY_FORMAT_TEX_UV | Mesh.ARRAY_FORMAT_TEX_UV2)
		if layout >= 0 and f != layout:
			return []
		layout = f
		var moved: bool = mi != into
		var arr: Array = am.surface_get_arrays(e[1])
		var base: int = verts.size()
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		if moved:
			for i: int in v.size():
				v[i] = rel * v[i]
		verts.append_array(v)
		if arr[Mesh.ARRAY_NORMAL] != null:
			var nm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			if moved:
				for i: int in nm.size():
					nm[i] = (normal_basis * nm[i]).normalized()
			normals.append_array(nm)
		if arr[Mesh.ARRAY_TANGENT] != null:
			var tg: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT]
			if moved:
				for i: int in range(0, tg.size(), 4):
					var t: Vector3 = (basis * Vector3(tg[i], tg[i + 1], tg[i + 2])).normalized()
					tg[i] = t.x
					tg[i + 1] = t.y
					tg[i + 2] = t.z
			tangents.append_array(tg)
		if arr[Mesh.ARRAY_COLOR] != null:
			colours.append_array(arr[Mesh.ARRAY_COLOR])
		if arr[Mesh.ARRAY_TEX_UV] != null:
			uv.append_array(arr[Mesh.ARRAY_TEX_UV])
		if arr[Mesh.ARRAY_TEX_UV2] != null:
			uv2.append_array(arr[Mesh.ARRAY_TEX_UV2])
		var idx: PackedInt32Array
		if arr[Mesh.ARRAY_INDEX] != null:
			idx = arr[Mesh.ARRAY_INDEX]
		else:
			idx.resize(v.size())
			for i: int in v.size():
				idx[i] = i
		parts.append([base, idx, surface_lods(am, e[1]) if arr[Mesh.ARRAY_INDEX] != null else []])
		var at: int = index.size()
		index.append_array(idx)
		for k: int in idx.size():
			index[at + k] += base
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = verts
	if not normals.is_empty():
		out[Mesh.ARRAY_NORMAL] = normals
	if not tangents.is_empty():
		out[Mesh.ARRAY_TANGENT] = tangents
	if not colours.is_empty():
		out[Mesh.ARRAY_COLOR] = colours
	if not uv.is_empty():
		out[Mesh.ARRAY_TEX_UV] = uv
	if not uv2.is_empty():
		out[Mesh.ARRAY_TEX_UV2] = uv2
	out[Mesh.ARRAY_INDEX] = index
	lods_out.merge(merged_lods(parts))
	return out


## The importer's mesh LODs of one surface as [[edge_length, PackedInt32Array], ...], finest first; empty without LODs.
## ArrayMesh has no getter for them, the RenderingServer surface data does.
static func surface_lods(am: ArrayMesh, s: int) -> Array:
	var d: Dictionary = RenderingServer.mesh_get_surface(am.get_rid(), s)
	var out: Array = []
	var count: int = int(d.get("index_count", 0))
	if count == 0:
		return out
	var wide: bool = (d["index_data"] as PackedByteArray).size() / count == 4  # 16-bit indices unless the surface needs 32
	for l: Dictionary in d.get("lods", []):
		var b: PackedByteArray = l["index_data"]
		var idx := PackedInt32Array()
		if wide:
			idx = b.to_int32_array()
		else:
			idx.resize(b.size() / 2)
			for k: int in idx.size():
				idx[k] = b.decode_u16(k * 2)
		out.append([float(l["edge_length"]), idx])
	return out


## LOD dictionary (edge length -> indices) for a surface concatenated from parts, so a merged mesh keeps the mesh LODs
## of its parts (without them every merged part drew its full mesh at any distance). parts: [[vertex base, full indices,
## surface_lods()], ...]. One merged level per distinct part edge length E: every part takes its coarsest level whose
## own edge length is at most E (its full mesh when none is), so no part ever shows coarser than its own LODs allow.
static func merged_lods(parts: Array) -> Dictionary:
	var edges: Array[float] = []
	for p: Array in parts:
		for lv: Array in p[2]:
			if not edges.has(float(lv[0])):
				edges.append(float(lv[0]))
	edges.sort()
	var keys: Array[float] = []  # at most MERGED_LOD_LEVELS spread over the edges: each level is a full index copy (memory)
	for i: int in mini(edges.size(), MERGED_LOD_LEVELS):
		var e: float = edges[i * (edges.size() - 1) / maxi(MERGED_LOD_LEVELS - 1, 1)] if edges.size() > MERGED_LOD_LEVELS else edges[i]
		if not keys.has(e):
			keys.append(e)
	var out: Dictionary = {}
	for e: float in keys:
		var index := PackedInt32Array()
		for p: Array in parts:
			var idx: PackedInt32Array = p[1]
			for lv: Array in p[2]:
				if float(lv[0]) <= e:
					idx = lv[1]
			var at: int = index.size()
			index.append_array(idx)
			for j: int in idx.size():
				index[at + j] += int(p[0])
		out[e] = index
	return out


## Folds a plain plate quad (own M_Plate material, no vertex colours) into the trim mesh as white trim: one surface
## and two draws less. The plate node keeps its mesh and material (the badge decals find the plate through it) and is
## hidden; the number and the maker emblem are decals, so the quad only carries the white base. False when the layouts differ.
static func merge_plate(lod: Node3D, into_name: String, plate_name: String) -> bool:
	var into: MeshInstance3D = lod.find_child(into_name, true, false) as MeshInstance3D
	var plate: MeshInstance3D = lod.find_child(plate_name, true, false) as MeshInstance3D
	if into == null or plate == null or not _plain(into) or not _plain(plate) or into.get_parent() != plate.get_parent() or plate.mesh.get_surface_count() != 1 or into.mesh.get_surface_count() != 1:
		return false
	var am: ArrayMesh = plate.mesh as ArrayMesh
	var arr: Array = am.surface_get_arrays(0)
	arr[Mesh.ARRAY_TEX_UV] = null  # the trim mesh carries no UVs: the layouts must match (decals do not need them)
	var cols := PackedColorArray()
	cols.resize((arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	var base := into.get_active_material(0) as StandardMaterial3D
	var k: float = base.albedo_color.srgb_to_linear().g if base != null else 1.0
	cols.fill(Color.WHITE * (1.0 / maxf(k, 1.0)))  # white whatever the trim's own factor is (CarMaterials.TRIM_LIFT made it glow)
	arr[Mesh.ARRAY_COLOR] = cols
	var tmp := MeshInstance3D.new()
	tmp.name = "PlateAsTrim"
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	tmp.mesh = m
	tmp.transform = plate.transform
	tmp.set_surface_override_material(0, into.get_active_material(0))
	plate.get_parent().add_child(tmp)
	var ok: bool = merge_into(lod, into_name, "PlateAsTrim")
	plate.get_parent().remove_child(tmp)
	tmp.free()
	if ok:
		plate.visible = false
		var pm: StandardMaterial3D = plate.get_active_material(0) as StandardMaterial3D
		if pm != null and pm.albedo_texture != null and lod.get_node_or_null("PlatePicture") == null:
			var box: AABB = plate.transform * am.get_aabb()  # the plate's number picture goes back on as a decal (the trim mesh has no UVs)
			var d := Decal.new()
			d.name = "PlatePicture"
			d.texture_albedo = pm.albedo_texture
			d.cull_mask = CarBadge.CAR_LAYERS
			d.size = Vector3(box.size.x, 0.2, box.size.y)
			d.position = box.get_center() + Vector3(0.0, 0.0, -0.05)
			d.basis = Basis(Vector3.RIGHT, -PI * 0.5) * Basis(Vector3.UP, PI)  # forward projection, picture upright
			d.distance_fade_enabled = true
			d.distance_fade_begin = CarBadge.FADE_BEGIN_M
			d.distance_fade_length = CarBadge.FADE_LEN_M
			plate.get_parent().add_child(d)
	return ok

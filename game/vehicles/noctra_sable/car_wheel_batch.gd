class_name CarWheelBatch
extends Node3D
## Draw-call batching of the LOD0 wheels and brakes. The wheel_* and brake_* MeshInstance3Ds stay in the scene and keep
## spinning and steering (CarVisual, get_wheel_nodes, tests); only their own drawing is switched off. A pose copy of
## them is drawn instead:
##  - rims, brake discs and calipers of all eight parts: ONE skinned mesh (one bone per part, one surface per material),
##  - frame-posed LOD0: individual tyre meshes follow the rims in the same frame, even on kerb strikes.
##  - other tyres: one MultiMesh per group of equal tyres (an opposite-side tyre is the leader turned 180 degrees about Y,
##    so no negative determinant and no flipped winding). Tyres stay out of the skinned mesh because their material
##    projects the tyre picture in the mesh's own space (triplanar), which skinning would move into car space.
## build() returns null and changes nothing when a part is not a plain triangle ArrayMesh (the car then draws as before).

const RIG_NAME: String = "wheel_rig"  ## the skinned mesh; listed in CarMaterials.SHADOW_CASTERS
const WHEEL_PREFIX: String = "wheel"
const TYRE_MATERIAL: String = "M_Tire"
const SIZE_TOLERANCE: float = 0.03  ## tyres of one group differ by at most this share of their largest size
const SCALE_TOLERANCE: float = 0.60  ## tyres of a different size (front and rear) share a group when every axis differs by less than this: the leader is scaled per axis
const CENTRE_TOLERANCE_M: float = 0.012
const RIG_MARGIN_M: float = 0.5  ## culling boxes extend this far around the parts' rest boxes (suspension travel, steering)
const PRIORITY: int = 100  ## after CarVisual has posed the parts this frame
const META_BATCHED: StringName = &"batched_by_wheel_batch"
const BATCH_NAME: String = "WheelBatch"

## Keys hold mesh instance ids and pin their sources; a new race reloads the models, so old entries never hit again.
## Unbounded, that leaked about 7 MB per race with 6 cars (devtools/scenarios/leak_probe.gd).
const CACHE_MAX: int = 96  ## about 24 entries per race: a few races of slack, then the oldest generation goes
static var _cache: Dictionary = {}  ## mesh data built once per source meshes (cars of one scene share them): key -> ArrayMesh or {mesh, aabb}

var _lod: CarLod
var _index: int = 0
var _bone_nodes: Array[Node3D] = []
var _rests: Array[Transform3D] = []  ## each part's authored pose in batch space: the skinned vertices are baked there, so the mesh bounds are the car's
var _skeleton: Skeleton3D
var _tyre_parts: Array[Array] = []  ## [wheel source, tyre draw] for frame-posed LOD0
var _tyre_groups: Array[Dictionary] = []  ## {mm: MultiMeshInstance3D, nodes: Array[Node3D], pre: Array[Transform3D], last: Array[Transform3D] written}
var _last_bones: Array[Transform3D] = []  ## the poses last written to the bones


## Release generated batches and their source mesh pins. Live wheels retain their own meshes.
static func clear_cache() -> void:
	_cache.clear()
	preload("res://vehicles/noctra_sable/kagero_rim.gd").clear_cache()


## Builds the batch under lod0 for the parts named in wheel_names and brake_names (present ones only). Null: unsupported meshes.
static func build(lod: CarLod, lod0: Node3D, lod_index: int, wheel_names: PackedStringArray, brake_names: PackedStringArray) -> CarWheelBatch:
	var parts: Array[MeshInstance3D] = []
	for nm: String in wheel_names + brake_names:
		var mi: MeshInstance3D = lod0.find_child(nm, true, false) as MeshInstance3D
		if mi != null and mi.mesh != null:
			parts.append(mi)
	if parts.size() < 2:
		return null
	for mi: MeshInstance3D in parts:
		if not _supported(mi):
			return null
	var batch := CarWheelBatch.new()
	batch.name = BATCH_NAME
	batch.process_priority = PRIORITY
	batch._lod = lod
	batch._index = lod_index
	lod0.add_child(batch)
	var rig_entries: Array[Array] = []  ## [part, surface, bone, rest, rotor bone or -1]
	var tyre_surfaces: Array[Array] = []  ## [part, surface]
	var bone_of: Dictionary = {}
	for mi: MeshInstance3D in parts:
		bone_of[String(mi.name)] = batch._bone_nodes.size()
		batch._bone_nodes.append(mi)
		batch._rests.append(batch.global_transform.affine_inverse() * mi.global_transform)
		for s: int in mi.mesh.get_surface_count():
			if mi.get_active_material(s).resource_name == TYRE_MATERIAL and String(mi.name).begins_with(WHEEL_PREFIX):
				tyre_surfaces.append([mi, s])
			else:
				var bone: int = bone_of[String(mi.name)]
				var rotor_bone: int = -1
				if mi.get_active_material(s).has_meta(CarMaterials.ROTOR_UV):
					# Wheels precede brakes in parts. Reuse the matching wheel pose, including steering.
					rotor_bone = bone_of.get("wheel_" + String(mi.name).trim_prefix("brake_"), -1)
				rig_entries.append([mi, s, bone, batch._rests[bone], rotor_bone])
	if not rig_entries.is_empty() and not batch._build_rig(rig_entries):
		batch.free()
		return null
	# CarVisual already interpolates the wheel. Another tick of MultiMesh interpolation
	# leaves the tyre crossing the spokes on sharp bumps. Keep the rim rig batched.
	if not lod.is_physics_interpolated() and lod_index == 0:
		for e: Array in tyre_surfaces:
			var source := e[0] as MeshInstance3D
			var tyre := MeshInstance3D.new()
			tyre.name = "tyre_" + source.name
			tyre.mesh = _tyre_of(source, e[1])["mesh"]
			tyre.material_override = source.get_active_material(e[1])
			tyre.layers = source.layers
			batch.add_child(tyre)
			batch._tyre_parts.append([source, tyre])
	else:
		batch._build_tyres(tyre_surfaces)
	batch._sync()  # valid poses and bounds from the first frame on
	for mi: MeshInstance3D in parts:
		mi.visible = false
		mi.set_meta(META_BATCHED, true)
	return batch


## Undoes build() on a duplicate of a batched scene that is not in the tree yet: batch nodes freed, parts drawn again.
static func unbatch(root: Node) -> void:
	for n: Node in root.find_children(BATCH_NAME, "Node3D", true, false):
		n.get_parent().remove_child(n)
		n.free()
	for n: Node in root.find_children("*", "MeshInstance3D", true, false):
		if n.has_meta(META_BATCHED):
			(n as MeshInstance3D).visible = true
			n.remove_meta(META_BATCHED)


func _process(_delta: float) -> void:
	if _lod == null or _lod.get_active_lod() != _index:  # null: a duplicate nobody unbatched
		return
	_sync_bones()


## Interpolated tyre instances are written on the physics tick only: with physics interpolation on, a MultiMesh written from
## _process feeds the interpolated instance buffer out of step ("MultiMesh interpolation is being triggered from
## outside physics process"), and a High night race segfaulted right after that warning (Taksim lane, 2026-12-08).
func _physics_process(_delta: float) -> void:
	if _lod == null or _lod.get_active_lod() != _index:
		return
	_sync_tyres()


## Copies the parts' current poses into the bones and the tyre instances. A pose that did not change is not written:
## a written transform marks the instance dirty, which redraws the light's cached shadow map (a parked car in the garage).
func _sync() -> void:
	_sync_bones()
	_sync_tyres()
	for g: Dictionary in _tyre_groups:  # first poses are a snap, not a move from the origin
		var mmi := g["mm"] as MultiMeshInstance3D
		mmi.reset_physics_interpolation()
		for k: int in mmi.multimesh.instance_count:
			mmi.multimesh.reset_instance_physics_interpolation(k)


func _sync_bones() -> void:
	var inv: Transform3D = global_transform.affine_inverse()
	for e: Array in _tyre_parts:
		(e[1] as MeshInstance3D).transform = inv * (e[0] as MeshInstance3D).global_transform
	for i: int in (_bone_nodes.size() if _skeleton != null else 0):
		var xf: Transform3D = inv * _bone_nodes[i].global_transform
		if i >= _last_bones.size():
			_last_bones.resize(i + 1)
		elif _last_bones[i] == xf:
			continue
		_last_bones[i] = xf
		_skeleton.set_bone_global_pose(i, xf)


func _sync_tyres() -> void:
	var inv: Transform3D = global_transform.affine_inverse()
	for gi: int in _tyre_groups.size():
		var g: Dictionary = _tyre_groups[gi]
		var mm: MultiMesh = (g["mm"] as MultiMeshInstance3D).multimesh
		var nodes: Array = g["nodes"]
		var pre: Array = g["pre"]
		var last: Array = g["last"]
		for k: int in nodes.size():
			var xf: Transform3D = inv * (nodes[k] as Node3D).global_transform * (pre[k] as Transform3D)
			if k < last.size() and last[k] == xf:
				continue
			if k >= last.size():
				last.resize(k + 1)
			last[k] = xf
			mm.set_instance_transform(k, xf)


static func _supported(mi: MeshInstance3D) -> bool:
	var am: ArrayMesh = mi.mesh as ArrayMesh
	if am == null or mi.skin != null:
		return false
	for s: int in am.get_surface_count():
		if am.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES or mi.get_active_material(s) == null:
			return false
	return true


# --- skinned rims, discs and calipers -------------------------------------------------------------------------------

func _build_rig(entries: Array[Array]) -> bool:
	# one surface per material object and vertex layout
	var groups: Dictionary = {}  ## key -> {material, items: Array}
	var key_parts: PackedStringArray = []
	for e: Array in entries:
		var mi: MeshInstance3D = e[0]
		var s: int = e[1]
		var mat: Material = mi.get_active_material(s)
		var layout: String = _layout(mi.mesh as ArrayMesh, s)
		if layout.is_empty():
			return false
		var key: String = "%d|%s" % [mat.get_instance_id(), layout]
		if not groups.has(key):
			groups[key] = {"material": mat, "items": []}
		(groups[key]["items"] as Array).append(e)
		key_parts.append("%d:%d:%d:%d:%s:%s" % [mi.mesh.get_instance_id(), s, e[2], e[4], key, var_to_str(e[3])])
	var cache_key: String = "rig|" + ";".join(key_parts)
	var group_list: Array = groups.values()
	var mesh: ArrayMesh
	if _cache.has(cache_key):
		mesh = _cache[cache_key]
	else:
		mesh = ArrayMesh.new()
		for g: Dictionary in group_list:
			var lods: Dictionary = {}
			var arrays: Array = _merge(g["items"], lods)
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods)
		if _cache.size() >= CACHE_MAX:
			_cache.clear()  # live cars keep their own references
		_cache[cache_key] = mesh
		_cache[cache_key + "|pin"] = entries.map(func(e: Array) -> Mesh: return (e[0] as MeshInstance3D).mesh)  ## keeps the source ids from being reused
	_skeleton = Skeleton3D.new()
	_skeleton.name = "Skeleton"
	add_child(_skeleton)
	var skin := Skin.new()
	var box := AABB()
	for i: int in _bone_nodes.size():
		var mi: MeshInstance3D = _bone_nodes[i] as MeshInstance3D
		_skeleton.add_bone(String(mi.name))
		skin.add_bind(i, _rests[i].affine_inverse())  # vertices are baked at the rest pose; the bone pose is the part's current pose
		var rest: AABB = _rests[i] * mi.mesh.get_aabb()
		box = rest if i == 0 else box.merge(rest)
	var rig := MeshInstance3D.new()
	rig.name = RIG_NAME
	rig.mesh = mesh
	rig.skin = skin
	rig.skeleton = NodePath("..")  # not the default in code-built nodes: without it the mesh is not skinned at all
	rig.custom_aabb = box.grow(RIG_MARGIN_M)
	_skeleton.add_child(rig)
	for si: int in group_list.size():
		rig.set_surface_override_material(si, group_list[si]["material"] as Material)
	var first: MeshInstance3D = _bone_nodes[0] as MeshInstance3D
	rig.layers = first.layers
	rig.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return true


## Vertex layout signature of a surface; empty when it carries data this merge does not handle.
static func _layout(am: ArrayMesh, s: int) -> String:
	var f: int = am.surface_get_format(s)
	var unsupported: int = Mesh.ARRAY_FORMAT_CUSTOM0 | Mesh.ARRAY_FORMAT_CUSTOM1 | Mesh.ARRAY_FORMAT_CUSTOM2 | Mesh.ARRAY_FORMAT_CUSTOM3 \
		| Mesh.ARRAY_FORMAT_BONES | Mesh.ARRAY_FORMAT_WEIGHTS
	if f & unsupported != 0:
		return ""
	return "%d" % (f & (Mesh.ARRAY_FORMAT_NORMAL | Mesh.ARRAY_FORMAT_TANGENT | Mesh.ARRAY_FORMAT_COLOR | Mesh.ARRAY_FORMAT_TEX_UV | Mesh.ARRAY_FORMAT_TEX_UV2))


## Arrays of one skinned surface: the items' triangles concatenated, every vertex bound fully to its part's bone.
## lods_out receives the parts' mesh LODs (CarDrawMerge.merged_lods).
static func _merge(items: Array, lods_out: Dictionary) -> Array:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var colours := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var index := PackedInt32Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var parts: Array = []
	for e: Array in items:
		var arr: Array = ((e[0] as MeshInstance3D).mesh as ArrayMesh).surface_get_arrays(e[1])
		var rest: Transform3D = e[3]
		var normal_basis: Basis = rest.basis.inverse().transposed()
		var base: int = verts.size()
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: int = v.size()
		for k: int in n:
			v[k] = rest * v[k]
		verts.append_array(v)
		if arr[Mesh.ARRAY_NORMAL] != null:
			var nm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			for k: int in n:
				nm[k] = (normal_basis * nm[k]).normalized()
			normals.append_array(nm)
		if arr[Mesh.ARRAY_TANGENT] != null:
			var tg: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT]
			for k: int in range(0, tg.size(), 4):
				var t: Vector3 = (rest.basis * Vector3(tg[k], tg[k + 1], tg[k + 2])).normalized()
				tg[k] = t.x
				tg[k + 1] = t.y
				tg[k + 2] = t.z
			tangents.append_array(tg)
		if arr[Mesh.ARRAY_COLOR] != null:
			colours.append_array(arr[Mesh.ARRAY_COLOR])
		if arr[Mesh.ARRAY_TEX_UV] != null:
			uv.append_array(arr[Mesh.ARRAY_TEX_UV])
		if arr[Mesh.ARRAY_TEX_UV2] != null:
			uv2.append_array(arr[Mesh.ARRAY_TEX_UV2])
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else _sequence(n)
		parts.append([base, idx, CarDrawMerge.surface_lods((e[0] as MeshInstance3D).mesh as ArrayMesh, e[1]) if arr[Mesh.ARRAY_INDEX] != null else []])
		var at: int = index.size()
		index.append_array(idx)
		for k: int in idx.size():
			index[at + k] += base
		var bone: int = e[2]
		var rotor_bone: int = e[4]
		var b0: int = bones.size()
		bones.resize(b0 + n * 4)
		weights.resize(b0 + n * 4)
		for k: int in n:
			# The enamel uses UV zero. The sweep turns with the rim in the same draw.
			bones[b0 + k * 4] = rotor_bone if rotor_bone >= 0 and uv[base + k].x > 0.01 else bone
			weights[b0 + k * 4] = 1.0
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
	out[Mesh.ARRAY_BONES] = bones
	out[Mesh.ARRAY_WEIGHTS] = weights
	lods_out.merge(CarDrawMerge.merged_lods(parts))
	return out


static func _sequence(n: int) -> PackedInt32Array:
	var seq := PackedInt32Array()
	seq.resize(n)
	for i: int in n:
		seq[i] = i
	return seq


# --- tyres in MultiMeshes ---------------------------------------------------------------------------------------------

func _build_tyres(surfaces: Array[Array]) -> void:
	var leaders: Array[Dictionary] = []  ## {part, surface, tyre: {mesh, aabb}, material, nodes, pre}
	for e: Array in surfaces:
		var mi: MeshInstance3D = e[0]
		var tyre: Dictionary = _tyre_of(mi, e[1])
		var mat: Material = mi.get_active_material(e[1])
		var placed: bool = false
		for g: Dictionary in leaders:
			var pre: Variant = _pre_for(g, mi, tyre, mat)
			if pre != null:
				(g["nodes"] as Array).append(mi)
				(g["pre"] as Array).append(pre)
				placed = true
				break
		if not placed:
			leaders.append({"part": mi, "tyre": tyre, "material": mat, "nodes": [mi], "pre": [Transform3D.IDENTITY]})
	for g: Dictionary in leaders:
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "tyres_%d" % _tyre_groups.size()
		mmi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.physics_interpolation_quality = MultiMesh.INTERP_QUALITY_HIGH  # the fast blend shrinks a tyre that turns 90 to 160 degrees a tick into its rim
		mm.mesh = g["tyre"]["mesh"]
		mm.instance_count = (g["nodes"] as Array).size()
		mmi.multimesh = mm
		mmi.material_override = g["material"] as Material
		mmi.layers = (g["part"] as MeshInstance3D).layers
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var box := AABB()
		for k: int in (g["nodes"] as Array).size():  # rest boxes of the tyres: a loose box lets a tyre into shadow passes it never touches
			var rest: AABB = (global_transform.affine_inverse() * ((g["nodes"] as Array)[k] as Node3D).global_transform) * (g["tyre"]["aabb"] as AABB)
			box = rest if k == 0 else box.merge(rest)
		mmi.custom_aabb = box.grow(RIG_MARGIN_M)
		add_child(mmi)
		_tyre_groups.append({"mm": mmi, "nodes": g["nodes"], "pre": g["pre"], "last": []})


## The tyre surface of a wheel as its own mesh (cached) with the bounds of its vertices.
static func _tyre_of(mi: MeshInstance3D, s: int) -> Dictionary:
	var key: String = "tyre|%d|%d" % [mi.mesh.get_instance_id(), s]
	if _cache.has(key):
		return _cache[key]
	var am: ArrayMesh = mi.mesh as ArrayMesh
	var arr: Array = am.surface_get_arrays(s)
	var mesh := ArrayMesh.new()
	var lods: Dictionary = CarDrawMerge.merged_lods([[0, arr[Mesh.ARRAY_INDEX], CarDrawMerge.surface_lods(am, s)]]) if arr[Mesh.ARRAY_INDEX] != null else {}
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], lods)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var lo: Vector3 = v[0]
	var hi: Vector3 = v[0]
	for p: Vector3 in v:
		lo = lo.min(p)
		hi = hi.max(p)
	var out: Dictionary = {"mesh": mesh, "aabb": AABB(lo, hi - lo), "src": am}  # src pins the source id
	if _cache.size() >= CACHE_MAX:
		_cache.clear()
	_cache[key] = out
	return out


## The mesh-space transform that lets the group's leader tyre stand in for this wheel's tyre: identity on the same
## side, a half turn about Y on the opposite side. Null when the tyres differ in material, size or position.
func _pre_for(group: Dictionary, mi: MeshInstance3D, tyre: Dictionary, mat: Material) -> Variant:
	var a: AABB = group["tyre"]["aabb"]
	var b: AABB = tyre["aabb"]
	var tol: float = SIZE_TOLERANCE * maxf(a.size.x, maxf(a.size.y, a.size.z))
	var exact: bool = _maxc((a.size - b.size).abs()) <= tol
	var ratio: Vector3 = Vector3.ONE
	if not exact:
		if minf(a.size.x, minf(a.size.y, a.size.z)) <= 0.0:
			return null
		ratio = Vector3(b.size.x / a.size.x, b.size.y / a.size.y, b.size.z / a.size.z)
		if _maxc((ratio - Vector3.ONE).abs()) > SCALE_TOLERANCE:
			return null
	if group["material"] != mat and not _same_tyre_look(group["material"] as Material, mat, ratio.y):
		return null
	var same_side: bool = signf(_side(group["part"] as MeshInstance3D)) == signf(_side(mi))
	var ca: Vector3 = a.get_center()
	var cb: Vector3 = b.get_center()
	var want: Vector3 = ca if same_side else Vector3(-ca.x, ca.y, -ca.z)
	if _maxc((want - cb).abs()) > CENTRE_TOLERANCE_M:
		return null
	var turn: Basis = Basis.IDENTITY if same_side else Basis(Vector3.UP, PI)
	if exact:
		return Transform3D(turn, Vector3.ZERO)
	var sc: Basis = Basis.from_scale(ratio)
	return Transform3D(sc * turn, cb - sc * want)  # the follower's own size: a scaled leader, same mesh and material


## Two tyre materials that differ only by the picture scale (CarMaterials scales it with the tyre diameter): the leader's
## material scaled by the follower's size ratio draws the same picture, so one MultiMesh serves both.
static func _same_tyre_look(a: Material, b: Material, size_ratio: float) -> bool:
	var ma: StandardMaterial3D = a as StandardMaterial3D
	var mb: StandardMaterial3D = b as StandardMaterial3D
	if ma == null or mb == null or ma.resource_name != TYRE_MATERIAL or mb.resource_name != TYRE_MATERIAL:
		return false
	if ma.albedo_texture != mb.albedo_texture or ma.normal_texture != mb.normal_texture or ma.uv1_triplanar != mb.uv1_triplanar \
			or ma.albedo_color != mb.albedo_color or not is_equal_approx(ma.roughness, mb.roughness) or not is_equal_approx(ma.metallic_specular, mb.metallic_specular):
		return false
	return absf(ma.uv1_scale.x / mb.uv1_scale.x - size_ratio) <= SIZE_TOLERANCE * size_ratio


static func _maxc(v: Vector3) -> float:
	return maxf(v.x, maxf(v.y, v.z))


func _side(mi: MeshInstance3D) -> float:
	return mi.transform.origin.x

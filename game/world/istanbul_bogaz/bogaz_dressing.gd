class_name BogazDressing
extends Node3D
## Street dressing of the Bogaz coast road, beside the carriageway and never on it. Land side: a cafe terrace with red
## canvas awnings, bistro sets, flower boxes and period lanterns on the pavement. Sea side: black bollards along the
## promenade kerb with chains hung between them (High only). Every piece is a MultiMesh of the Blender kit
## (assets_src/world/props_real/bogaz), so a chunk is one draw per surface. Placement reads the centreline JSON
## (arc length s, position, right vector, road width), as BogazWaterfront does. Scenery only, no colliders.

const CENTRE: String = "res://assets/world/istanbul_bogaz/istanbul_bogaz_centerline.json"
const PROPS: String = "res://assets/world/props_real/bogaz/"
const BOLLARD: String = "res://assets/world/kits/props/prop_bollard.glb"
const CAFE_RANGES: Array = [[150.0, 240.0], [370.0, 440.0]]  ## land side terraces, arc length s (m); land side has no waterfront houses (those are on the sea side)
const QUAY_RANGES: Array = [[120.0, 240.0], [360.0, 620.0]]  ## sea-side bollard runs, s (m)
const MOSQUE_KEEP_OUT: Array = [[246.0, 354.0], [386.0, 422.0], [626.0, 658.0]]  ## the mosque, its piers and the ferry piers
const AWNING_STEP_M: float = 16.0
const BOLLARD_STEP_M: float = 5.0
const LINK_STEP_M: float = 0.21
const CHAIN_SAG_M: float = 0.2
const CHAIN_H_M: float = 0.6  ## chain height above the kerb
const SEA_KERB_M: float = 0.9  ## bollard line beyond the half width (sea side)
const LAND_OFF_M: float = 0.5  ## awning root beyond the half width (land side)
const CHUNK: int = 8  ## terrace instances per MultiMesh node
const CHUNK_BOLLARD: int = 40
const CHUNK_LINK: int = 240  ## chain links per node (about 10 spans)
const LOD_END_M: float = 110.0
const LOD_END_LOW_M: float = 60.0
const LINK_COLOUR: Color = Color(0.05, 0.05, 0.055)

var stats: Dictionary = {}  ## counts for tests: nodes, instances per kind
var placed: Array[Transform3D] = []  ## every placed transform, for tests (a headless MultiMesh does not hand its transforms back)
var placed_s: PackedFloat32Array = PackedFloat32Array()  ## arc length s of each placed piece's origin (parallel to placed)
var placed_aabb: Array[AABB] = []  ## local mesh bounds per placed transform (parallel to placed): the footprint for tests
var _centre: Array = []  ## [{s, pos, right, tangent, width}]
var _spacing: float = 2.0
var _low: bool = false


func _ready() -> void:
	_low = Settings.get_preset_id() == "low"
	if not _load_centreline():
		push_warning("BogazDressing: no centreline, nothing placed")
		return
	_add_terrace()
	_add_quay()


func _load_centreline() -> bool:
	if not FileAccess.file_exists(CENTRE):
		return false
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(CENTRE))
	if not data is Dictionary or not (data as Dictionary).has("samples"):
		return false
	for sm: Variant in (data as Dictionary)["samples"]:
		var d: Dictionary = sm
		var p: Array = d["pos"]
		var r: Array = d["right"]
		var t: Array = d["tangent"]
		_centre.append({"s": float(d["offset_m"]), "pos": Vector3(p[0], p[1], p[2]),
			"right": Vector3(r[0], 0.0, r[2]).normalized(), "tangent": Vector3(t[0], 0.0, t[2]).normalized(),
			"width": float(d["width"])})
	_spacing = maxf(float(_centre[1]["s"]) - float(_centre[0]["s"]), 0.1)
	return _centre.size() > 10


## Sample at arc length s: nearest centreline sample (2 m spacing, enough for kerb-side placement).
func _at(s: float) -> Dictionary:
	return _centre[clampi(int(roundf(s / _spacing)), 0, _centre.size() - 1)]


## Frame at s, offset lat metres to the land side (positive) or sea side (negative), on the ground.
func _frame(s: float, lat: float) -> Transform3D:
	var c: Dictionary = _at(s)
	var right: Vector3 = c["right"]
	var tang: Vector3 = c["tangent"]
	return Transform3D(Basis(tang, Vector3.UP, right), (c["pos"] as Vector3) + right * lat)


func _in_ranges(s: float, ranges: Array) -> bool:
	for r: Array in ranges:
		if s >= float(r[0]) and s <= float(r[1]):
			return true
	return false


func _kept_out(s: float) -> bool:
	return _in_ranges(s, MOSQUE_KEEP_OUT)


## Land side terraces: an awning every AWNING_STEP_M, a bistro set under it, flower boxes and lanterns beside.
func _add_terrace() -> void:
	var awnings: Array = []
	var sets: Array = []
	var flowers: Array = []
	var lamps: Array = []
	for r: Array in CAFE_RANGES:
		var s: float = float(r[0]) + AWNING_STEP_M * 0.5
		while s < float(r[1]):
			var half: float = float(_at(s)["width"]) * 0.5
			if not _kept_out(s):
				awnings.append(_piece(s, half + LAND_OFF_M))
			## every sub-piece is gated on its own s: a flower box can fall in a keep-out range its awning does not
			if not _kept_out(s + 1.0):
				sets.append(_piece(s + 1.0, half + LAND_OFF_M + 2.3))
			if not _low:
				for off: float in [-6.5, 6.5]:
					if not _kept_out(s + off):
						flowers.append(_piece(s + off, half + 0.55))
				if not _kept_out(s + 3.6):
					lamps.append(_piece(s + 3.6, half + 0.8))
			s += AWNING_STEP_M
	_emit("Awning", "bogaz_cafe_awning.glb", awnings, CHUNK, _lod_end())
	_emit("CafeSet", "bogaz_cafe_set.glb", sets, CHUNK, _lod_end())
	_emit("FlowerBox", "bogaz_flower_box.glb", flowers, CHUNK, _lod_end())
	_emit("Lantern", "bogaz_lantern_post.glb", lamps, CHUNK, _lod_end())
	stats["awnings"] = awnings.size()
	stats["cafe_sets"] = sets.size()
	stats["flower_boxes"] = flowers.size()
	stats["lanterns"] = lamps.size()


## Sea side: bollards along the promenade kerb, chains between neighbours on High only.
func _add_quay() -> void:
	var bollards: Array = []
	var links: Array = []
	var bollard_mesh: Mesh = _mesh_of(BOLLARD)
	for r: Array in QUAY_RANGES:
		var s: float = float(r[0])
		var prev: float = -1.0
		while s <= float(r[1]):
			if _kept_out(s):
				prev = -1.0  ## no chain across the mosque or a pier
			else:
				var lat: float = -(float(_at(s)["width"]) * 0.5 + SEA_KERB_M)
				bollards.append(_piece(s, lat))
				if prev >= 0.0 and not _low:
					_chain(prev, s, lat, links)
				prev = s
			s += BOLLARD_STEP_M
	if bollard_mesh != null:
		_emit("Bollard", "", bollards, CHUNK_BOLLARD, _lod_end(), null, bollard_mesh)
	else:
		push_warning("BogazDressing: %s did not load, no bollards or chains on the promenade" % BOLLARD)
	_emit("Chain", "", links, CHUNK_LINK, _lod_end(), _link_material(), _link_mesh())
	stats["bollards"] = bollards.size()
	stats["chain_links"] = links.size()


## Links of one catenary from the bollard at s0 to the one at s1, on the same kerb line. Each link keeps s0..s1 as its s.
func _chain(s0: float, s1: float, lat: float, out: Array) -> void:
	var a: Vector3 = (_frame(s0, lat) * Vector3(0, CHAIN_H_M, 0))
	var b: Vector3 = (_frame(s1, lat) * Vector3(0, CHAIN_H_M, 0))
	var n: int = maxi(int(a.distance_to(b) / LINK_STEP_M), 2)
	for k: int in n:
		var u0: float = float(k) / float(n)
		var u1: float = float(k + 1) / float(n)
		var p0: Vector3 = _sag(a, b, u0)
		var p1: Vector3 = _sag(a, b, u1)
		var mid: Vector3 = (p0 + p1) * 0.5
		var dir: Vector3 = p1 - p0
		if dir.length() < 0.0001:
			continue
		out.append({"xf": Transform3D(Basis.looking_at(dir.normalized(), Vector3.UP), mid),
			"s": lerpf(s0, s1, (u0 + u1) * 0.5)})


func _sag(a: Vector3, b: Vector3, u: float) -> Vector3:
	return a.lerp(b, u) + Vector3.DOWN * CHAIN_SAG_M * 4.0 * u * (1.0 - u)


func _piece(s: float, lat: float) -> Dictionary:
	return {"xf": _frame(s, lat), "s": s}


func _lod_end() -> float:
	return LOD_END_LOW_M if _low else LOD_END_M


## One MultiMeshInstance per chunk of pieces ({xf, s} dictionaries). mesh_override is used when the mesh is not a GLB node.
func _emit(node_name: String, file: String, pieces: Array, chunk: int, lod_end: float,
		mat_override: Material = null, mesh_override: Mesh = null) -> void:
	if pieces.is_empty():
		return
	var mesh: Mesh = mesh_override if mesh_override != null else _mesh_of(PROPS + file)
	if mesh == null:
		return
	for pc: Dictionary in pieces:
		placed.append(pc["xf"])
		placed_s.append(float(pc["s"]))
		placed_aabb.append(mesh.get_aabb())
	var i: int = 0
	var n: int = 0
	while i < pieces.size():
		var part: Array = pieces.slice(i, mini(i + chunk, pieces.size()))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = part.size()
		for k: int in part.size():
			mm.set_instance_transform(k, (part[k] as Dictionary)["xf"])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "%s%d" % [node_name, n]
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = lod_end
		mmi.material_override = mat_override
		add_child(mmi)
		n += 1
		i += chunk
	stats[node_name.to_lower() + "_nodes"] = int(stats.get(node_name.to_lower() + "_nodes", 0)) + n


func _link_mesh() -> Mesh:
	var box := BoxMesh.new()
	box.size = Vector3(0.03, 0.03, LINK_STEP_M * 0.8)
	return box


func _link_material() -> Material:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = LINK_COLOUR
	mat.metallic = 0.6
	mat.roughness = 0.45
	return mat


## First mesh of a GLB (the kit props are one mesh each). Null when the file is missing.
func _mesh_of(full: String) -> Mesh:
	if not ResourceLoader.exists(full):
		push_warning("BogazDressing: missing %s" % full)
		return null
	var inst: Node = (load(full) as PackedScene).instantiate()
	var mesh: Mesh = null
	for n: Node in inst.find_children("*", "MeshInstance3D", true, false):
		mesh = (n as MeshInstance3D).mesh
		break
	inst.free()
	return mesh

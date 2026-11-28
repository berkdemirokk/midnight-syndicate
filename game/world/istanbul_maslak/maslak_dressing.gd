extends Node3D
class_name MaslakDressing
## Maslak street-level dressing (kit_maslak): podium shopfronts and tower lobbies on the building line, concrete planters
## with street trees on the kerb side. plan() works from the centreline's kerb and building-line points, so the pieces
## stand on the sidewalk and never in the race corridor. Each kit piece is one merged mesh drawn as a MultiMesh per
## chunk, in a near band (LOD0) and a mid band (LOD1; trees use tree_street_lod1).

const CENTRE_PATH: String = "res://assets/world/istanbul_maslak/istanbul_maslak_centerline.json"
const KIT_DIR: String = "res://assets/world/maslak_kit/"
const PODIUM_DISTRICTS: PackedStringArray = ["Maslak Avenue", "Levent Plaza", "Esentepe Row"]
const BAY_WIDTH_M: float = 6.0
const LOBBY_WIDTH_M: float = 8.0
const BAY_GAP_M: float = 0.4
const LOBBY_EVERY: int = 5  ## every fifth podium bay is a tower lobby
const ZONE_M: float = 90.0  ## per kerb: podium for 76 m, then a planter zone of 14 m with trees
const TREE_ZONE_START_M: float = 76.0
const SIDE_PHASE_M: float = 45.0  ## the planter zones of the two kerbs are offset by half a zone
const PLANTER_STEP_M: float = 9.0
const PLANTER_KERB_OFFSET_M: float = 1.0  ## road-side face of a planter this far from the kerb
const PLANTER_DEPTH_M: float = 1.2
const PLANTER_TOP_M: float = 0.72
const CHUNK_M: float = 60.0  ## small chunks: a MultiMesh is culled by its node position, so the near band stays near
const NEAR_END_M: float = 55.0  ## LOD0 band ends here
const MID_END_M: float = 150.0  ## LOD1 band ends here
const FADE_M: float = 4.0

## The kit GLBs ship without images (export_image_format NONE, like every kit): the CC0 albedo of each kit material is set here.
const KIT_TEXTURES: Dictionary = {
	"M_MStone": "res://assets/textures/cc0/concrete_tile_facade/basecolor.jpg",
	"M_MGranite": "res://assets/textures/cc0/brushed_concrete_03/basecolor.jpg",
	"M_MPlanter_Cap": "res://assets/textures/cc0/concrete_pavers_02/basecolor.jpg",
}
const KIT_UV_SCALE: float = 0.25  ## kit UVs are in metres: one texture tile per 4 m

var _records: Array = []  ## placement records from plan(), kept for the tests and the report
var _mesh_cache: Dictionary = {}  ## res path -> merged ArrayMesh


func _ready() -> void:
	var centre: Dictionary = _load_json(CENTRE_PATH)
	if centre.is_empty():
		push_warning("maslak_dressing: no centreline at %s" % CENTRE_PATH)
		return
	_records = plan(centre)
	_build()


## Pure placement. Each record: {kit, xf (Transform3D), s, district, side, clear_m}.
## clear_m: lateral distance from the centreline to the piece's road-side face (planters) or to the facade (bays).
static func plan(centre: Dictionary) -> Array:
	var out: Array = []
	var samples: Array = centre.get("samples", [])
	var edges: Array = centre.get("edges", [])
	var n: int = mini(samples.size(), edges.size())
	for side: int in [0, 1]:  ## 0 left kerb, 1 right kerb
		var key_kerb: String = "left_kerb" if side == 0 else "right_kerb"
		var key_bld: String = "left_building" if side == 0 else "right_building"
		var next_bay_s: float = 0.0
		var next_tree_s: float = 0.0
		var bay_index: int = 0
		for i: int in n:
			var sm: Dictionary = samples[i]
			var district: String = String(sm.get("district_name", ""))
			if not PODIUM_DISTRICTS.has(district):
				continue
			var edge: Dictionary = edges[i]
			if edge.get(key_bld) == null or edge.get(key_kerb) == null:
				continue
			var s: float = float(sm.get("offset_m", 0.0))
			var centre_p: Vector3 = _v3(sm["pos"])
			var bld: Vector3 = _v3(edge[key_bld])
			var kerb: Vector3 = _v3(edge[key_kerb])
			var tree_zone: bool = fposmod(s + SIDE_PHASE_M * side, ZONE_M) >= TREE_ZONE_START_M
			if tree_zone:
				if s < next_tree_s:
					continue
				var dir_b: Vector3 = _flat_dir(bld - kerb)  ## kerb towards the building line
				var origin: Vector3 = kerb + dir_b * (PLANTER_KERB_OFFSET_M + PLANTER_DEPTH_M)
				var basis_p: Basis = _basis_facing(-dir_b)  ## planter front faces the road
				var clear: float = kerb.distance_to(centre_p) + PLANTER_KERB_OFFSET_M
				out.append({"kit": "planter", "xf": Transform3D(basis_p, origin), "s": s, "district": district, "side": side, "clear_m": clear})
				var yaw: float = fposmod(s * 0.73 + side * 1.9, TAU)
				var tree_pos: Vector3 = origin + basis_p.z * 0.6 + Vector3(0.0, PLANTER_TOP_M, 0.0)
				out.append({"kit": "tree", "xf": Transform3D(Basis(Vector3.UP, yaw), tree_pos), "s": s, "district": district, "side": side, "clear_m": clear})
				next_tree_s = s + PLANTER_STEP_M
				continue
			if s < next_bay_s:
				continue
			var is_lobby: bool = bay_index % LOBBY_EVERY == LOBBY_EVERY - 1
			var width: float = LOBBY_WIDTH_M if is_lobby else BAY_WIDTH_M
			var basis_b: Basis = _basis_facing(_flat_dir(centre_p - bld))  ## facade front faces the road
			var kit: String = "lobby" if is_lobby else ("shopfront" if bay_index % 2 == 0 else "shopfront_b")  ## a/b windows alternate
			out.append({"kit": kit, "xf": Transform3D(basis_b, bld), "s": s,
					"district": district, "side": side, "clear_m": bld.distance_to(centre_p)})
			bay_index += 1
			next_bay_s = s + width + BAY_GAP_M
	return out


static func _v3(a: Variant) -> Vector3:
	var v: Array = a
	return Vector3(float(v[0]), float(v[1]), float(v[2]))


static func _flat_dir(v: Vector3) -> Vector3:
	var f: Vector3 = Vector3(v.x, 0.0, v.z)
	return f.normalized() if f.length() > 0.001 else Vector3.BACK


## Basis whose local +Z is the given horizontal direction (kit pieces front on +Z, width along X).
static func _basis_facing(z: Vector3) -> Basis:
	var x: Vector3 = Vector3.UP.cross(z).normalized()
	return Basis(x, Vector3.UP, z)


func _build() -> void:
	var groups: Dictionary = {}  ## "chunk|band|kit" -> Array of records
	for r: Dictionary in _records:
		var chunk: int = int(floor(float(r["s"]) / CHUNK_M))
		for band: int in [0, 1]:
			var key: String = "%d|%d|%s" % [chunk, band, r["kit"]]
			if not groups.has(key):
				groups[key] = []
			groups[key].append(r)
	for key: String in groups:
		var parts: PackedStringArray = key.split("|")
		var band: int = int(parts[1])
		var kit: String = parts[2]
		var recs: Array = groups[key]
		var mesh: Mesh = _kit_mesh(kit, band)  # trees come from Greenery
		if mesh == null:
			continue
		var centroid: Vector3 = Vector3.ZERO
		for r: Dictionary in recs:
			centroid += (r["xf"] as Transform3D).origin
		centroid /= float(recs.size())
		var mm: MultiMesh = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = recs.size()
		for k: int in recs.size():
			var xf: Transform3D = recs[k]["xf"]
			xf.origin -= centroid
			mm.set_instance_transform(k, xf)
		var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
		mmi.name = "maslak_%s_%s_%s" % [kit, "near" if band == 0 else "mid", parts[0]]
		mmi.multimesh = mm
		mmi.position = centroid
		mmi.visibility_range_begin = 0.0 if band == 0 else NEAR_END_M
		mmi.visibility_range_begin_margin = 0.0 if band == 0 else FADE_M
		mmi.visibility_range_end = NEAR_END_M if band == 0 else MID_END_M
		mmi.visibility_range_end_margin = FADE_M
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if kit == "tree" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)


func _kit_mesh(kit: String, band: int) -> Mesh:
	var path: String = ""
	match kit:
		"shopfront":
			path = KIT_DIR + ("prop_maslak_shopfront_bay.glb" if band == 0 else "prop_maslak_shopfront_bay_lod1.glb")
		"shopfront_b":
			path = KIT_DIR + ("prop_maslak_shopfront_bay_b.glb" if band == 0 else "prop_maslak_shopfront_bay_b_lod1.glb")
		"lobby":
			path = KIT_DIR + ("prop_maslak_lobby_bay.glb" if band == 0 else "prop_maslak_lobby_bay_lod1.glb")
		"planter":
			path = KIT_DIR + "prop_maslak_planter.glb"
		"tree":
			return Greenery._lod_mesh("street", band)  ## the same street tree and materials the greenery system uses
	if path == "":
		return null
	if not _mesh_cache.has(path):
		var packed: PackedScene = load(path) as PackedScene
		if packed == null:
			push_warning("maslak_dressing: cannot load %s" % path)
			_mesh_cache[path] = null
		else:
			_mesh_cache[path] = merge_scene(packed)
	return _mesh_cache[path]


## One ArrayMesh with every surface of every MeshInstance3D of a scene, baked with the node transforms relative to the root.
static func merge_scene(packed: PackedScene) -> ArrayMesh:
	var root: Node = packed.instantiate()
	var out: ArrayMesh = ArrayMesh.new()
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var rel: Transform3D = Transform3D()
		var node: Node = mi
		while node != null and node != root:
			rel = (node as Node3D).transform * rel
			node = node.get_parent()
		var mesh: Mesh = mi.mesh
		if mesh == null:
			continue
		for si: int in mesh.get_surface_count():
			var arrays: Array = mesh.surface_get_arrays(si)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for k: int in verts.size():
				verts[k] = rel * verts[k]
			arrays[Mesh.ARRAY_VERTEX] = verts
			if arrays[Mesh.ARRAY_NORMAL] != null:
				var nrm: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
				for k: int in nrm.size():
					nrm[k] = (rel.basis * nrm[k]).normalized()
				arrays[Mesh.ARRAY_NORMAL] = nrm
			out.add_surface_from_arrays(mesh.surface_get_primitive_type(si), arrays)
			var mat: Material = mesh.surface_get_material(si)
			if mat == null:
				mat = mi.get_active_material(si)
			if mat is StandardMaterial3D and KIT_TEXTURES.has((mat as StandardMaterial3D).resource_name):
				var textured: StandardMaterial3D = (mat as StandardMaterial3D).duplicate()
				textured.albedo_texture = load(KIT_TEXTURES[textured.resource_name])
				textured.albedo_color = Color(0.46, 0.44, 0.41)  ## darkens the CC0 albedo to the grey-stone tone of the street
				textured.uv1_scale = Vector3(KIT_UV_SCALE, KIT_UV_SCALE, 1.0)
				mat = textured
			out.surface_set_material(out.get_surface_count() - 1, mat)
	root.free()
	return out


static func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}

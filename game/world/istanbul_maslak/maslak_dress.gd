extends Node3D
## Maslak dressing (Istanbul Maslak track, child of the CityBuilder root). Real 3D props on top of the build:
## tower edge strips (red and white) and lit floor bands, green gantry signs, a viaduct underside line and railing
## lights, reflectors on the jersey barriers, lobby cove strips, banner poles and planters with young trees.
## Props come from assets/world/props_real/maslak (Blender, build_props_maslak.py) and are placed from the layout and
## the centreline JSON. Each kind is one MultiMeshInstance3D per 200 m chunk: one draw per mesh surface and chunk, with
## a visibility range per kind. Low keeps the edges, gantries, reflectors, banners and viaduct line; Medium and High add
## floor bands, cove strips and planters; High adds the OmniLights (capped at LIGHT_CAP).

const PROP_DIR: String = "res://assets/world/props_real/maslak/"
const LAYOUT_PATH: String = "res://assets/world/istanbul_maslak/istanbul_maslak_layout.json"
const CENTRE_PATH: String = "res://assets/world/istanbul_maslak/istanbul_maslak_centerline.json"

const CHUNK_M: float = 400.0
const TOWER_MIN_M: float = 55.0  ## towers that get edge strips
const BAND_MIN_M: float = 40.0  ## towers that get floor bands (Medium and High)
const BAND_STEP_M: float = 4.0
const BAND_MAX: int = 22
const GANTRY_FIRST_M: float = 150.0
const GANTRY_EVERY_M: float = 450.0
const BANNER_EVERY_M: float = 60.0
const PLANTER_EVERY_M: float = 42.0
const RAIL_EVERY_M: float = 12.0
const EDGE_OFFSET_M: float = 9.6  ## sidewalk line, just outside the 18 m road
const PLANTER_OFFSET_M: float = 10.8
const DECK_DROP_M: float = 1.1  ## viaduct underside line below the deck surface
const LIGHT_CAP: int = 12  ## OmniLight3D nodes, High only: cove strips and planter uplights
const DRESS_DISTRICTS: PackedStringArray = ["Maslak Avenue", "Viaduct Reach", "Levent Plaza", "Esentepe Row"]
const VIADUCT: String = "Viaduct Reach"
const WARM: Color = Color(1.0, 0.72, 0.38)

## kind -> mesh file, visibility range end (m), minimum preset (0 low, 1 medium, 2 high).
const KINDS: Dictionary = {
	"edge_red": {"file": "prop_maslak_edge_red.glb", "end": 330.0, "tier": 0},
	"edge_white": {"file": "prop_maslak_edge_white.glb", "end": 330.0, "tier": 0},
	"gantry": {"file": "prop_maslak_gantry.glb", "end": 520.0, "tier": 0},
	"reflector": {"file": "prop_maslak_jersey_reflector.glb", "end": 160.0, "tier": 0},
	"banner": {"file": "prop_maslak_banner.glb", "end": 160.0, "tier": 0},
	"underside": {"file": "prop_maslak_underside.glb", "end": 240.0, "tier": 0},
	"rail": {"file": "prop_maslak_rail_light.glb", "end": 170.0, "tier": 0},
	"band": {"file": "prop_maslak_floor_band.glb", "end": 170.0, "tier": 1},
	"cove": {"file": "prop_maslak_cove.glb", "end": 150.0, "tier": 1},
	"planter": {"file": "prop_maslak_planter.glb", "end": 110.0, "tier": 1},
	"tree": {"file": "prop_maslak_young_tree.glb", "end": 110.0, "tier": 1},
}

var stats: Dictionary = {"multimesh": 0, "instances": 0, "lights": 0, "kinds": {}}
var _bins: Dictionary = {}  ## "kind|chunk" -> Array of Transform3D (world, track-local)
var _meshes: Dictionary = {}  ## file -> Mesh
var _samples: Array = []  ## centreline samples
var _tier: int = 0
var _light_slots: Array[Dictionary] = []  ## {xf, kind} candidates for the High OmniLights


func _ready() -> void:
	call_deferred("_build")


func _build() -> void:
	var layout: Dictionary = _json(LAYOUT_PATH)
	var centre: Dictionary = _json(CENTRE_PATH)
	if layout.is_empty() or centre.is_empty():
		push_warning("MaslakDress: layout or centreline missing")
		return
	_samples = centre["samples"]
	_tier = _tier_of(Settings.get_preset_id())
	var inst: Array = layout["instances"]
	var towers: Array = []
	for v: Variant in inst:
		var d: Dictionary = v
		var kind: String = String(d["kind"])
		if kind == "building":
			towers.append(d)
		elif kind == "prop" and String(d["asset"]) == "jersey_barrier":
			_add("reflector", float(d.get("s_offset_m", 0.0)), _xf_of(d))
	_place_towers(towers)
	_place_road()
	_flush()
	stats["tier"] = _tier


static func _tier_of(preset_id: String) -> int:
	if preset_id == "high":
		return 2
	if preset_id == "medium":
		return 1
	return 0


func _json(path: String) -> Dictionary:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return v if v is Dictionary else {}


static func _xf_of(d: Dictionary) -> Transform3D:
	var p: Array = d["position"]
	return Transform3D(Basis(Vector3.UP, float(d["yaw"])), Vector3(float(p[0]), float(p[1]), float(p[2])))


func _add(kind: String, s: float, xf: Transform3D) -> void:
	if int(KINDS[kind]["tier"]) > _tier:
		return
	var key: String = "%s|%d" % [kind, int(s / CHUNK_M)]
	if not _bins.has(key):
		_bins[key] = []
	(_bins[key] as Array).append(xf)


## Towers: edge strips at the four corners, floor bands and cove strips on the face that looks at the road.
func _place_towers(towers: Array) -> void:
	var sign_for: int = 0  ## alternates the red and white corner strips from tower to tower
	for v: Variant in towers:
		var d: Dictionary = v
		var h: float = float(d.get("height_m", 0.0))
		var w: float = float(d.get("width_m", 0.0))
		var dep: float = float(d.get("depth_m", 0.0))
		if w <= 0.0 or dep <= 0.0:
			continue
		var xf: Transform3D = _xf_of(d)
		var s: float = float(d.get("s_offset_m", 0.0))
		var road: Vector3 = _nearest_road(xf.origin)
		var to_road: Vector3 = Vector3(road.x - xf.origin.x, 0.0, road.z - xf.origin.z)
		var face: float = 1.0 if xf.basis.z.dot(to_road) >= 0.0 else -1.0
		if h >= TOWER_MIN_M:
			var corners: Array[Vector2] = [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
			for k in corners.size():
				var c: Vector2 = corners[k]
				var local: Vector3 = Vector3(c.x * (w / 2.0 - 0.02), 0.15, c.y * (dep / 2.0 - 0.02))  ## on the corner, half in the wall: never in open air
				var sxf: Transform3D = Transform3D(xf.basis.scaled(Vector3(1.0, h - 0.6, 1.0)), xf.origin + xf.basis * local)
				_add("edge_red" if (k + sign_for) % 2 == 0 else "edge_white", s, sxf)
			sign_for += 1
		if h >= BAND_MIN_M:
			var n: int = mini(BAND_MAX, int((h - 6.0) / BAND_STEP_M))
			for k in range(1, n + 1):
				var y: float = BAND_STEP_M * float(k) + 2.0
				var local_b: Vector3 = Vector3(0.0, y, face * (dep / 2.0 - 0.04))  ## flush on the facade
				_add("band", s, Transform3D(xf.basis.scaled(Vector3(w * 0.92, 1.0, 1.0)), xf.origin + xf.basis * local_b))
		if w >= 14.0:
			var local_c: Vector3 = Vector3(0.0, 4.6, face * (dep / 2.0 - 0.02))  ## flush under the canopy
			var cxf: Transform3D = Transform3D(xf.basis.scaled(Vector3(w * 0.8, 1.0, 1.0)), xf.origin + xf.basis * local_c)
			_add("cove", s, cxf)
			_light_slots.append({"xf": cxf, "kind": "cove"})


## Road: gantries, banners, planters with trees, viaduct underside line and railing lights, from the centreline.
func _place_road() -> void:
	var next_gantry: float = GANTRY_FIRST_M
	var next_banner: float = 20.0
	var next_planter: float = 15.0
	var next_rail: float = 0.0
	var planter_i: int = 0
	for smp: Variant in _samples:
		var d: Dictionary = smp
		var s: float = float(d["offset_m"])
		var district: String = String(d["district_name"])
		if not DRESS_DISTRICTS.has(district):
			continue
		var p: Vector3 = _v3(d["pos"])
		var t: Vector3 = _v3(d["tangent"])
		var r: Vector3 = _v3(d["right"])
		var th: Vector3 = Vector3(t.x, 0.0, t.z).normalized()
		var rh: Vector3 = Vector3(r.x, 0.0, r.z).normalized()
		if s >= next_gantry:
			var gz: Vector3 = -th
			var gx: Vector3 = Vector3.UP.cross(gz).normalized()
			_add("gantry", s, Transform3D(Basis(gx, Vector3.UP, gz), p))
			next_gantry += GANTRY_EVERY_M
		if s >= next_banner:
			var side: float = 1.0 if int(next_banner / BANNER_EVERY_M) % 2 == 0 else -1.0
			var bx: Vector3 = -side * rh
			var bz: Vector3 = bx.cross(Vector3.UP).normalized()
			_add("banner", s, Transform3D(Basis(bx, Vector3.UP, bz), p + side * rh * EDGE_OFFSET_M))
			next_banner += BANNER_EVERY_M
		if s >= next_planter:
			var side_p: float = -1.0 if planter_i % 2 == 0 else 1.0
			var pp: Vector3 = p + side_p * rh * PLANTER_OFFSET_M
			_add("planter", s, Transform3D(Basis.IDENTITY, pp))
			var tree_xf: Transform3D = Transform3D(Basis.IDENTITY, pp + Vector3(0.0, 0.6, 0.0))
			_add("tree", s, tree_xf)
			if planter_i % 8 == 0:
				_light_slots.append({"xf": Transform3D(Basis.IDENTITY, pp + Vector3(0.0, 2.6, 0.0)), "kind": "planter"})
			planter_i += 1
			next_planter += PLANTER_EVERY_M
		if district == VIADUCT and p.y > 2.5 and s >= next_rail:
			var ux: Vector3 = th
			var uz: Vector3 = ux.cross(Vector3.UP).normalized()
			var ub: Basis = Basis(ux * RAIL_EVERY_M, Vector3.UP, uz)
			for side_v: float in [-1.0, 1.0]:
				var lat: Vector3 = side_v * rh * (EDGE_OFFSET_M - 0.8)
				_add("underside", s, Transform3D(ub, Vector3(p.x, p.y - DECK_DROP_M, p.z) + lat))
				_add("rail", s, Transform3D(Basis(ux, Vector3.UP, uz), p + side_v * rh * (EDGE_OFFSET_M - 0.4) + Vector3(0.0, 1.15, 0.0)))
			next_rail = s + RAIL_EVERY_M


func _nearest_road(pos: Vector3) -> Vector3:
	var best: Vector3 = pos
	var best_d: float = INF
	for smp: Variant in _samples:
		var sp: Vector3 = _v3((smp as Dictionary)["pos"])
		var dd: float = Vector2(sp.x - pos.x, sp.z - pos.z).length_squared()
		if dd < best_d:
			best_d = dd
			best = sp
	return best


static func _v3(a: Variant) -> Vector3:
	var arr: Array = a
	return Vector3(float(arr[0]), float(arr[1]), float(arr[2]))


func _mesh_of(file: String) -> Mesh:
	var path: String = file if file.begins_with("res://") else PROP_DIR + file
	if _meshes.has(path):
		return _meshes[path] as Mesh
	var ps: PackedScene = load(path) as PackedScene
	var mesh: Mesh = null
	if ps != null:
		var node: Node = ps.instantiate()
		var mi: MeshInstance3D = _first_mesh(node)
		if mi != null:
			mesh = mi.mesh
		node.free()
	_meshes[path] = mesh
	return mesh


static func _first_mesh(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D:
		return n as MeshInstance3D
	for c: Node in n.get_children():
		var m: MeshInstance3D = _first_mesh(c)
		if m != null:
			return m
	return null


func _flush() -> void:
	for key: String in _bins.keys():
		var kind: String = key.get_slice("|", 0)
		var xfs: Array = _bins[key]
		if xfs.is_empty():
			continue
		var spec: Dictionary = KINDS[kind]
		var file: String = String(spec["file"])
		var mesh: Mesh = _mesh_of(file)
		if mesh == null:
			push_warning("MaslakDress: missing mesh " + file)
			continue
		var centre: Vector3 = Vector3.ZERO
		for xf: Variant in xfs:
			centre += (xf as Transform3D).origin
		centre /= float(xfs.size())
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = xfs.size()
		for i in xfs.size():
			var xf: Transform3D = xfs[i]
			xf.origin -= centre
			mm.set_instance_transform(i, xf)
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Maslak_%s_%s" % [kind, key.get_slice("|", 1)]
		mmi.multimesh = mm
		mmi.position = centre
		mmi.visibility_range_end = float(spec["end"])
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
		stats["multimesh"] = int(stats["multimesh"]) + 1
		stats["instances"] = int(stats["instances"]) + xfs.size()
		var kinds: Dictionary = stats["kinds"]
		kinds[kind] = int(kinds.get(kind, 0)) + xfs.size()
	_add_lights()


## High only: a warm OmniLight at the lobby cove strips and at planters, every few candidates, capped.
func _add_lights() -> void:
	if _tier < 2 or _light_slots.is_empty():
		return
	var step: int = maxi(1, _light_slots.size() / LIGHT_CAP)
	var n: int = 0
	for i in range(0, _light_slots.size(), step):
		if n >= LIGHT_CAP:
			break
		var slot: Dictionary = _light_slots[i]
		var xf: Transform3D = slot["xf"]
		var lamp := OmniLight3D.new()
		lamp.name = "MaslakLamp_%02d" % n
		lamp.light_color = WARM
		lamp.light_energy = 1.4 if String(slot["kind"]) == "cove" else 1.0
		lamp.omni_range = 14.0 if String(slot["kind"]) == "cove" else 8.0
		lamp.shadow_enabled = false
		lamp.position = xf.origin
		add_child(lamp)
		n += 1
	stats["lights"] = n

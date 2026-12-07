class_name YildirimDressing
extends Node3D
## Yildirim only, after the concept frame (docs/art/refs_local/districts/07_Yildirim.png):
##  - vista: the lit hillside, the mosque domes and the bridge as far skyline cards (the Istanbul kit's original
##    prop_skyline_* models) on the line of sight down the start straight and the long main straight, so both end on
##    the city and not on an empty sky;
##  - kahvehane terraces: CC0 table-and-chair sets (props_cc0/cafe_set.glb, Poly Haven) on the pavement in front of the
##    cay ocagi, kir kahvesi and pide salonu signs, stone bollards on the kerb side and, by every second terrace, a plane
##    tree (the Greenery photo card, also on Low) with a warm uplight under the first three.
## Child of the track (CityBuilder): it places on its first physics frame, after the track built its colliders.

const LAYOUT_KEY: String = "layout_path"
const KIT: String = "res://assets/world/kits/istanbul/"
## [model, metres along the view axis from the straight's first sample, metres sideways (+ = right), height above the
## line, yaw offset, scale]. The start straight (s 0) looks down Bayrampasa to the west; the main straight (s 820) climbs
## north-east 507 m. Cards stand beyond the fog's start and inside its end (fog 120-1000 m on this track).
const VISTAS: Array = [
	[0.0, "prop_skyline_asia_hills.glb", 470.0, 0.0, -6.0, 1.25],
	[0.0, "prop_skyline_domes.glb", 500.0, 40.0, -2.0, 1.1],
	[0.0, "prop_skyline_bridge.glb", 540.0, -170.0, -4.0, 1.0],
	[820.0, "prop_skyline_asia_hills.glb", 620.0, -30.0, -8.0, 1.3],
	[820.0, "prop_skyline_domes.glb", 640.0, 60.0, -4.0, 1.15],
]
const VISTA_NEAR_M: float = 260.0  ## hidden nearer than this: a flat card reads as a card up close
const VISTA_FAR_M: float = 1400.0
const CAFE: String = "res://assets/world/props_cc0/cafe_set.glb"
const BOLLARD: String = "res://assets/world/kits/props/prop_street_bollard_stone.glb"
const TERRACE_SIGNS: PackedStringArray = ["sign_box_cumba_cay_ocagi", "sign_box_kir_kahvesi", "sign_box_pide_salonu"]
const TERRACE_MAX: int = 12
const CAFE_FROM_FACADE_M: Array[float] = [2.1, 2.8]  ## the building collider box reaches the awning line, 1.2 m out
const CAFE_CLEAR_M: float = 0.45
const CAFE_RANGE_M: Array[float] = [70.0, 40.0]  ## High/Medium, Low
const BOLLARD_STEP_M: float = 1.8
const WORLD_MASK: int = 1
const TREE_SCALE: float = 0.6  ## photo plane tree, 6.9 m tall: one by every second terrace where its crown clears the road
const TREE_CROWN_M: float = 2.6  ## crown reach at that scale (0.4 of the height); it may overhang the pavement, not the road
const UPLIGHTS: int = 3

var cafes: Array[Transform3D] = []
var bollards: Array[Transform3D] = []
var trees: Array[Transform3D] = []
var vistas: Array[Node3D] = []
var _done: bool = false
var _rng := RandomNumberGenerator.new()


func _physics_process(_delta: float) -> void:
	if _done:
		return
	_done = true
	set_physics_process(false)
	var track: Track = get_parent() as Track
	if track == null or track.length <= 0.0:
		return
	_vistas(track)
	_terraces(track)
	_build()


func _vistas(track: Track) -> void:
	for v: Array in VISTAS:
		var s: float = fposmod(float(v[0]) * track.length / 1615.436, track.length)
		var p: Vector3 = track.get_point_at(s)
		var t: Vector3 = track.get_tangent_at(s)
		t.y = 0.0
		t = t.normalized()
		var right: Vector3 = t.cross(Vector3.UP)
		var at: Vector3 = p + t * float(v[2]) + right * float(v[3]) + Vector3.UP * float(v[4])
		var path: String = KIT + String(v[1])
		if not ResourceLoader.exists(path):
			continue
		var root: Node3D = (load(path) as PackedScene).instantiate() as Node3D
		root.name = "Vista_%s_%d" % [String(v[1]).get_basename(), int(v[0])]
		# the card's front (local +Z) faces back up the straight
		root.transform = Transform3D(Basis(Vector3.UP, atan2(-t.x, -t.z)).scaled(Vector3.ONE * float(v[5])), global_transform.affine_inverse() * at)
		add_child(root)
		MaterialLibrary.apply(root)
		for mi: Node in root.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).visibility_range_begin = VISTA_NEAR_M
			(mi as MeshInstance3D).visibility_range_end = VISTA_FAR_M
			(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			(mi as MeshInstance3D).layers = ((mi as MeshInstance3D).layers & ~1) | (1 << 4)
		vistas.append(root)


func _terraces(track: Track) -> void:
	var lay: Variant = JSON.parse_string(FileAccess.get_file_as_string(String(track.get(LAYOUT_KEY))))
	if not lay is Dictionary:
		return
	var to_line: float = track.length / float((lay as Dictionary)["lap_length"])
	_rng.seed = 20261208
	var signs: Array = ((lay as Dictionary)["instances"] as Array).filter(func(d: Dictionary) -> bool:
		for k: String in TERRACE_SIGNS:
			if String(d["asset"]).begins_with(k):
				return true
		return false)
	signs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["s_offset_m"]) < float(b["s_offset_m"]))
	var n: int = 0
	for d: Dictionary in signs:
		if n >= TERRACE_MAX:
			break
		var s: float = fposmod(float(d["s_offset_m"]) * to_line, track.length)
		var sp: Array = d["position"]
		var sign_at := Vector3(float(sp[0]), float(sp[1]), float(sp[2]))
		var road: Vector3 = track.get_point_at(s)
		var out: Vector3 = road - sign_at
		out.y = 0.0
		var dist: float = out.length()
		if dist < 4.0:
			continue
		out = out.normalized()
		var along: Vector3 = Vector3.UP.cross(out)
		var placed: int = 0
		for k: int in 3:
			for f: float in CAFE_FROM_FACADE_M:
				var c: Vector3 = sign_at + out * f + along * (float(k) - 1.0) * 1.9
				var gy: float = _ground(c, road.y)
				if is_nan(gy):
					continue
				c.y = gy
				if not _clear(c, CAFE_CLEAR_M):
					continue
				if not _off_road(track, c, 1.2):  # keeps the set on the pavement, clear of the drivable width
					continue
				cafes.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.4, 0.4)).rotated(Vector3.UP, atan2(out.x, out.z)), c))
				placed += 1
				break
		if placed == 0:
			continue
		n += 1
		if n % 2 == 1:
			var tp: Vector3 = sign_at + out * 2.6 + along * 4.2
			var ty: float = _ground(tp, road.y)
			if not is_nan(ty) and _off_road(track, tp, TREE_CROWN_M) and _clear(Vector3(tp.x, ty, tp.z), 0.3):
				trees.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * TREE_SCALE), Vector3(tp.x, ty, tp.z)))
		# stone bollards on the kerb line in front of the terrace
		var kerb: float = dist - track.width * 0.5 - 0.45
		if kerb < 3.2:
			continue
		var m: float = -3.6
		while m <= 3.6:
			var b: Vector3 = sign_at + out * kerb + along * m
			var by: float = _ground(b, road.y)
			if not is_nan(by) and _off_road(track, b, 0.5) and _clear(Vector3(b.x, by, b.z), 0.2):
				bollards.append(Transform3D(Basis(), Vector3(b.x, by, b.z)))
			m += BOLLARD_STEP_M


func _build() -> void:
	var inv: Transform3D = global_transform.affine_inverse()
	var low: bool = Settings.get_preset_id() == "low"
	var end_m: float = CAFE_RANGE_M[1] if low else CAFE_RANGE_M[0]
	_emit("cafe", StreetProps._mesh_of(CAFE), cafes, inv, end_m)
	_emit("bollard", StreetProps._mesh_of(BOLLARD), bollards, inv, end_m)
	if trees.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = Greenery._photo_mesh("plane")
	mm.instance_count = trees.size()
	for i: int in trees.size():
		mm.set_instance_transform(i, inv * trees[i])
		mm.set_instance_custom_data(i, Color(0.5 * float(i % 2), 0.0, 0.0, 0.0))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "terrace_trees"
	mmi.multimesh = mm
	mmi.visibility_range_end = 220.0
	mmi.layers = (mmi.layers & ~1) | (1 << 4)
	add_child(mmi)
	for i: int in mini(trees.size(), UPLIGHTS):  # warm light washing up into the crown, as the concept's square tree
		var l := OmniLight3D.new()
		l.name = "tree_uplight_%d" % i
		l.light_color = Color(1.0, 0.72, 0.42)
		l.light_energy = 2.2
		l.omni_range = 7.5
		l.shadow_enabled = false
		l.position = inv * (trees[i].origin + Vector3.UP * 0.6)
		add_child(l)


func _emit(tag: String, mesh: Mesh, xfs: Array[Transform3D], inv: Transform3D, end_m: float) -> void:
	if mesh == null or xfs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i: int in xfs.size():
		mm.set_instance_transform(i, inv * xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = tag
	mmi.multimesh = mm
	mmi.visibility_range_end = end_m
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.layers = (mmi.layers & ~1) | (1 << 4)
	add_child(mmi)


## True when pos stands more than margin outside the drivable half width, measured to the nearest line sample.
func _off_road(track: Track, pos: Vector3, margin: float) -> bool:
	var c: Vector3 = track.get_point_at(track.get_progress(pos))
	return Vector2(pos.x - c.x, pos.z - c.z).length() > track.width * 0.5 + margin


func _ground(pos: Vector3, ref_y: float) -> float:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var at := Vector3(pos.x, ref_y, pos.z)  # from the street's grade: the sign anchors sit 3.6 m up on the fascia
	var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.2, at + Vector3.DOWN * 2.5, WORLD_MASK))
	if hit.is_empty():
		return NAN
	var y: float = (hit["position"] as Vector3).y
	return y if absf(y - ref_y) < 1.2 else NAN


func _clear(pos: Vector3, r: float) -> bool:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var body := SphereShape3D.new()
	body.radius = r
	for h: float in [0.5, 1.2]:
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = body
		q.transform = Transform3D(Basis(), pos + Vector3.UP * h)
		q.collision_mask = WORLD_MASK
		if not space.intersect_shape(q, 1).is_empty():
			return false
	return true

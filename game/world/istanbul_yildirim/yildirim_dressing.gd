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
const VISTAS: Array = [  # the start straight (s 0) has the 3D vista of yildirim_vista.gd instead
	[820.0, "prop_skyline_asia_hills.glb", 620.0, -30.0, -8.0, 1.3],
	[820.0, "prop_skyline_domes.glb", 640.0, 60.0, -4.0, 1.15],
	[820.0, "prop_skyline_asia_hills.glb", 760.0, 30.0, 8.0, 1.7],
]
## Window glow of the skyline cards by time of day: the card windows were lost in the fog at night.
const VISTA_GLOW: Dictionary = {"night": 3.0, "sunset": 0.5}
const VISTA_NEAR_M: float = 260.0  ## hidden nearer than this: a flat card reads as a card up close
const VISTA_FAR_M: float = 1400.0
const CAFE: String = "res://assets/world/yildirim/props/cafe_set_yd.glb"  ## CC0 Poly Haven set decimated 3k -> 1.1k (decimate_cafe.py)
const BOLLARD: String = "res://assets/world/kits/props/prop_street_bollard_stone.glb"
const TERRACE_SIGNS: PackedStringArray = ["sign_box_cumba_cay_ocagi", "sign_box_kir_kahvesi", "sign_box_pide_salonu"]
const TERRACE_MAX: int = 12
const CAFE_FROM_FACADE_M: Array[float] = [2.1, 2.8]  ## the building collider box reaches the awning line, 1.2 m out
const CAFE_CLEAR_M: float = 0.45
const CAFE_RANGE_M: Array[float] = [80.0, 25.0]  ## High/Medium, Low; the 1.1k set lets the hero terraces at s 84-110 show from the 10 s race view (s 52)
const BOLLARD_STEP_M: float = 1.8
const LAMP_TREE_CLEAR_M: float = 2.2  ## a tree this near a street lamp grows round its head (yildirim day: the lamp stood inside the crown)
## Seated cafe guests (High only): the vinish casual-people figures posed sitting (prepare_seated.py), origin under the
## hips, facing -Z. The cafe set has a chair at local z +-SEAT_Z_M facing the table.
const SEATED: PackedStringArray = ["flannel", "hoodie", "denim_jacket", "puffer"]
const SEATED_DIR: String = "res://assets/world/yildirim/crowd/crowd_%s_seated_lod1.glb"  ## 260 tris: guests are seen at 20-80 m from the race camera
const SEAT_Z_M: float = 0.62
const SEAT_FILL: float = 0.75  ## share of chairs with a guest
const WORLD_MASK: int = 1
const EMIT_CELL_M: float = 60.0
const TREE_SCALE: float = 0.6  ## photo plane tree, 6.9 m tall: one by every second terrace where its crown clears the road
const TREE_CROWN_M: float = 2.6  ## crown reach at that scale (0.4 of the height); it may overhang the pavement, not the road
const UPLIGHTS: int = 9  ## all warm OmniLights of this node: tree uplights and the hero terrace's interior spill
## Start straight, in front of the race camera: plane trees on the kerb side of both pavements and one hero terrace.
const STREET_S: Array[float] = [30.0, 380.0]
const STREET_TREE_STEP_M: float = 30.0  ## 17 m made a closed tunnel of crowns over the start straight
const STREET_TREE_SCALE: float = 0.45  ## smaller than the terrace tree: the race camera sits low and the 0.6 crowns hid the facades
const TREE_ROAD_M: float = 1.0  ## trunk at least this far outside the real kerb (track.get_kerb_span); the crown may overhang the road
const TREE_UPLIGHT_EVERY: int = 2
const HERO_S: Array[float] = [84.0, 98.0, 110.0]  ## terrace centres on the start straight, right, left, right: at 10 s the car is near s 52
## People: the Taksim crowd impostor cards (standing frames only) by the terraces and at the shop fronts of the start straight.
const CROWD_ATLAS: String = "res://assets/world/istanbul_taksim/crowd/taksim_crowd_atlas.png"
const CROWD_SHADER: String = "res://world/istanbul_taksim/taksim_crowd.gdshader"
const CROWD_TOD: Dictionary = {"day": [Vector3(0.95, 0.95, 0.95), 0.0], "sunset": [Vector3(0.9, 0.86, 0.82), 0.2], "night": [Vector3(0.85, 0.8, 0.76), 0.5]}
const SHOPFRONT_STEP_M: float = 4.5
const PEOPLE_RANGE_M: Array[float] = [120.0, 75.0]  ## High/Medium, Low
## Bunting: strings of small cloth pennants from facade to facade across the start straight.
const BUNTING_S: Array[float] = [70.0, 150.0, 215.0, 285.0, 350.0]
const BUNTING_H_M: float = 6.8
const BUNTING_SAG_M: float = 0.9
const PENNANT_STEP_M: float = 0.55
## Street props built in code (one mesh, yd_props.gdshader): laundry lines high across the street, a corner bufe with a
## lit drinks fridge, a stone cesme fountain beside the right hero terrace, warm bakery windows on the facades.
const PROPS_SHADER: String = "res://world/istanbul_yildirim/yd_props.gdshader"
const PROPS_GLOW: Dictionary = {"night": 2.0, "sunset": 0.5, "day": 0.35}
## warm tree uplights and terrace spills per hour: at noon (2026-12-08 phone day frame) they lit the crowns orange as if at night
const TREE_DAY_TINT: Color = Color(0.82, 0.74, 0.62)  ## the sunlit photo crowns read lime (as on Bogaz and Nisantasi): a dusty olive green; night keeps the photo
const UPLIGHT_TOD: Dictionary = {"night": 1.0, "sunset": 0.12, "day": 0.0}
const LAUNDRY_S: Array[float] = [104.0, 182.0, 246.0]
const LAUNDRY_H_M: float = 9.8
const CLOTH: Array[Color] = [Color(0.72, 0.7, 0.66), Color(0.35, 0.5, 0.7), Color(0.7, 0.15, 0.13), Color(0.82, 0.62, 0.18), Color(0.75, 0.42, 0.5), Color(0.2, 0.25, 0.45)]  ## sRGB design colours, converted at use (the vertex colour is linear: 0.9 read as near white, R4-CIT-02 / V4-LIG-03)
const CLOTH_TOD_K: Dictionary = {"day": 1.0, "sunset": 0.85, "night": 0.55}  ## the lamp-lit street doubles a sheet's light at night
const BUFE_S: float = 86.0  ## search start: ahead of the car at 10 s (near s 70)
const BUFE_NAME: String = "SEFA BÜFE"
const BAKERIES: Array = [[72.0, 1.0, "FIRIN"], [88.0, -1.0, "ODUN FIRINI"], [158.0, 1.0, "FIRIN · PASTANE"]]  ## s, side (+1 right), sign
## Night palette (lead 2026-12-08, docs/research/NFS_ASPHALT_STUDY_2026-12-08.md): one dominant colour per district.
## Yildirim = warm festoon light: amber bulbs strung on every bunting span (emissive only: this node keeps its UPLIGHTS
## light budget), and the street lamps, shop fills and Low lamp pools pulled to the same amber.
const FESTOON_COLOR := Color(1.0, 0.62, 0.28)
const FESTOON_EVERY: int = 2  ## a bulb on every second pennant sample (1.1 m)
const NIGHT_LIGHT: Dictionary = {"lamp_head": Color(1.0, 0.66, 0.34), "neon_fill": Color(1.0, 0.72, 0.42)}
const NIGHT_POOL_TINT: Color = Color(1.0, 0.6, 0.3)
const PENNANT_COLOURS: Array[Color] = [Color(0.7, 0.1, 0.1), Color(0.7, 0.62, 0.48), Color(0.85, 0.6, 0.1), Color(0.12, 0.35, 0.6), Color(0.15, 0.5, 0.28)]  ## sRGB design colours (converted to the linear vertex colour at use); round 5: the old set (white 0.92, read as linear) blew out in the sun and under the festoon bulbs as pale cut-out cards
const PENNANT_NIGHT_K: float = 0.73  ## albedo_color is sRGB: 0.73 is half the cloth light (linear 0.5); the amber festoon lights every flag at night

var cafes: Array[Transform3D] = []
var bollards: Array[Transform3D] = []
var _lamps: Array[Vector2] = []  ## xz of the layout street lamps, read on the first tree
var trees: Array[Transform3D] = []
var vistas: Array[Node3D] = []
var _lit_trees: Array[int] = []
var _spills: Array[Vector3] = []
var people: Array = []  ## [Transform3D, Color custom] per person
var bunting_spans: int = 0
var festoon_bulbs: int = 0
const LOW_LAMP_SCALE: float = 0.55
var props_built: Dictionary = {"laundry": 0, "bufe": 0, "cesme": 0, "bakery": 0}
var _hero: Array = []  ## [terrace centre, right (road to facade), along] per hero terrace
var cesme_at: Vector3 = Vector3.INF  ## the fountain's foot and the way its face looks (to the road), for the capture gate
var cesme_face: Vector3 = Vector3.ZERO
var _bufe_at: Vector3 = Vector3.INF  ## the kiosk has no collider, so _clear() does not see it: the cesme keeps CESME_BUFE_GAP_M off it
const CESME_BUFE_GAP_M: float = 4.0
var lamps_dimmed: int = 0
var seated: int = 0  ## cafe guests placed (High only)
var _done: bool = false
var _rng := RandomNumberGenerator.new()


func _physics_process(_delta: float) -> void:
	if CityBuilder.build_pending(self):  # a spread build is still adding the colliders this reads
		return
	if _done:
		return
	_done = true
	set_physics_process(false)
	await _go()
	CityBuilder.helper_end(self)  # the grid waits for this (CityBuilder.helpers_idle)


func _go() -> void:
	var track: Track = get_parent() as Track
	if track == null or track.length <= 0.0:
		return
	# A spread load gives the frame back between the steps (helper_pause_physics); a plain one never suspends.
	_vistas(track)
	await CityBuilder.helper_pause_physics(self)
	_street(track)
	await CityBuilder.helper_pause_physics(self)
	_terraces(track)
	await CityBuilder.helper_pause_physics(self)
	_people(track)
	await CityBuilder.helper_pause_physics(self)
	_bunting(track)
	await CityBuilder.helper_pause_physics(self)
	_props(track)
	await CityBuilder.helper_pause_physics(self)
	_build()
	if String(track.get("time_of_day")) == "night":
		_night_palette(track)


func _vistas(track: Track) -> void:
	if String(track.get("time_of_day")) == "day":
		return  # the cards are night art (black hills, lit windows): under a noon sky they read as a night skyline; the 3D vista carries the day end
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
		var glow: float = float(VISTA_GLOW.get(String(track.get("time_of_day")), 1.0))
		for mi: Node in root.find_children("*", "MeshInstance3D", true, false):
			if glow != 1.0:
				_boost_glow(mi as MeshInstance3D, glow)
			(mi as MeshInstance3D).visibility_range_begin = VISTA_NEAR_M
			(mi as MeshInstance3D).visibility_range_end = VISTA_FAR_M
			(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			(mi as MeshInstance3D).layers = ((mi as MeshInstance3D).layers & ~1) | (1 << 4)
		vistas.append(root)


func _boost_glow(mi: MeshInstance3D, k: float) -> void:
	for i: int in mi.mesh.get_surface_count():
		var m: ShaderMaterial = mi.get_active_material(i) as ShaderMaterial
		if m == null or m.get_shader_parameter("glow_energy") == null:
			continue
		var c: ShaderMaterial = m.duplicate() as ShaderMaterial
		c.set_shader_parameter("glow_energy", float(m.get_shader_parameter("glow_energy")) * k)
		mi.set_surface_override_material(i, c)


## Start straight: a plane tree every STREET_TREE_STEP_M on both pavements (staggered), at the first clear spot from the
## kerb outward, and one hero terrace per side in the camera's view, with bollards on the kerb and a warm interior spill.
func _street(track: Track) -> void:
	var n: int = 0
	var s: float = STREET_S[0]
	while s <= STREET_S[1]:
		for side: float in [1.0, -1.0]:
			var ss: float = fposmod(s + (0.0 if side > 0.0 else STREET_TREE_STEP_M * 0.5), track.length)
			var p: Vector3 = track.get_point_at(ss)
			var right: Vector3 = _flat_right(track, ss)
			var half: float = _kerb_out(track, ss, side)
			var off: float = half + TREE_ROAD_M + 0.1
			while off <= half + 3.2:
				var tp: Vector3 = p + right * side * off
				var ty: float = _ground(tp, p.y)
				if not is_nan(ty) and _off_road(track, tp, TREE_ROAD_M) and _clear(Vector3(tp.x, ty, tp.z), 0.35) and _lamp_clear(track, tp):
					trees.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * STREET_TREE_SCALE), Vector3(tp.x, ty, tp.z)))
					if n % TREE_UPLIGHT_EVERY == 0:
						_lit_trees.append(trees.size() - 1)
					n += 1
					break
				off += 0.3
		s += STREET_TREE_STEP_M
	for h: int in HERO_S.size():
		var side: float = 1.0 if h % 2 == 0 else -1.0
		var ss: float = fposmod(HERO_S[h], track.length)
		var p: Vector3 = track.get_point_at(ss)
		var right: Vector3 = _flat_right(track, ss) * side
		var along: Vector3 = Vector3.UP.cross(right)
		var half: float = _kerb_out(track, ss, side)
		var off: float = half + 6.0
		while off >= half + 1.8:  # nearest the facade first: the terrace sits against the cafe front
			var row: Array[Transform3D] = []
			for k: int in 3:
				var c: Vector3 = p + right * off + along * (float(k) - 1.0) * 2.0
				var gy: float = _ground(c, p.y)
				if is_nan(gy) or not _off_road(track, c, 1.2) or not _clear(Vector3(c.x, gy, c.z), CAFE_CLEAR_M):
					break
				row.append(Transform3D(Basis(Vector3.UP, atan2(-right.x, -right.z) + _rng.randf_range(-0.3, 0.3)), Vector3(c.x, gy, c.z)))
			if row.size() == 3:
				cafes.append_array(row)
				_hero.append([row[1].origin, right, along])
				_spills.append(row[1].origin + Vector3.UP * 2.6 + right * 0.8)
				var m: float = -3.6
				while m <= 3.6:
					var b: Vector3 = p + right * (half + 0.5) + along * m
					var by: float = _ground(b, p.y)
					if not is_nan(by) and _off_road(track, b, 0.4) and _clear(Vector3(b.x, by, b.z), 0.2):
						bollards.append(Transform3D(Basis(), Vector3(b.x, by, b.z)))
					m += BOLLARD_STEP_M
				break
			off -= 0.4


## Standing people: one or two beside every terrace set and, on the start straight, a loose line at the shop fronts.
func _people(track: Track) -> void:
	for c: Transform3D in cafes:
		for k: int in _rng.randi_range(1, 2):
			var off: Vector3 = Vector3(_rng.randf_range(-1.2, 1.2), 0.0, _rng.randf_range(-1.2, 1.2))
			if off.length() < 0.8:
				off = off.normalized() * 0.9 if off.length() > 0.01 else Vector3(0.9, 0.0, 0.0)
			_person(track, c.origin + off, -off)
	var s: float = STREET_S[0]
	while s <= STREET_S[1]:
		for side: float in [1.0, -1.0]:
			if _rng.randf() > 0.55:
				continue
			var ss: float = fposmod(s + _rng.randf_range(-1.5, 1.5), track.length)
			var p: Vector3 = track.get_point_at(ss)
			var right: Vector3 = _flat_right(track, ss) * side
			var at: Vector3 = p + right * (_kerb_out(track, ss, side) + _rng.randf_range(2.6, 3.6))
			var face: Vector3 = (right if _rng.randf() < 0.6 else -right).rotated(Vector3.UP, _rng.randf_range(-0.7, 0.7))
			_person(track, at, face)
		s += SHOPFRONT_STEP_M


func _person(track: Track, at: Vector3, face: Vector3) -> void:
	var gy: float = _ground(at, at.y)
	if is_nan(gy) or not _off_road(track, at, 0.6) or not _clear(Vector3(at.x, gy, at.z), 0.25):
		return
	face.y = 0.0
	face = face.normalized() if face.length() > 0.01 else Vector3.FORWARD
	var b := Basis(face.cross(Vector3.UP).normalized() * -1.0, Vector3.UP, face)
	people.append([Transform3D(b, Vector3(at.x, gy, at.z)), Color(float(_rng.randi_range(0, 7)) / 8.0, _rng.randf_range(0.93, 1.06), _rng.randf(), 0.0)])


func _emit_people(inv: Transform3D, end_m: float) -> void:
	if people.is_empty() or not ResourceLoader.exists(CROWD_ATLAS):
		return
	var look: Array = CROWD_TOD.get(String(get_parent().get("time_of_day")), CROWD_TOD["night"])
	var mat := ShaderMaterial.new()
	mat.shader = load(CROWD_SHADER) as Shader
	mat.set_shader_parameter("atlas", load(CROWD_ATLAS))
	mat.set_shader_parameter("tone", look[0])
	mat.set_shader_parameter("fill", float(look[1]))
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var xfs: Array[Transform3D] = []
	var data: Array[Color] = []
	for pp: Array in people:
		xfs.append(pp[0])
		data.append(pp[1])
	_emit("people", quad, xfs, inv, end_m, data, mat)


## Bunting across the start straight: each span runs between the facades it hits at BUNTING_H_M (or 5 m past the road
## edge where there is none), sags as a parabola, and carries small two-sided triangles in five cloth colours.
## One mesh for all spans: one draw.
func _bunting(track: Track) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var half: float = track.width * 0.5
	var night: bool = String(track.get("time_of_day")) == "night"
	var bulbs: Array[Vector3] = []
	for b: float in BUNTING_S:
		var ss: float = fposmod(b, track.length)
		var p: Vector3 = track.get_point_at(ss) + Vector3.UP * BUNTING_H_M
		var right: Vector3 = _flat_right(track, ss)
		var ends: Array[Vector3] = []
		for side: float in [-1.0, 1.0]:
			var to: Vector3 = p + right * side * (half + 9.0)
			var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(p, to, WORLD_MASK))
			ends.append((hit["position"] as Vector3) - right * side * 0.2 if not hit.is_empty() else p + right * side * (half + 5.0))
		var a: Vector3 = ends[0]
		var e: Vector3 = ends[1]
		var span: float = a.distance_to(e)
		var n: int = int(span / PENNANT_STEP_M)
		var along: Vector3 = (e - a).normalized()
		var prev: Vector3 = a
		for i: int in n + 1:
			var u: float = float(i) / float(n)
			var q: Vector3 = a.lerp(e, u) + Vector3.DOWN * BUNTING_SAG_M * 4.0 * u * (1.0 - u)
			if i > 0:  # the cord: a thin dark ribbon between samples
				_quad(st, prev, q, Vector3.DOWN * 0.03, Color(0.12, 0.1, 0.09))
				if i < n:
					var w: float = PENNANT_STEP_M * 0.38
					var col: Color = PENNANT_COLOURS[(i + int(b)) % PENNANT_COLOURS.size()].srgb_to_linear()
					var jit: float = fposmod(float(i) * 0.6180339 + b * 0.37, 1.0)  # each flag its own cloth shade, hang length and sway
					col = col * (0.82 + 0.3 * jit)
					_tri(st, q - along * w, q + along * w, q + Vector3.DOWN * (0.34 + 0.14 * jit) + along * (jit - 0.5) * 0.16, col)
					if night and i % FESTOON_EVERY == 1:
						bulbs.append(q + Vector3.DOWN * 0.08)
			prev = q
		bunting_spans += 1
	if not bulbs.is_empty():
		_festoon(bulbs)
	var mesh: ArrayMesh = st.commit()
	if mesh == null or mesh.get_surface_count() == 0:
		return
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.85
	if night:
		m.albedo_color = Color(PENNANT_NIGHT_K, PENNANT_NIGHT_K, PENNANT_NIGHT_K)
	var mi := MeshInstance3D.new()
	mi.name = "bunting"
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 260.0
	mi.layers = (mi.layers & ~1) | (1 << 4)
	mi.transform = global_transform.affine_inverse()
	add_child(mi)


## The festoon bulbs of all spans: one MultiMesh of small emissive spheres, one draw.
func _festoon(pts: Array[Vector3]) -> void:
	var bulb := SphereMesh.new()
	bulb.radius = 0.06
	bulb.height = 0.13
	bulb.radial_segments = 8
	bulb.rings = 4
	var m := StandardMaterial3D.new()
	m.albedo_color = FESTOON_COLOR
	m.emission_enabled = true
	m.emission = FESTOON_COLOR
	m.emission_energy_multiplier = 5.0
	bulb.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = bulb
	mm.instance_count = pts.size()
	var inv: Transform3D = global_transform.affine_inverse()
	for i: int in pts.size():
		mm.set_instance_transform(i, Transform3D(Basis(), inv * pts[i]))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "festoon_bulbs"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 260.0
	mmi.layers = (mmi.layers & ~1) | (1 << 4)  # as the bunting: out of the road mirror pass
	add_child(mmi)
	festoon_bulbs = pts.size()


func _night_palette(track: Track) -> void:
	for l: Node in track.get_node("Lighting").get_children():
		if l is Light3D:
			var src: String = String(l.name).rsplit("_", true, 1)[0]
			if NIGHT_LIGHT.has(src):
				(l as Light3D).light_color = NIGHT_LIGHT[src]
	var pools: GeometryInstance3D = track.find_child("LampPools_warm", true, false) as GeometryInstance3D
	if pools != null:
		(pools.material_override as ShaderMaterial).set_shader_parameter("tint", NIGHT_POOL_TINT)


func _props(track: Track) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_laundry(st, track)
	# release: the kiosk, the fountain and the bakery fronts are flat-colour boxes that read as placeholders (red team CG3)
	var mesh: ArrayMesh = st.commit()
	if mesh == null or mesh.get_surface_count() == 0:
		return
	var m := ShaderMaterial.new()
	m.shader = load(PROPS_SHADER) as Shader
	m.set_shader_parameter("glow", float(PROPS_GLOW.get(String(track.get("time_of_day")), 2.0)))
	var mi := MeshInstance3D.new()
	mi.name = "street_props"
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # small clutter: no shadow pass (High day budget)
	mi.visibility_range_end = 260.0
	mi.layers = (mi.layers & ~1) | (1 << 4)
	mi.transform = global_transform.affine_inverse()
	add_child(mi)


## The facade point at height y above the line, looking from the road centre outward; NAN-free: null when none.
func _facade(track: Track, s: float, side: float, y: float) -> Variant:
	var p: Vector3 = track.get_point_at(s) + Vector3.UP * y
	var right: Vector3 = _flat_right(track, s) * side
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + right * (track.width * 0.5 + 12.0), WORLD_MASK))
	if hit.is_empty():
		return null
	var at: Vector3 = hit["position"]
	if Vector2(at.x - p.x, at.z - p.z).length() < track.width * 0.5 + 2.2:  # a parked car or a kerb prop, not a facade
		return null
	return at


func _laundry(st: SurfaceTool, track: Track) -> void:
	for ls: float in LAUNDRY_S:
		var s: float = fposmod(ls, track.length)
		var a: Variant = _facade(track, s, -1.0, LAUNDRY_H_M)
		var e: Variant = _facade(track, s + 3.0, 1.0, LAUNDRY_H_M - 0.6)  # strung a little askew, as from window to window
		if a == null or e == null:
			continue
		var span: float = (a as Vector3).distance_to(e)
		var along: Vector3 = ((e as Vector3) - (a as Vector3)).normalized()
		var fwd: Vector3 = along.cross(Vector3.UP).normalized()
		var prev: Vector3 = a
		var x: float = 0.0
		while x < span:
			var step: float = minf(0.5, span - x)
			var q: Vector3 = (a as Vector3).lerp(e, (x + step) / span) + Vector3.DOWN * 0.7 * 4.0 * ((x + step) / span) * (1.0 - (x + step) / span)
			YdMesh.quad(st, prev, q, q + Vector3.DOWN * 0.025, prev + Vector3.DOWN * 0.025, fwd, Color(0.6, 0.6, 0.57).srgb_to_linear() * float(CLOTH_TOD_K.get(String(track.get("time_of_day")), 1.0)))
			prev = q
			x += step
		x = _rng.randf_range(0.8, 1.6)
		while x < span - 1.0:
			var w: float = _rng.randf_range(0.45, 0.9)
			var h: float = _rng.randf_range(0.5, 1.1)
			var u: float = x / span
			var top: Vector3 = (a as Vector3).lerp(e, u) + Vector3.DOWN * 0.7 * 4.0 * u * (1.0 - u)
			var col: Color = CLOTH[_rng.randi() % CLOTH.size()].srgb_to_linear() * float(CLOTH_TOD_K.get(String(track.get("time_of_day")), 1.0))
			col.a = 1.0
			YdMesh.quad(st, top, top + along * w, top + along * w + Vector3.DOWN * h, top + Vector3.DOWN * h, fwd, col)
			x += w + _rng.randf_range(0.15, 0.9)
		props_built["laundry"] += 1


func _bufe(st: SurfaceTool, track: Track) -> void:
	var ds: float = 0.0
	while ds <= 42.0:  # from BUFE_S onward, both sides: the first stretch of pavement wide and free enough
		for side: float in [1.0, -1.0]:
			var s: float = fposmod(BUFE_S + ds, track.length)
			var p: Vector3 = track.get_point_at(s)
			var right: Vector3 = _flat_right(track, s) * side
			var along: Vector3 = Vector3.UP.cross(right)
			var off: float = track.width * 0.5 + 4.2
			while off >= track.width * 0.5 + 1.9:
				var c: Vector3 = p + right * off
				var gy: float = _ground(c, p.y)
				if not is_nan(gy) and _off_road(track, c, 1.1) and _clear(Vector3(c.x, gy, c.z), 0.45) 						and _clear(Vector3(c.x, gy, c.z) + along * 0.8, 0.4) and _clear(Vector3(c.x, gy, c.z) - along * 0.8, 0.4):
					c.y = gy
					_bufe_at = c
					_kiosk(st, c, along, right)
					props_built["bufe"] = 1
					return
				off -= 0.3
		ds += 3.0


func _kiosk(st: SurfaceTool, c: Vector3, ax: Vector3, az: Vector3) -> void:
	var front: Vector3 = c - az * 0.98  # face toward the road
	YdMesh.box(st, c, ax, az, 2.4, 1.9, 2.5, Color(0.36, 0.5, 0.42))
	YdMesh.box(st, c + Vector3.UP * 2.5, ax, az, 3.0, 2.5, 0.18, Color(0.62, 0.12, 0.1))
	var up := Vector3.UP
	YdMesh.quad(st, front - ax * 1.2 + up * 2.05, front + ax * 1.2 + up * 2.05, front + ax * 1.2 + up * 2.45, front - ax * 1.2 + up * 2.45, -az, Color(0.72, 0.1, 0.08), 0.35)
	var g: Vector3 = front - ax * 0.65 - az * 0.01  # the drinks fridge
	YdMesh.quad(st, g - ax * 0.45 + up * 0.15, g + ax * 0.45 + up * 0.15, g + ax * 0.45 + up * 1.85, g - ax * 0.45 + up * 1.85, -az, Color(0.82, 0.9, 1.0), 1.0)
	var bottle: Array[Color] = [Color(0.8, 0.12, 0.1), Color(0.95, 0.55, 0.1), Color(0.2, 0.6, 0.25), Color(0.4, 0.22, 0.1), Color(0.9, 0.85, 0.75)]
	for k: int in 4:
		for j: int in 5:
			var b: Vector3 = g - az * 0.01 + ax * (-0.36 + 0.18 * float(j)) + up * (0.35 + 0.4 * float(k))
			YdMesh.quad(st, b - ax * 0.05, b + ax * 0.05, b + ax * 0.05 + up * 0.26, b - ax * 0.05 + up * 0.26, -az, bottle[(j + k) % bottle.size()], 0.7)
	var w: Vector3 = front + ax * 0.55 - az * 0.01  # the counter hatch, lit inside
	YdMesh.quad(st, w - ax * 0.5 + up * 0.95, w + ax * 0.5 + up * 0.95, w + ax * 0.5 + up * 1.85, w - ax * 0.5 + up * 1.85, -az, Color(0.95, 0.72, 0.45), 0.6)
	YdMesh.box(st, w - az * 0.2 + up * 0.9, ax, az, 1.2, 0.4, 0.06, Color(0.5, 0.48, 0.45))
	_sign(BUFE_NAME, front - az * 0.03 + up * 2.25, -az, Color(1.0, 0.95, 0.85), 0.0042)


func _cesme(st: SurfaceTool, track: Track) -> void:
	if _hero.is_empty():
		return
	var h: Array = _hero[0]
	var right: Vector3 = h[1]
	var along: Vector3 = h[2]
	for k: float in [4.0, -4.0, 4.8, -4.8, 5.6, -5.6, 6.4, -6.4, 7.2, -7.2, 8.0, -8.0, 9.0, -9.0, 10.0, -10.0, 11.0, -11.0]:
		var c: Vector3 = (h[0] as Vector3) + along * k
		if Vector2(c.x - _bufe_at.x, c.z - _bufe_at.z).length() < CESME_BUFE_GAP_M:
			continue  # districts-art 2026-12-10: the Low night frame showed the fountain buried in the kiosk
		var gy: float = _ground(c, c.y)
		if is_nan(gy) or not _off_road(track, c, 1.0) or not _clear(Vector3(c.x, gy, c.z), 0.45):
			continue
		c.y = gy
		var stone := Color(0.74, 0.7, 0.62)
		var up := Vector3.UP
		var back: Vector3 = c + right * 0.55
		YdMesh.box(st, back, along, right, 2.4, 0.6, 2.8, stone, 0.16)  # floodlit stone: reads warm between the lamp pools
		var face: Vector3 = back - right * 0.31
		YdMesh.quad(st, face - along * 0.55 + up * 0.7, face + along * 0.55 + up * 0.7, face + along * 0.55 + up * 2.0, face - along * 0.55 + up * 2.0, -right, Color(0.3, 0.28, 0.25))
		for i: int in 6:  # the pointed arch over the niche
			var a0: float = PI * float(i) / 6.0
			var a1: float = PI * float(i + 1) / 6.0
			var o: Vector3 = face + up * 2.0
			YdMesh.tri(st, o, o + along * cos(a0) * 0.55 + up * sin(a0) * 0.45, o + along * cos(a1) * 0.55 + up * sin(a1) * 0.45, -right, Color(0.3, 0.28, 0.25))
		YdMesh.quad(st, face - along * 0.5 + up * 2.5, face + along * 0.5 + up * 2.5, face + along * 0.5 + up * 2.72, face - along * 0.5 + up * 2.72, -right, Color(0.86, 0.82, 0.72))
		YdMesh.box(st, back + up * 2.8, along, right, 2.8, 0.85, 0.22, stone.darkened(0.1))
		YdMesh.hip_roof(st, back + up * 3.02, along, right, 2.8, 0.85, 0.35, Color(0.45, 0.47, 0.5))
		YdMesh.box(st, c - right * 0.15, along, right, 1.7, 0.65, 0.5, stone.darkened(0.15), 0.1)
		YdMesh.box(st, face - right * 0.12 + up * 1.05, along, right, 0.08, 0.25, 0.08, Color(0.7, 0.55, 0.25))
		for m: float in [-1.8, -0.6, 0.6, 1.8]:
			var b: Vector3 = c - right * 1.5 + along * m
			var by: float = _ground(b, c.y)
			if not is_nan(by) and _off_road(track, b, 0.4):
				bollards.append(Transform3D(Basis(), Vector3(b.x, by, b.z)))
		cesme_at = c
		cesme_face = -right
		props_built["cesme"] = 1
		return


func _bakeries(st: SurfaceTool, track: Track) -> void:
	for bk: Array in BAKERIES:
		var s: float = fposmod(float(bk[0]), track.length)
		var side: float = float(bk[1])
		var at: Variant = _facade(track, s, side, 1.6)
		if at == null:
			continue
		var right: Vector3 = _flat_right(track, s) * side
		var along: Vector3 = Vector3.UP.cross(right)
		var gy: float = _ground((at as Vector3) - right * 0.6, track.get_point_at(s).y)
		if is_nan(gy):
			continue
		var f: Vector3 = Vector3((at as Vector3).x, gy, (at as Vector3).z)
		var up := Vector3.UP
		var q: Array = [[0.05, 1.65, 0.45, 2.55, Color(0.25, 0.14, 0.08), 0.0], [0.07, 1.5, 0.55, 2.42, Color(0.85, 0.6, 0.36), 0.5]]  # window glow; 1.0 read as a white slab at night
		for r: Array in q:
			var o: Vector3 = f - right * float(r[0])
			YdMesh.quad(st, o - along * float(r[1]) + up * float(r[2]), o + along * float(r[1]) + up * float(r[2]), o + along * float(r[1]) + up * float(r[3]), o - along * float(r[1]) + up * float(r[3]), -right, r[4], r[5])
		for row: float in [1.05, 1.6]:  # loaves and simit on the window shelves
			for j: int in 7:
				var l: Vector3 = f - right * 0.09 + along * (-1.2 + 0.4 * float(j)) + up * row
				YdMesh.quad(st, l - along * 0.15, l + along * 0.15, l + along * 0.15 + up * 0.16, l - along * 0.15 + up * 0.16, -right, Color(0.85, 0.55, 0.25), 0.55)
		var sb: Vector3 = f - right * 0.06
		YdMesh.quad(st, sb - along * 1.8 + up * 2.7, sb + along * 1.8 + up * 2.7, sb + along * 1.8 + up * 3.3, sb - along * 1.8 + up * 3.3, -right, Color(0.45, 0.08, 0.06), 0.15)
		_sign(String(bk[2]), sb - right * 0.03 + up * 3.0, -right, Color(1.0, 0.84, 0.5), 0.005)
		_vitrine(st, f - right * 0.1, right, along)
		props_built["bakery"] += 1


## Kerb-level bakery vitrine in front of the window: a dark wood counter, a lit glass case with three shelves of loaves,
## simit and pide, 0.55 m deep out onto the pavement (YdMesh: COLOR albedo, UV.x self-lit share).
func _vitrine(st: SurfaceTool, f: Vector3, right: Vector3, along: Vector3) -> void:
	var out: Vector3 = -right
	var c: Vector3 = f + out * 0.3
	YdMesh.box(st, c, along, out, 2.2, 0.55, 0.7, Color(0.22, 0.12, 0.07), 0.0, 0.0)  # counter body
	YdMesh.box(st, c + Vector3.UP * 0.7, along, out, 2.2, 0.55, 0.05, Color(0.75, 0.6, 0.42), 0.2, 0.0)  # worktop
	var g: Vector3 = c + Vector3.UP * 0.75
	YdMesh.quad(st, g + out * 0.27 - along * 1.08, g + out * 0.27 + along * 1.08, g + out * 0.27 + along * 1.08 + Vector3.UP * 0.75,
		g + out * 0.27 - along * 1.08 + Vector3.UP * 0.75, out, Color(0.55, 0.4, 0.26), 0.12)  # warm lit glass front (0.35 burnt white at night)
	var bread: Array[Color] = [Color(0.82, 0.52, 0.22), Color(0.7, 0.4, 0.16), Color(0.9, 0.66, 0.34)]
	for row: int in 3:
		var y: float = 0.78 + 0.24 * float(row)
		YdMesh.box(st, c + Vector3.UP * y, along, out, 2.05, 0.45, 0.02, Color(0.9, 0.85, 0.75), 0.3, 0.0)  # lit shelf
		for j: int in 9:
			var l: Vector3 = c + Vector3.UP * (y + 0.02) + along * (-0.92 + 0.23 * float(j)) + out * _rng.randf_range(-0.08, 0.08)
			var w: float = 0.18 if row != 1 else 0.14
			YdMesh.box(st, l, along, out, w, 0.12, 0.08 if row != 1 else 0.05, bread[(j + row) % 3], 0.3, 0.0)


func _sign(text: String, at: Vector3, facing: Vector3, col: Color, px: float) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 64
	l.pixel_size = px
	l.modulate = col
	l.outline_size = 0
	l.shaded = false
	l.double_sided = false
	l.visibility_range_end = 120.0
	var z: Vector3 = facing.normalized()
	l.transform = global_transform.affine_inverse() * Transform3D(Basis(Vector3.UP.cross(z).normalized(), Vector3.UP, z), at)
	add_child(l)


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	var n: Vector3 = (b - a).cross(c - a).normalized()
	for v: Vector3 in [a, b, c]:
		st.set_color(col)
		st.set_normal(n)
		st.add_vertex(v)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, down: Vector3, col: Color) -> void:
	_tri(st, a, b, b + down, col)
	_tri(st, a, b + down, a + down, col)


func _flat_right(track: Track, s: float) -> Vector3:
	var t: Vector3 = track.get_tangent_at(s)
	t.y = 0.0
	return t.normalized().cross(Vector3.UP)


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
			if not is_nan(ty) and _off_road(track, tp, TREE_CROWN_M) and _clear(Vector3(tp.x, ty, tp.z), 0.3) and _lamp_clear(track, tp):
				trees.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * TREE_SCALE), Vector3(tp.x, ty, tp.z)))
		# stone bollards on the kerb line in front of the terrace
		var side_of: float = 1.0 if (sign_at - road).dot(_flat_right(track, s)) > 0.0 else -1.0
		var kerb: float = dist - _kerb_out(track, s, side_of) - 0.45
		if kerb < 3.2:
			continue
		var m: float = -3.6
		while m <= 3.6:
			var b: Vector3 = sign_at + out * kerb + along * m
			var by: float = _ground(b, road.y)
			if not is_nan(by) and _off_road(track, b, 0.5) and _clear(Vector3(b.x, by, b.z), 0.2):
				bollards.append(Transform3D(Basis(), Vector3(b.x, by, b.z)))
			m += BOLLARD_STEP_M


## The terrace, cesme and shop-front rows each lay their own bollards: where two rows meet, a post stands twice 0.2-0.5 m apart.
static func _one_per_spot(spots: Array[Transform3D]) -> Array[Transform3D]:
	var kept: Array[Transform3D] = []
	for t: Transform3D in spots:
		var dup: bool = false
		for k: Transform3D in kept:
			if k.origin.distance_squared_to(t.origin) < 0.81:  # 0.9 m: the row step is 1.8 m
				dup = true
				break
		if not dup:
			kept.append(t)
	return kept


func _build() -> void:
	var inv: Transform3D = global_transform.affine_inverse()
	var low: bool = Settings.get_preset_id() == "low"
	var end_m: float = CAFE_RANGE_M[1] if low else CAFE_RANGE_M[0]
	if low:
		_dim_lamps()
	_emit("cafe", StreetProps._mesh_of(CAFE), cafes, inv, end_m)
	_emit("bollard", StreetProps._mesh_of(BOLLARD), _one_per_spot(bollards), inv, end_m)
	if Settings.get_preset_id() == "high":
		_seated(inv, end_m)
	_emit_people(inv, PEOPLE_RANGE_M[1] if low else PEOPLE_RANGE_M[0])
	for i: int in (mini(_spills.size(), 2) if low else _spills.size()):  # the lit kahvehane interior spilling onto its terrace; Low keeps two (230k)
		_light("terrace_spill_%d" % i, _spills[i], 3.0, 9.0, inv)
	var tree_data: Array[Color] = []
	for i: int in trees.size():
		tree_data.append(Color(0.5 * float(i % 2), 0.0, 0.0, 0.0))
	var tree_mat: ShaderMaterial = Greenery.tinted_photo_material("plane", TREE_DAY_TINT)
	tree_mat.set_shader_parameter("translucency", 0.35)
	_emit("trees", Greenery._photo_mesh("plane"), trees, inv, 220.0, tree_data, tree_mat, true)
	var lights: int = 0
	for i: int in _lit_trees:  # warm light washing up into the crown, as the concept's square tree
		if i >= trees.size() or lights >= UPLIGHTS - _spills.size():
			continue
		_light("tree_uplight_%d" % lights, trees[i].origin + Vector3.UP * 0.6, 2.2, 7.5, inv)
		lights += 1


func _seated(inv: Transform3D, end_m: float) -> void:
	var by_fig: Array = []
	for i: int in SEATED.size():
		by_fig.append([] as Array[Transform3D])
	for c: Transform3D in cafes:
		for side: float in [1.0, -1.0]:
			if _rng.randf() > SEAT_FILL:
				continue
			# Turned toward the table centre explicitly (the figure faces -Z): the set's own basis left guests facing away.
			var seat: Vector3 = c * Vector3(0.0, 0.0, SEAT_Z_M * side)
			var to_table: Vector3 = c.origin - seat
			to_table.y = 0.0
			var b: Basis = Basis.looking_at(to_table.normalized(), Vector3.UP)
			(by_fig[_rng.randi() % SEATED.size()] as Array[Transform3D]).append(Transform3D(b, Vector3(seat.x, c.origin.y, seat.z)))
	var night: bool = String(get_parent().get("time_of_day")) != "day"
	var mat := ShaderMaterial.new()  # same look as the standing street-life figures
	mat.shader = load("res://shaders/crowd_figure.gdshader") as Shader
	mat.set_shader_parameter("tone", Vector3(0.9, 0.88, 0.85) if night else Vector3.ONE)
	mat.set_shader_parameter("fill", 0.06 if night else 0.0)
	for i: int in SEATED.size():
		var xfs: Array[Transform3D] = by_fig[i]
		if xfs.is_empty() or not ResourceLoader.exists(SEATED_DIR % SEATED[i]):
			continue
		seated += xfs.size()
		_emit("seated_" + SEATED[i], StreetProps._mesh_of(SEATED_DIR % SEATED[i]), xfs, inv, end_m, [], mat)  # no shadow pass: High day budget


## Low night: the street lamp spots 3-5 m from the shop fronts burnt the cream fronts, awnings and piers to flat
## white at the left kerb (p6 kerb_night_low); the baked lamp pools keep the road lit.
func _dim_lamps() -> void:
	var lighting: Node = get_parent().get_node_or_null("Lighting")
	if lighting == null:
		return
	for l: Node in lighting.get_children():
		if l is Light3D and String(l.name).begins_with("lamp_head"):
			(l as Light3D).light_energy *= LOW_LAMP_SCALE
			lamps_dimmed += 1


func _light(n: String, at: Vector3, energy: float, rng: float, inv: Transform3D) -> void:
	var k: float = float(UPLIGHT_TOD.get(String(get_parent().get("time_of_day")), 1.0))
	if k <= 0.0:
		return
	energy *= k
	var l := OmniLight3D.new()
	l.name = n
	l.light_color = Color(1.0, 0.72, 0.42)
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = false
	l.position = inv * at
	add_child(l)


## One MultiMesh per EMIT_CELL_M square: visibility_range is measured from each instance's AABB centre, so one
## MultiMesh spread over the whole map was culled everywhere (the pass 2 and 3 terraces never drew).
func _emit(tag: String, mesh: Mesh, xfs: Array[Transform3D], inv: Transform3D, end_m: float, data: Array[Color] = [],
		mat: Material = null, shadows: bool = false) -> void:
	if mesh == null or xfs.is_empty():
		return
	var cells: Dictionary = {}
	for i: int in xfs.size():
		var o: Vector3 = xfs[i].origin
		var k := Vector2i(floori(o.x / EMIT_CELL_M), floori(o.z / EMIT_CELL_M))
		if not cells.has(k):
			cells[k] = []
		(cells[k] as Array).append(i)
	for k: Vector2i in cells:
		var ids: Array = cells[k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = not data.is_empty()
		mm.mesh = mesh
		mm.instance_count = ids.size()
		var lo := Vector3.INF
		var hi := -Vector3.INF
		for j: int in ids.size():
			var xf: Transform3D = inv * xfs[int(ids[j])]
			mm.set_instance_transform(j, xf)
			if not data.is_empty():
				mm.set_instance_custom_data(j, data[int(ids[j])])
			lo = lo.min(xf.origin)
			hi = hi.max(xf.origin)
		if mat != null:  # the billboard cards: the quad's own AABB does not cover a turned card
			mm.custom_aabb = AABB(lo - Vector3(1.0, 0.5, 1.0), hi - lo + Vector3(2.0, 3.0, 2.0))
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "%s_%d_%d" % [tag, k.x, k.y]
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.visibility_range_end = end_m
		if not shadows:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.layers = (mmi.layers & ~1) | (1 << 4)
		add_child(mmi)


## Distance from the line to the real kerb on one side (track.get_kerb_span), not track.width * 0.5: the road is wider than the scene's width.
func _kerb_out(track: Track, s: float, side: float) -> float:
	var span: Vector2 = track.get_kerb_span(s)
	return span.y if side > 0.0 else -span.x


## True when pos stands more than margin outside the real kerb, measured to the nearest line sample.
func _off_road(track: Track, pos: Vector3, margin: float) -> bool:
	var s: float = track.get_progress(pos)
	var c: Vector3 = track.get_point_at(s)
	var lat: float = Vector3(pos.x - c.x, 0.0, pos.z - c.z).dot(_flat_right(track, s))
	var span: Vector2 = track.get_kerb_span(s)
	return lat > span.y + margin or lat < span.x - margin


func _ground(pos: Vector3, ref_y: float) -> float:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var at := Vector3(pos.x, ref_y, pos.z)  # from the street's grade: the sign anchors sit 3.6 m up on the fascia
	var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.2, at + Vector3.DOWN * 2.5, WORLD_MASK))
	if hit.is_empty():
		return NAN
	var y: float = (hit["position"] as Vector3).y
	return y if absf(y - ref_y) < 1.2 else NAN


## False when a street lamp of the layout stands inside the crown a tree at pos would grow (the lamps have no collider to _clear against).
func _lamp_clear(track: Track, pos: Vector3) -> bool:
	if _lamps.is_empty():
		var lay: Variant = JSON.parse_string(FileAccess.get_file_as_string(String(track.get(LAYOUT_KEY))))
		for d: Dictionary in (lay as Dictionary).get("instances", []) if lay is Dictionary else []:
			if String(d.get("category", "")) == "lamp":
				var lp: Array = d["position"]
				_lamps.append(Vector2(float(lp[0]), float(lp[2])))
		_lamps.append(Vector2(INF, INF))  # a marker: the layout is read once, also when it holds no lamp
	for l: Vector2 in _lamps:
		if l.distance_to(Vector2(pos.x, pos.z)) < LAMP_TREE_CLEAR_M:
			return false
	return true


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

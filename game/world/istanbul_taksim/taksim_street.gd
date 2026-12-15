extends Node3D
## Taksim street surface (owner fix 2026-12-07, concept 03): Istiklal is a wet sett-paved pedestrian street.
##  - the road surfaces (M_Asphalt in the road GLB) become granite setts on the same wet road shader: a Taksim copy of
##    M_Cobble (cobblestone_floor_08, Poly Haven CC0) with the road AO map, named M_Cobble so RaceScene's mirror and
##    TimeOfDay's wet-road pass treat it as road
##  - the painted lane lines and arrows (markings_*) are hidden
##  - the low concrete kerb wall (structure_*) is hidden; its colliders stay, so the gameplay is unchanged, and black
##    cast-iron bollards every BOLLARD_STEP_M with a sagging chain stand along it (taksim_kerb_runs.json)
## Runs on the track's ready signal, after CityBuilder built the road and before RaceScene collects the road materials.

const RUNS: String = "res://world/istanbul_taksim/taksim_kerb_runs.json"
const SETTS: String = "res://assets/textures/cc0/cobblestone_floor_08/"
const SETT_TILE_M: float = 1.04  ## 2.6 drew 35-40 cm toy setts next to the car at speed (lead, taksim_speed 2026-12-08); 2.5x denser = 10-15 cm stones
const BOLLARD_STEP_M: float = 2.0
const BOLLARD_KERB_M: float = 0.8  ## past the real kerb, on the wall line (kerb_runs.py median 7.10 on the 12.6 m road): a fixed 7.1 m from the track line stood on the road where the road is off-centre
const BOLLARD_FOOT_M: float = 0.15  ## the wall's foot above the centre line
const CHUNK_M: float = 20.0
const MARKINGS_SINK_M: float = 0.3
## wet_asphalt near_guard_m: no mirrored shop-front bars in front of a low camera (lead 2026-12-08, owner: no columns)
const NEAR_GUARD_M: float = 16.0
const RANGE_M: Dictionary = {"high": 40.0, "medium": 40.0, "low": 35.0}
const SEGS: Dictionary = {"high": 6, "medium": 6, "low": 6}
## (radius, height) up the post, cast-iron Belle Epoque type: foot ring, shaft, collar, dome cap, ball finial
const PROFILE: Array = [[0.13, 0.0], [0.13, 0.07], [0.095, 0.11], [0.085, 0.55], [0.1, 0.6], [0.1, 0.66], [0.08, 0.7],
	[0.085, 0.78], [0.06, 0.86], [0.03, 0.9], [0.045, 0.93], [0.03, 0.97], [0.0, 0.98]]
const CHAIN_Y: float = 0.63
const CHAIN_SAG: float = 0.14
const CHAIN_R: float = 0.016
## Rope gaps (lead 2026-12-08: the barrier read as a race event): one open bay at each first-row block's door (its
## front centre, the layout's building origin) and at each cafe terrace, so the ropes run in short segments.
const LAYOUT: String = "res://assets/world/istanbul_taksim/istanbul_taksim_layout.json"
const SHOPS: Script = preload("res://world/istanbul_taksim/taksim_shops.gd")
const FRONT_MIN_M: float = 7.0  ## taksim_dressing.gd FRONT_MIN_M / FRONT_MAX_M: first-row fronts
const FRONT_MAX_M: float = 13.0
const TERRACE_GAP_BAYS: int = 2

var bollards: int = 0  ## for tests
var cobbled: int = 0  ## road surfaces swapped
var hidden_markings: int = 0
var hidden_walls: int = 0
var rope_gaps: int = 0  ## open bays (post, no chain), for tests


func _ready() -> void:
	var p: Node = get_parent()
	if p is CityBuilder and (p as CityBuilder).spread_build and not (p as CityBuilder).is_built:
		CityBuilder.after_built(self, _build)
	elif p != null and not p.is_node_ready():
		p.ready.connect(_build, CONNECT_ONE_SHOT)
	else:
		call_deferred("_build")


func _build() -> void:
	var track: Track = get_parent() as Track
	if track == null or track.length <= 0.0:
		return
	var preset: String = Settings.get_preset_id()
	var road: Node = track.find_child("Road", true, false)
	if road != null:
		_resurface(road)
	_place_bollards(track, preset)
	print("[TAKSIM_STREET] cobbled=%d markings_hidden=%d walls_hidden=%d bollards=%d rope_gaps=%d preset=%s" % [cobbled, hidden_markings, hidden_walls, bollards, rope_gaps, preset])


func _resurface(road: Node) -> void:
	var setts: ShaderMaterial = null
	for n: Node in road.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		var nm: String = String(mi.name)
		if nm.begins_with("markings"):
			# sunk under the setts (depth-hidden) instead of hidden: hiding the markings, by visible = false or layers = 0,
			# raised the High night peak from ~360k to 452-483k prims over five A/B captures (cause not isolated)
			mi.position.y -= MARKINGS_SINK_M
			hidden_markings += 1
			continue
		if nm.begins_with("structure"):
			mi.layers = 0  # not drawn, the StaticBody3D children keep colliding
			hidden_walls += 1
			continue
		if mi.mesh == null:
			continue
		for s: int in mi.mesh.get_surface_count():
			var m: Material = mi.get_surface_override_material(s)
			if m == null:
				m = mi.mesh.surface_get_material(s)
			if m == null or m.resource_name != "M_Asphalt":
				continue
			if setts == null:
				setts = _setts(m as ShaderMaterial)
			mi.set_surface_override_material(s, setts)
			cobbled += 1


## The Taksim sett material: the library's wet cobble recipe, set explicitly (duplicate() loses shader parameters under
## the headless dummy renderer), plus the road's AO map from the asphalt it replaces.
func _setts(asphalt: ShaderMaterial) -> ShaderMaterial:
	var lib: ShaderMaterial = MaterialLibrary.get_material("M_Cobble", "taksim_road") as ShaderMaterial
	var sm := ShaderMaterial.new()
	sm.resource_name = "M_Cobble"
	sm.shader = lib.shader if lib != null and lib.shader != null else load("res://shaders/wet_asphalt.gdshader") as Shader
	if lib != null:
		for p: Dictionary in sm.shader.get_shader_uniform_list():
			var v: Variant = lib.get_shader_parameter(p["name"])
			if v != null:
				sm.set_shader_parameter(p["name"], v)
	sm.set_shader_parameter("albedo_tex", load(SETTS + "basecolor.jpg"))
	sm.set_shader_parameter("normal_tex", load(SETTS + "normal.jpg"))
	sm.set_shader_parameter("roughness_tex", load(SETTS + "roughness.jpg"))
	sm.set_shader_parameter("tile_metres", SETT_TILE_M)
	sm.set_shader_parameter("tint", Color(0.82, 0.8, 0.78))  # a touch darker than the Galata setts: a dense wet avenue
	sm.set_shader_parameter("dry_detail", 0.0)
	sm.set_shader_parameter("anti_tile", 0.0)
	sm.set_shader_parameter("wetness", 1.0)
	if asphalt != null:
		for k: String in ["ao_tex", "ao_world_rect", "ao_strength", "puddle_level", "rain_intensity"]:
			var v2: Variant = asphalt.get_shader_parameter(k)
			if v2 != null:
				sm.set_shader_parameter(k, v2)
	sm.set_shader_parameter("specular_scale", 1.0)
	sm.set_shader_parameter("near_guard_m", NEAR_GUARD_M)
	# This node builds after the track's own hour pass (its _build waits for the parent's _ready), so by day these setts kept the
	# wet night recipe above (wetness 1, specular 1): a polished sheet that threw the sun back as a gold glare (A/B 2026-12-11).
	var city: CityBuilder = get_parent() as CityBuilder
	# Sunset too (2026-12-14): the same wet recipe drew a white pool of sun and lamp light on the dry evening road.
	if city != null and city.time_of_day != TimeOfDay.NIGHT:
		TimeOfDay.preset(city.time_of_day, city.weather).for_track(city.scene_file_path).tune_material(sm)
	return sm


func _place_bollards(track: Track, preset: String) -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(RUNS))
	if not data is Dictionary:
		return
	var mesh: ArrayMesh = _bollard_mesh(int(SEGS.get(preset, 8)), true)
	var post_mesh: ArrayMesh = _bollard_mesh(int(SEGS.get(preset, 8)), false)
	var doors: Array = _door_offsets(track)
	var mat := StandardMaterial3D.new()
	mat.resource_name = "M_Bollard_Iron"
	mat.albedo_color = Color(0.02, 0.02, 0.022)
	mat.metallic = 0.2  # 0.65 mirrored the sunlit facades: the posts read cream on High by day
	mat.roughness = 0.4  # painted wet cast iron: a soft glint on the domes, black by day
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var range_m: float = float(RANGE_M.get(preset, 70.0))
	var by_chunk: Dictionary = {}
	for r: Array in data["runs"]:
		var side: float = float(r[0])
		var s: float = maxf(float(r[1]), 0.0)
		var s1: float = minf(float(r[2]), track.length - 0.5)
		while s < s1:
			var c: Vector3 = track.get_point_at(s)
			var t: Vector3 = track.get_tangent_at(s)
			t = Vector3(t.x, 0.0, t.z).normalized()
			var right := Vector3(-t.z, 0.0, t.x)
			var nxt: Vector3 = track.get_point_at(s + BOLLARD_STEP_M) + _right_at(track, s + BOLLARD_STEP_M) * side * _bollard_lat(track, s + BOLLARD_STEP_M, side)
			var pos: Vector3 = c + right * side * _bollard_lat(track, s, side) + Vector3.UP * BOLLARD_FOOT_M
			nxt.y += BOLLARD_FOOT_M
			var fwd: Vector3 = nxt - pos
			var span_m: float = fwd.length()
			fwd = fwd / maxf(span_m, 0.01)
			var x: Vector3 = Vector3.UP.cross(fwd).normalized()
			var y: Vector3 = fwd.cross(x)
			# chain spans local +Z to the next post: scale Z so it lands on it on bends too
			var xf := Transform3D(Basis(x, y, fwd * (span_m / BOLLARD_STEP_M)), pos)
			var k: int = int(s / CHUNK_M) * 2 + (1 if side > 0.0 else 0)
			for d: float in doors[1 if side > 0.0 else 0]:
				if d >= s and d < s + BOLLARD_STEP_M:
					k = -1 - k  # open bay: the post-only mesh
					rope_gaps += 1
					break
			if not by_chunk.has(k):
				by_chunk[k] = []
			by_chunk[k].append(xf)
			bollards += 1
			s += BOLLARD_STEP_M
	for k: int in by_chunk:
		var list: Array = by_chunk[k]
		var centre := Vector3.ZERO
		for xf: Transform3D in list:
			centre += xf.origin
		centre /= float(list.size())
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh if k >= 0 else post_mesh
		mm.instance_count = list.size()
		for i: int in list.size():
			var xf2: Transform3D = list[i]
			xf2.origin -= centre
			mm.set_instance_transform(i, xf2)
		var mi := MultiMeshInstance3D.new()
		mi.name = ("Bollards%d" % k) if k >= 0 else ("BollardPosts%d" % (-1 - k))
		mi.multimesh = mm
		mi.position = centre
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # budget: High chase frame was 508k prims with shadowed posts
		mi.layers = TrafficCar.MIRROR_SKIP_BIT  # left out of the wet-road mirror (budget)
		mi.visibility_range_end = range_m
		mi.visibility_range_end_margin = 10.0
		add_child(mi)
	# the shared stone bollards (RoadsideRhythm) stand in the same line: two posts side by side and the chain through the white one
	for n: Node in track.find_children("rs_bollard_*", "MultiMeshInstance3D", true, false):
		(n as Node3D).visible = false


func _bollard_lat(track: Track, s: float, side: float) -> float:
	var span: Vector2 = track.get_kerb_span(s)
	return (span.y if side > 0.0 else -span.x) + BOLLARD_KERB_M


## Track offsets of the open bays per side [left, right]: each first-row building's front centre, and a few bays at
## each cafe terrace.
func _door_offsets(track: Track) -> Array:
	var doors: Array = [[], []]
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT))
	if data is Dictionary:
		for inst: Dictionary in data.get("instances", []):
			if inst.get("kind", "") != "building":
				continue
			var p: Array = inst.get("position", [0, 0, 0])
			var pos := Vector3(float(p[0]), float(p[1]), float(p[2]))
			var s: float = track.get_progress(pos, float(inst.get("s_offset_m", 0.0)))
			var lat: float = track.get_lateral_offset(pos, s)
			if absf(lat) >= FRONT_MIN_M and absf(lat) <= FRONT_MAX_M:
				doors[0 if lat < 0.0 else 1].append(s)
	for tr: Dictionary in SHOPS.TERRACES:
		for i: int in TERRACE_GAP_BAYS:
			doors[int(tr["side"])].append(float(tr["s"]) + (float(i) - float(TERRACE_GAP_BAYS - 1) * 0.5) * BOLLARD_STEP_M)
	return doors


func _right_at(track: Track, s: float) -> Vector3:
	var t: Vector3 = track.get_tangent_at(s)
	t = Vector3(t.x, 0.0, t.z).normalized()
	return Vector3(-t.z, 0.0, t.x)


## One post (lathe of PROFILE) plus the chain bay to the next post along local +Z (a sagging square tube).
func _bollard_mesh(segs: int, chain: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in PROFILE.size() - 1:
		var r0: float = float(PROFILE[i][0])
		var y0: float = float(PROFILE[i][1])
		var r1: float = float(PROFILE[i + 1][0])
		var y1: float = float(PROFILE[i + 1][1])
		for k: int in segs:
			var a0: float = TAU * float(k) / float(segs)
			var a1: float = TAU * float(k + 1) / float(segs)
			var p00 := Vector3(cos(a0) * r0, y0, sin(a0) * r0)
			var p01 := Vector3(cos(a1) * r0, y0, sin(a1) * r0)
			var p10 := Vector3(cos(a0) * r1, y1, sin(a0) * r1)
			var p11 := Vector3(cos(a1) * r1, y1, sin(a1) * r1)
			var nrm := Vector3(cos((a0 + a1) * 0.5), (r0 - r1) / maxf(y1 - y0, 0.01) * 0.5, sin((a0 + a1) * 0.5)).normalized()
			st.set_normal(nrm)
			_quad(st, p00, p01, p11, p10)  # clockwise seen from outside: Godot front face
	var n: int = 4
	var prev: Array = []
	for i: int in (n + 1 if chain else 0):
		var u: float = float(i) / float(n)
		var c := Vector3(0.0, CHAIN_Y - CHAIN_SAG * 4.0 * u * (1.0 - u), u * BOLLARD_STEP_M)
		var ring: Array = [c + Vector3(-CHAIN_R, 0, 0), c + Vector3(0, CHAIN_R, 0), c + Vector3(CHAIN_R, 0, 0), c + Vector3(0, -CHAIN_R, 0)]
		if not prev.is_empty():
			for k: int in 4:
				var k2: int = (k + 1) % 4
				st.set_normal(((ring[k] + ring[k2]) * 0.5 - c).normalized())
				_quad(st, prev[k], prev[k2], ring[k2], ring[k])
		prev = ring
	return st.commit()


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)
	st.add_vertex(a)
	st.add_vertex(c)
	st.add_vertex(d)

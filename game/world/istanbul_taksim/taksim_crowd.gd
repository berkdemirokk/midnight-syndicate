extends Node3D
## Taksim sidewalk crowd: a dense, dark-coated evening crowd in few MultiMesh draws.
## Far and mid range: animated impostor cards (taksim_crowd.gdshader) re-dressed per person from a muted palette, walkers
## in both directions across the whole pavement depth plus small standing clusters; the card layer is thinned and then
## removed towards the camera (shader). Near range (High and Medium; Low keeps fewer, shorter): real 3D figures
## (crowd_*_lod0.glb, taksim_figure.gdshader) standing alone or in groups of 2 to 4, each with its own tint, scale and
## heading. Nobody is on the road (a lateral gap past the road edge, checked against the nearest point of the whole
## track) or inside a lamp, sign, bench or the tram (layout props). Deterministic per track. No seated people: the
## repo has no seated pose.

const ATLAS: Texture2D = preload("res://assets/world/istanbul_taksim/crowd/taksim_crowd_atlas.png")
const SHADER: Shader = preload("res://world/istanbul_taksim/taksim_crowd.gdshader")
const FIGURE_SHADER: Shader = preload("res://world/istanbul_taksim/taksim_figure.gdshader")
const DRESSING: Script = preload("res://world/istanbul_taksim/taksim_dressing.gd")
const TRAM: Script = preload("res://world/istanbul_taksim/taksim_tram.gd")
const SHOPS: Script = preload("res://world/istanbul_taksim/taksim_shops.gd")
const FIGURE_DIR: String = "res://assets/world/kits/crowd/crowd_%s_lod%d.glb"
## Same order as the impostor atlas rows only by role: the dress model gets a one-piece garment grade.
const FIGURES: PackedStringArray = ["hoodie", "summer_dress", "shorts_cap", "denim_jacket", "flannel", "puffer", "backpack", "tracksuit"]
const TRAM_CLEAR_M: float = 12.0  ## no one on the tram's side within this far (along the track) of its centre
const SPAN_CLEAR_M: float = 8.0  ## no one within this far (along the track) of a landmark spanning the road (arch piers; walkers move 5 m)
const LAYOUT: String = "res://assets/world/istanbul_taksim/istanbul_taksim_layout.json"
const SIDEWALK_LIFT_M: float = 0.2  ## CityBuilder.SIDEWALK_LIFT_M: the pavement stands this far over the road
const STEP_M: float = 1.0  ## a candidate card spot every 1 m per side
## Band distances count from the real kerb on that side (_kerb_out): the road is 12.6 m wide and, on half the lap, not centred on the track line.
const BAND_IN_M: float = 0.8  ## nearest a person stands to the road edge
const BAND_OUT_M: float = 3.3  ## farthest (the frontage is about 3.8 m past the edge)
const STAND_BACK_M: float = 2.8  ## standing people stand in [STAND_BACK_M, BAND_OUT_M] off the road edge: 2.0-2.5 m behind the bollard line (0.8 m), by the shop fronts; walkers keep the whole band (lead, taksim_speed s 641-684: faceless figures by the kerb looked cheap at speed)
const STAND_MIN_M: float = 2.2  ## a group member (circle around a centre in the standing band) nearer than this ...
const NEAR_STAND_KEEP: float = 0.2  ## ... is kept only at this share
const ROAD_CLEAR_M: float = 0.6  ## a person's centre, and both ends of a walk, stay this far outside any road edge
const CHUNK_M: float = 80.0  ## one card MultiMesh per 80 m of track
const FIGURE_CHUNK_M: float = 20.0  ## was 60: chunks are culled by their centre, 60 m kept ~150 figures in range
const FIGURE_LOD0_M: float = 12.0  ## LOD0 (1100 tris) to here, LOD1 (290 tris) beyond; was 18: the cut paid for a denser near crowd
const FIGURE_STEP_M: float = 2.0  ## a candidate figure or group every 2.4 m per side
const WALK_SHARE: float = 0.62
const CARDS_PER_STEP: int = 4  ## candidates per metre per side (a continuous mass, thinned by DENSITY and the clear checks)
const CLUSTER_SHARE: float = 0.05  ## chance per card step of a standing cluster of 2 to 4 cards (was 0.03: lead 2026-12-08, fewer spectators)
const SHOP_FACING_SHARE: float = 0.3  ## standing cards turned to the shop windows instead of the street (about a third, with the clusters)
const PROP_CLEAR: Dictionary = {"lamp": 0.7, "furniture": 0.9, "street": 0.8, "sign": 0.5, "tram": 8.0, "circuit": 1.0, "street_wall": 1.2}
const DENSITY: Dictionary = {"high": 0.95, "medium": 0.85, "low": 0.8}
const RANGE_M: Dictionary = {"high": 150.0, "medium": 120.0, "low": 75.0}
const FIGURE_DENSITY: Dictionary = {"high": 0.8, "medium": 0.7, "low": 0.3}  ## High was 0.9 with LOD0 to 18 m: ~240 figures x 1100 tris broke the 450k night budget; 0.55 read thin near the camera
const FIGURE_RANGE_M: Dictionary = {"high": 45.0, "medium": 48.0, "low": 32.0}
const NIGHT_CARD_SHARE_HIGH: float = 0.7  ## High at night keeps 70 % of the cards (budget); the shader already drops them within 12-30 m
const TOD: Dictionary = {
	"day": {"tone": Vector3(0.95, 0.95, 0.95), "fill": 0.0},
	"sunset": {"tone": Vector3(0.9, 0.86, 0.82), "fill": 0.2},
	"night": {"tone": Vector3(0.85, 0.8, 0.76), "fill": 0.5},
}

var people: int = 0  ## placed, for tests and the capture log
var chunks: int = 0
var figures: int = 0  ## of those, the 3D ones
var placed: Array = []  ## [Transform3D, Color custom] per person (the headless renderer keeps no MultiMesh instance data)
var _props: Array = []  ## [Vector2 xz, radius]
var _span_s: Array = []  ## track offsets of the landmarks that span the road


func _ready() -> void:
	call_deferred("_build")


func _build() -> void:
	var track: Track = get_parent() as Track
	if track == null or track.length <= 0.0:
		return
	_load_props()
	_span_s = DRESSING.span_offsets()
	var preset: String = Settings.get_preset_id()
	var density: float = float(DENSITY.get(preset, 0.5))
	var tod: String = String(track.get("time_of_day")) if track.get("time_of_day") != null else "night"
	var look: Dictionary = TOD.get(tod, TOD["night"])
	if preset == "high" and tod == "night":
		density *= NIGHT_CARD_SHARE_HIGH
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("atlas", ATLAS)
	mat.set_shader_parameter("tone", look.tone)
	mat.set_shader_parameter("fill", float(look.fill))
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var rng := RandomNumberGenerator.new()
	rng.seed = int(track.length * 1000.0) + 31
	var half: float = track.width * 0.5
	var by_chunk: Dictionary = {}
	_place_cards(track, rng, half, density, by_chunk)
	var far_m: float = float(RANGE_M.get(preset, 120.0))
	for k: int in by_chunk:
		var list: Array = by_chunk[k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = quad
		mm.instance_count = list.size()
		var lo := Vector3.INF
		var hi := -Vector3.INF
		for i: int in list.size():
			mm.set_instance_transform(i, list[i][0])
			mm.set_instance_custom_data(i, list[i][1])
			lo = lo.min(list[i][0].origin)
			hi = hi.max(list[i][0].origin)
		mm.custom_aabb = AABB(lo - Vector3(6.0, 0.5, 6.0), hi - lo + Vector3(12.0, 3.0, 12.0))
		var mi := MultiMeshInstance3D.new()
		mi.name = "Crowd%d" % k
		mi.multimesh = mm
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = far_m
		mi.visibility_range_end_margin = 10.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		add_child(mi)
		people += list.size()
		placed.append_array(list)
	chunks = by_chunk.size()
	var near_chunks: int = _build_figures(track, rng, half, preset, look)
	chunks += near_chunks
	print("[TAKSIM_CROWD] people=%d figures=%d chunks=%d preset=%s" % [people, figures, chunks, preset])


## The 3D layer: one MultiMesh per (60 m chunk, model). Standing people alone or in groups of 2 to 4, turned to each
## other or to the window, never walking (the model has no walk pose). Returns the number of chunks used.
func _build_figures(track: Track, rng: RandomNumberGenerator, half: float, preset: String, look: Dictionary) -> int:
	var fig_density: float = float(FIGURE_DENSITY.get(preset, 0.0))
	if fig_density <= 0.0:
		return 0
	var groups: Dictionary = {}  ## chunk * 16 + model -> [[Transform3D, Color]]
	var s: float = 2.0
	var last_model: int = -1
	while s < track.length:
		var c: Vector3 = track.get_point_at(s)
		var t: Vector3 = track.get_tangent_at(s)
		t = Vector3(t.x, 0.0, t.z).normalized()
		var right: Vector3 = t.cross(Vector3.UP).normalized()
		for side: float in [-1.0, 1.0]:
			if rng.randf() > fig_density:
				continue
			var lat: float = _kerb_out(track, s, side) + rng.randf_range(STAND_BACK_M + 0.2, BAND_OUT_M)
			var center: Vector3 = c + right * side * lat + t * rng.randf_range(-1.0, 1.0)
			var n: int = [1, 1, 1, 2, 2, 2, 3, 3, 4][rng.randi_range(0, 8)]
			var base_yaw: float = rng.randf() * TAU
			for i: int in n:
				var ang: float = base_yaw + float(i) / float(n) * TAU
				var off: Vector3 = Vector3.ZERO if n == 1 else Vector3(sin(ang), 0.0, cos(ang)) * rng.randf_range(0.5, 0.8)
				var pos: Vector3 = center + off + Vector3.UP * SIDEWALK_LIFT_M
				if not _clear(track, pos, s, half) or _near_prop(pos) or _thin_near(track, rng, pos, s, STAND_MIN_M):
					continue
				var yaw: float
				if n == 1:  # alone: facing along the pavement or at the shop windows
					yaw = atan2(t.x, t.z) + rng.randf_range(-0.5, 0.5) + (PI if rng.randf() < 0.5 else 0.0) if rng.randf() < 0.6 else atan2(right.x * side, right.z * side) + rng.randf_range(-0.7, 0.7)
				else:  # in a group: facing the middle, a little off
					yaw = atan2(-off.x, -off.z) + rng.randf_range(-0.55, 0.55)
				var model: int = rng.randi_range(0, FIGURES.size() - 1)
				if model == last_model:
					model = (model + 1 + rng.randi_range(0, FIGURES.size() - 2)) % FIGURES.size()
				last_model = model
				var scl: float = rng.randf_range(0.94, 1.06)
				var basis := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scl)
				var key: int = int(s / FIGURE_CHUNK_M) * 16 + model
				if not groups.has(key):
					groups[key] = []
				var custom := Color(rng.randf(), rng.randf(), rng.randf(), rng.randf())
				groups[key].append([Transform3D(basis, pos), custom])
				placed.append([Transform3D(basis, pos), Color(0.0, scl, 0.0, 0.0)])
				people += 1
				figures += 1
		s += FIGURE_STEP_M
	var meshes: Dictionary = {}
	var mats: Dictionary = {}
	var seen: Dictionary = {}
	var range_m: float = float(FIGURE_RANGE_M.get(preset, 40.0))
	for key: int in groups:
		var model: int = key % 16
		if not meshes.has(model):
			var pair: Array = []
			for lod: int in 2:
				var inst: Node = (load(FIGURE_DIR % [FIGURES[model], lod]) as PackedScene).instantiate()
				var mi: MeshInstance3D = inst.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
				var mesh: ArrayMesh = (mi.mesh as ArrayMesh).duplicate() as ArrayMesh
				inst.free()
				var box: AABB = mesh.get_aabb()
				var m := ShaderMaterial.new()
				m.shader = FIGURE_SHADER
				m.set_shader_parameter("tone", look.tone)
				m.set_shader_parameter("fill", float(look.fill) * 0.8)
				m.set_shader_parameter("feet", box.position.y)
				m.set_shader_parameter("body_h", box.size.y)
				m.set_shader_parameter("whole", 1.0 if FIGURES[model] == "summer_dress" else 0.0)
				for i: int in mesh.get_surface_count():
					mesh.surface_set_material(i, m)
				pair.append(mesh)
			meshes[model] = pair
		var list: Array = groups[key]
		for lod: int in 2:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = meshes[model][lod]
			mm.instance_count = list.size()
			for i: int in list.size():
				mm.set_instance_transform(i, list[i][0])
				mm.set_instance_custom_data(i, list[i][1])
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "Figures%d_%s_lod%d" % [key / 16, FIGURES[model], lod]
			mmi.multimesh = mm
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.layers = TrafficCar.MIRROR_SKIP_BIT  # out of the wet-road mirror (budget); the card crowd still reflects
			mmi.visibility_range_begin = 0.0 if lod == 0 else FIGURE_LOD0_M
			mmi.visibility_range_end = FIGURE_LOD0_M if lod == 0 else range_m
			mmi.visibility_range_end_margin = 2.0 if lod == 0 else 6.0
			mmi.visibility_range_begin_margin = 0.0 if lod == 0 else 2.0
			mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			add_child(mmi)
		seen[key / 16] = true
	return seen.size()


## The card layer into by_chunk: walkers in both directions over the whole pavement depth, singles, and standing
## clusters of 2 to 4. Person, scale and heading are random per card and never repeat the previous card on a side.
func _place_cards(track: Track, rng: RandomNumberGenerator, half: float, density: float, by_chunk: Dictionary) -> void:
	var s: float = 1.0
	var last: Array = [-1, -1, -1, -1, -1, -1, -1, -1]
	while s < track.length:
		var c: Vector3 = track.get_point_at(s)
		var t: Vector3 = track.get_tangent_at(s)
		t = Vector3(t.x, 0.0, t.z).normalized()
		var right: Vector3 = t.cross(Vector3.UP).normalized()
		for si: int in 2 * CARDS_PER_STEP:
			var side: float = -1.0 if si % 2 == 0 else 1.0
			var roll: float = rng.randf()
			var edge: float = _kerb_out(track, s, side)
			var lat: float = edge + rng.randf_range(BAND_IN_M, BAND_OUT_M)
			var jitter: float = rng.randf_range(-0.5, 0.5)
			var person: int = rng.randi_range(0, 7)
			if person == last[si]:
				person = (person + rng.randi_range(1, 7)) % 8
			last[si] = person
			var scale: float = rng.randf_range(0.94, 1.06)
			var phase: float = rng.randf()
			var walking: bool = rng.randf() < WALK_SHARE
			var dir_sign: float = 1.0 if rng.randf() < 0.5 else -1.0
			var yaw_turn: float = rng.randf_range(-0.9, 0.9)
			var cluster: bool = rng.randf() < CLUSTER_SHARE
			var shop_facing: bool = rng.randf() < SHOP_FACING_SHARE
			if roll > density:
				continue
			if cluster:
				_card_cluster(track, rng, half, s, c, t, right, side, by_chunk)
				continue
			if not walking:
				lat = edge + STAND_BACK_M + (lat - edge - BAND_IN_M) * (BAND_OUT_M - STAND_BACK_M) / (BAND_OUT_M - BAND_IN_M)
			var pos: Vector3 = c + right * side * lat + t * jitter + Vector3.UP * SIDEWALK_LIFT_M
			var walk_len: float = 0.0
			var front: Vector3
			if walking:
				var curv: float = absf(track.get_curvature(s))
				walk_len = rng.randf_range(6.0, 11.0)
				if curv >= 0.001:
					walk_len = minf(walk_len, sqrt(2.4 / curv))
				front = t * dir_sign
			elif shop_facing:
				front = (right * side).rotated(Vector3.UP, yaw_turn)  # looking into the shop windows
			else:
				front = (-right * side).rotated(Vector3.UP, yaw_turn)  # facing the street, turned a little
			if not _clear(track, pos, s, half) or _near_prop(pos):
				continue
			if walking and (not _clear(track, pos + front * walk_len * 0.5, s, half) or not _clear(track, pos - front * walk_len * 0.5, s, half)
					or _near_prop(pos + front * walk_len * 0.5) or _near_prop(pos - front * walk_len * 0.5)):
				walk_len = 0.0
				front = (right * side if shop_facing else -right * side).rotated(Vector3.UP, yaw_turn)
			if walk_len == 0.0 and _thin_near(track, rng, pos, s, STAND_BACK_M - 0.1):
				continue
			_add_card(by_chunk, s, pos, front, person, scale, phase, walk_len)
		s += STEP_M


func _add_card(by_chunk: Dictionary, s: float, pos: Vector3, front: Vector3, person: int, scale: float, phase: float, walk_len: float) -> void:
	var basis := Basis(front.cross(Vector3.UP).normalized() * -1.0, Vector3.UP, front)
	var k: int = int(s / CHUNK_M)
	if not by_chunk.has(k):
		by_chunk[k] = []
	by_chunk[k].append([Transform3D(basis, pos), Color(float(person) / 8.0, scale, phase, walk_len)])


## Two to four people standing together at a random spot of the pavement, turned to each other.
func _card_cluster(track: Track, rng: RandomNumberGenerator, half: float, s: float, c: Vector3, t: Vector3, right: Vector3, side: float, by_chunk: Dictionary) -> void:
	var n: int = rng.randi_range(2, 4)
	var lat: float = _kerb_out(track, s, side) + rng.randf_range(STAND_BACK_M + 0.2, BAND_OUT_M)
	var center: Vector3 = c + right * side * lat
	var base: float = rng.randf() * TAU
	var prev: int = -1
	for i: int in n:
		var ang: float = base + float(i) / float(n) * TAU
		var off := Vector3(sin(ang), 0.0, cos(ang)) * rng.randf_range(0.45, 0.75)
		var pos: Vector3 = center + off + Vector3.UP * SIDEWALK_LIFT_M
		if not _clear(track, pos, s, half) or _near_prop(pos) or _thin_near(track, rng, pos, s, STAND_MIN_M):
			continue
		var front: Vector3 = (-off).normalized().rotated(Vector3.UP, rng.randf_range(-0.6, 0.6))
		var person: int = rng.randi_range(0, 7)
		if person == prev:
			person = (person + rng.randi_range(1, 7)) % 8
		prev = person
		_add_card(by_chunk, s, pos, front, person, rng.randf_range(0.94, 1.06), rng.randf(), 0.0)


## A standing person nearer the road edge than min_m: true (drop it) unless the NEAR_STAND_KEEP roll keeps it.
func _thin_near(track: Track, rng: RandomNumberGenerator, pos: Vector3, hint: float, min_m: float) -> bool:
	var near_s: float = track.get_progress(pos, hint)
	return _past_kerb(track, track.get_lateral_offset(pos, near_s), near_s) < min_m and rng.randf() > NEAR_STAND_KEEP


## Metres from the track line to the kerb on one side (-1 left, 1 right).
func _kerb_out(track: Track, s: float, side: float) -> float:
	var span: Vector2 = track.get_kerb_span(s)
	return span.y if side > 0.0 else -span.x


## Metres past the nearer kerb, negative on the road.
func _past_kerb(track: Track, lat: float, s: float) -> float:
	var span: Vector2 = track.get_kerb_span(s)
	return maxf(span.x - lat, lat - span.y)


## Outside the road: the nearest point of the whole track (not only this offset) leaves the road edge plus a gap.
func _clear(track: Track, pos: Vector3, hint: float, half: float) -> bool:
	var near_s: float = track.get_progress(pos)
	for a: float in _span_s:
		if absf(a - near_s) < SPAN_CLEAR_M:
			return false
	if absf(near_s - TRAM.TRAM_S) < TRAM_CLEAR_M and signf(track.get_lateral_offset(pos, near_s)) == signf(TRAM.TRAM_LAT):
		return false
	var lat: float = track.get_lateral_offset(pos, near_s)
	if _past_kerb(track, lat, near_s) < ROAD_CLEAR_M:
		return false
	for tr: Dictionary in SHOPS.TERRACES:  # cafe tables: keep clear, the front band by the road stays open
		if absf(near_s - float(tr["s"])) < float(tr["len"]) * 0.5 + 0.6 and (lat < 0.0) == (int(tr["side"]) == 0) and absf(lat) > half + SHOPS.TERRACE_IN_M - 0.5:
			return false
	return _past_kerb(track, track.get_lateral_offset(pos, hint), hint) >= ROAD_CLEAR_M


func _near_prop(pos: Vector3) -> bool:
	var p := Vector2(pos.x, pos.z)
	for pr: Array in _props:
		if p.distance_to(pr[0]) < pr[1]:
			return true
	return false


func _load_props() -> void:
	_props.clear()
	var f := FileAccess.open(LAYOUT, FileAccess.READ)
	if f == null:
		return
	var data: Variant = JSON.parse_string(f.get_as_text())
	if not data is Dictionary:
		return
	for inst: Dictionary in data.get("instances", []):
		if inst.get("kind", "") != "prop":
			continue
		var r: float = float(PROP_CLEAR.get(String(inst.get("category", "")), 0.0))
		if r <= 0.0:
			continue
		var p: Array = inst.get("position", [0, 0, 0])
		_props.append([Vector2(float(p[0]), float(p[2])), r])

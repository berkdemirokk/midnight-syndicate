extends Node3D
## Taksim sidewalk crowd: hundreds of animated impostor cards (taksim_crowd.gdshader) in a few MultiMesh draws.
## People stand or walk on both sidewalks, never on the road (a lateral gap past the road edge, checked against the
## nearest point of the whole track) and never inside a lamp, sign, bench or the tram (layout props). Deterministic per
## track. The Low preset places fewer people and draws them over a shorter range.

const ATLAS: Texture2D = preload("res://assets/world/istanbul_taksim/crowd/taksim_crowd_atlas.png")
const SHADER: Shader = preload("res://world/istanbul_taksim/taksim_crowd.gdshader")
const DRESSING: Script = preload("res://world/istanbul_taksim/taksim_dressing.gd")
const TRAM: Script = preload("res://world/istanbul_taksim/taksim_tram.gd")
const TRAM_CLEAR_M: float = 12.0  ## no one on the tram's side within this far (along the track) of its centre
const SPAN_CLEAR_M: float = 8.0  ## no one within this far (along the track) of a landmark spanning the road (arch piers; walkers move 5 m)
const LAYOUT: String = "res://assets/world/istanbul_taksim/istanbul_taksim_layout.json"
const STEP_M: float = 1.1  ## a candidate spot every 1.1 m per side (the concept street is busy)
const BAND_IN_M: float = 0.8  ## nearest a person stands to the road edge
const BAND_OUT_M: float = 2.6  ## farthest (the frontage is about 3.8 m past the edge)
const ROAD_CLEAR_M: float = 0.6  ## a person's centre, and both ends of a walk, stay this far outside any road edge
const CHUNK_M: float = 80.0  ## one MultiMesh per 80 m of track
const WALK_LEN_M: float = 10.0
const WALK_SHARE: float = 0.65
const PROP_CLEAR: Dictionary = {"lamp": 0.7, "furniture": 0.9, "street": 0.8, "sign": 0.5, "tram": 8.0, "circuit": 1.0, "street_wall": 1.2}
const DENSITY: Dictionary = {"high": 0.85, "medium": 0.7, "low": 0.55}
const RANGE_M: Dictionary = {"high": 150.0, "medium": 120.0, "low": 75.0}
## Near band (High and Medium): a second, denser layer drawn only to NEAR_RANGE_M, so the street right around the car
## is as busy as the concept without paying for it at distance. Part of it stands in small groups at the shop fronts.
const NEAR_DENSITY: Dictionary = {"high": 0.95, "medium": 0.7, "low": 0.0}
const NEAR_RANGE_M: float = 60.0
const GROUP_SHARE: float = 0.4
const TOD: Dictionary = {
	"day": {"tone": Vector3(0.95, 0.95, 0.95), "fill": 0.0},
	"sunset": {"tone": Vector3(0.9, 0.86, 0.82), "fill": 0.2},
	"night": {"tone": Vector3(0.85, 0.8, 0.76), "fill": 0.5},
}

var people: int = 0  ## placed, for tests and the capture log
var chunks: int = 0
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
	_place_layer(track, rng, half, density, false, by_chunk)
	var near_density: float = float(NEAR_DENSITY.get(preset, 0.0))
	if near_density > 0.0:
		_place_layer(track, rng, half, near_density, true, by_chunk)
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
		mi.visibility_range_end = NEAR_RANGE_M if k >= 1000 else far_m
		mi.visibility_range_end_margin = 10.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		add_child(mi)
		people += list.size()
		placed.append_array(list)
	chunks = by_chunk.size()
	print("[TAKSIM_CROWD] people=%d chunks=%d preset=%s" % [people, chunks, preset])


## One layer of people along both sidewalks into by_chunk (key = chunk, +1000 for the near band).
func _place_layer(track: Track, rng: RandomNumberGenerator, half: float, density: float, near: bool, by_chunk: Dictionary) -> void:
	var s: float = 1.0
	while s < track.length:
		var c: Vector3 = track.get_point_at(s)
		var t: Vector3 = track.get_tangent_at(s)
		t = Vector3(t.x, 0.0, t.z).normalized()
		var right: Vector3 = t.cross(Vector3.UP).normalized()
		for side: float in [-1.0, 1.0]:
			var roll: float = rng.randf()
			var lat: float = half + rng.randf_range(BAND_IN_M, BAND_OUT_M)
			var jitter: float = rng.randf_range(-0.7, 0.7)
			var person: int = rng.randi_range(0, 7)
			var scale: float = rng.randf_range(0.93, 1.06)
			var phase: float = rng.randf()
			var walking: bool = rng.randf() < WALK_SHARE
			var dir_sign: float = 1.0 if rng.randf() < 0.5 else -1.0
			var yaw_turn: float = rng.randf_range(-0.6, 0.6)
			if roll > density:
				continue
			if near and rng.randf() < GROUP_SHARE:
				_group(track, rng, half, s, c, t, right, side, by_chunk)
				continue
			var pos: Vector3 = c + right * side * lat + t * jitter
			var walk_len: float = 0.0
			var front: Vector3
			if walking:
				var curv: float = absf(track.get_curvature(s))
				walk_len = WALK_LEN_M if curv < 0.001 else minf(WALK_LEN_M, sqrt(2.4 / curv))
				front = t * dir_sign
			else:
				front = (-right * side).rotated(Vector3.UP, yaw_turn)  # facing the street, turned a little
			if not _clear(track, pos, s, half) or _near_prop(pos):
				continue
			if walking and (not _clear(track, pos + front * walk_len * 0.5, s, half) or not _clear(track, pos - front * walk_len * 0.5, s, half)
					or _near_prop(pos + front * walk_len * 0.5) or _near_prop(pos - front * walk_len * 0.5)):
				walk_len = 0.0
				front = -right * side
			var basis := Basis(front.cross(Vector3.UP).normalized() * -1.0, Vector3.UP, front)
			var k: int = int(s / CHUNK_M)
			if not by_chunk.has(k):
				by_chunk[k] = []
			by_chunk[k].append([Transform3D(basis, pos), Color(float(person) / 8.0, scale, phase, walk_len)])
		s += STEP_M


## Two or three people standing together at a shop front, turned to the window or to each other.
func _group(track: Track, rng: RandomNumberGenerator, half: float, s: float, c: Vector3, t: Vector3, right: Vector3, side: float, by_chunk: Dictionary) -> void:
	var n: int = rng.randi_range(2, 3)
	var lat: float = half + BAND_OUT_M - rng.randf_range(0.1, 0.5)
	var to_shop: Vector3 = right * side
	var k: int = int(s / CHUNK_M) + 1000
	for i: int in n:
		var pos: Vector3 = c + right * side * (lat - (0.55 if i == 2 else 0.0)) + t * (float(i) * 0.6 - 0.3)
		if not _clear(track, pos, s, half) or _near_prop(pos):
			continue
		var front: Vector3 = to_shop.rotated(Vector3.UP, rng.randf_range(-0.9, 0.9)) if i < 2 else -to_shop
		var basis := Basis(front.cross(Vector3.UP).normalized() * -1.0, Vector3.UP, front)
		if not by_chunk.has(k):
			by_chunk[k] = []
		by_chunk[k].append([Transform3D(basis, pos), Color(float(rng.randi_range(0, 7)) / 8.0, rng.randf_range(0.93, 1.06), rng.randf(), 0.0)])


## Outside the road: the nearest point of the whole track (not only this offset) leaves the road edge plus a gap.
func _clear(track: Track, pos: Vector3, hint: float, half: float) -> bool:
	var near_s: float = track.get_progress(pos)
	for a: float in _span_s:
		if absf(a - near_s) < SPAN_CLEAR_M:
			return false
	if absf(near_s - TRAM.TRAM_S) < TRAM_CLEAR_M and signf(track.get_lateral_offset(pos, near_s)) == signf(TRAM.TRAM_LAT):
		return false
	if absf(track.get_lateral_offset(pos, near_s)) < half + ROAD_CLEAR_M:
		return false
	return absf(track.get_lateral_offset(pos, hint)) >= half + ROAD_CLEAR_M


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

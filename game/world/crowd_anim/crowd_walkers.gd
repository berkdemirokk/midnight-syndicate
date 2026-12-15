class_name CrowdWalkers
extends Node3D
## Animated near crowd (Istanbul districts): a small pool of skinned walkers (walker_*.glb, the CC BY crowd
## figures on the CC0 Quaternius UAL skeleton, built by assets_src/world/crowd_anim/build_walkers.py) that walk the
## pavement or stand idle / talking near the camera. The pool is recycled: a walker that falls behind the camera or
## runs out of range is moved to the far end of the range ahead, so a handful of skinned meshes reads as a living
## street. Add as a child of a Track (after the district crowd, if any). If the track has a "Crowd" child with the
## district clear checks (_clear, _near_prop: Taksim), spawn spots honour them, so nobody walks through a lamp or the
## tram. Count and range per preset; Low is two skinned draws.

const WALKER_DIR: String = "res://assets/world/crowd_anim/walker_%s.glb"
const SHADER: Shader = preload("res://world/crowd_anim/crowd_walker.gdshader")
const FIGURES: PackedStringArray = ["hoodie", "summer_dress", "shorts_cap", "denim_jacket", "flannel", "puffer", "backpack", "tracksuit"]
const COUNT: Dictionary = {"high": 10, "medium": 6, "low": 2}
const AHEAD_M: Dictionary = {"high": 70.0, "medium": 60.0, "low": 42.0}  ## range ahead of the camera along the track
const BEHIND_M: float = 12.0  ## a walker this far behind the camera is recycled
const BAND_IN_M: float = 1.15  ## lateral band past the road edge (Taksim pavement is about 3.8 m deep)
const BAND_OUT_M: float = 1.65
## Parked cars (CityBuilder ParkedCars) stand in the same pavement band: no walker spawns or walks within this
## track distance of a car on the same side (car half length about 2.3 m plus a step).
const CAR_CLEAR_M: float = 3.2
const STEP_M: float = 0.4  ## sample a safe step ahead, interpolate height between checks
const WALK_SPEED: float = 0.975  ## m/s of the UAL Walk_Loop at speed scale 1 (1.3 m per 32 frames at 24 fps)
const WALK_SHARE: float = 0.7
const TRIES: int = 8  ## spawn spots tried per recycle
const TOD: Dictionary = {  ## the pavement cards' dusk and night look (pavement_crowd.gd TOD_LOOK), so a walker is not darker than the crowd beside it
	"day": {"tone": Vector3(0.95, 0.95, 0.95), "fill": 0.0, "lift": 0.0},
	"sunset": {"tone": Vector3(0.95, 0.9, 0.86), "fill": 0.6, "lift": 0.022},
	"night": {"tone": Vector3(1.0, 0.95, 0.9), "fill": 1.2, "lift": 0.034},
}

var walkers: Array[Dictionary] = []  ## {node, anim, s, side, lat, dir, speed, walking}
var cars: Array[Vector2] = []  ## (track distance, side) of each parked car
var _track: Track
var _rng := RandomNumberGenerator.new()
var _ahead: float = 60.0
var _half: float = 7.0
var _cam_s: float = -1.0
var _crowd: Node
var _pavement: PavementCrowd
var _spectators: Dictionary = {}
var _reverse: bool = false


func _ready() -> void:
	for sibling: Node in get_parent().get_children():
		if sibling == self:
			break
		if sibling is CrowdWalkers:
			queue_free()
			return
	CityBuilder.after_built(self, _build)


func _build() -> void:
	_track = get_parent() as Track
	if _track == null or _track.length <= 0.0:
		return
	_crowd = _track.get_node_or_null("Crowd")
	if _crowd != null and not (_crowd.has_method("_clear") and _crowd.has_method("_near_prop")):
		_crowd = null
	_pavement = _track.get_node_or_null("PavementCrowd") as PavementCrowd
	if _pavement == null:
		# Taksim and Nisantasi use their own spectators. Reuse the road and obstacle probes only.
		_pavement = PavementCrowd.new()
		_pavement.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(_pavement)
	var preset: String = Settings.get_preset_id()
	_ahead = float(AHEAD_M.get(preset, 60.0))
	_half = _track.width * 0.5
	_rng.seed = int(_track.length * 1000.0) + 77
	var tod: String = String(_track.get("time_of_day")) if _track.get("time_of_day") != null else "day"
	var look: Dictionary = TOD.get(tod, TOD["day"])
	var mats: Dictionary = {}
	for i: int in int(COUNT.get(preset, 8)):
		var fig: String = FIGURES[i % FIGURES.size()]
		var root: Node3D = (load(WALKER_DIR % fig) as PackedScene).instantiate() as Node3D
		root.name = "Walker%d_%s" % [i, fig]
		root.visible = false
		add_child(root)
		var mi: MeshInstance3D = root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		if not mats.has(fig):
			var box: AABB = mi.get_aabb()
			var m := ShaderMaterial.new()
			m.shader = SHADER
			m.set_shader_parameter("tone", look.tone)
			m.set_shader_parameter("fill", float(look.fill) * 0.8)
			m.set_shader_parameter("lift", float(look.lift))
			m.set_shader_parameter("feet", box.position.y)
			m.set_shader_parameter("body_h", box.size.y)
			m.set_shader_parameter("whole", 1.0 if fig == "summer_dress" else 0.0)
			mats[fig] = m
		mi.material_override = mats[fig]
		mi.set_instance_shader_parameter("rnd", Vector4(_rng.randf(), _rng.randf(), _rng.randf(), _rng.randf()))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if preset != "low" and tod == "day" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.layers = TrafficCar.MIRROR_SKIP_BIT  # out of the wet-road mirror, like the standing figures
		var anim: AnimationPlayer = root.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		for a: StringName in anim.get_animation_list():
			anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
		var w: Dictionary = {"node": root, "anim": anim, "s": 0.0, "side": 1.0, "lat": 2.0, "dir": 1.0, "speed": 0.0,
				"walking": false, "scale": _rng.randf_range(0.9, 1.0)}
		walkers.append(w)
	print("[CROWD_WALKERS] walkers=%d preset=%s clear_checks=%s" % [walkers.size(), preset, _crowd != null])


func _index_spectator(pos: Vector3) -> void:
	var key := Vector2i(floori(pos.x), floori(pos.z))
	if not _spectators.has(key):
		_spectators[key] = []
	_spectators[key].append(pos)


## Nisantasi and Yildirim populate these world-space arrays while the track helpers run.
## Their trees, cafe sets and spectators have no colliders for the normal physics probes.
func _index_street_life() -> void:
	for district: Node in [_track.get_node_or_null("Boulevard"), _track.get_node_or_null("Dressing")]:
		if district == null or not "people" in district:
			continue
		for person: Array in district.get("people"):
			_index_spectator((person[0] as Transform3D).origin)
		for kind: String in ["trees", "cafes", "bollards"]:
			if kind in district:
				for item: Transform3D in district.get(kind):
					_index_spectator(item.origin)
	for lamp: Node3D in _track.find_children("*lamp*", "MultiMeshInstance3D", true, false):
		if lamp.has_meta(RoadLightFeed.ORIGINS_META):
			for point: Vector3 in lamp.get_meta(RoadLightFeed.ORIGINS_META):
				_index_spectator(lamp.global_transform * point)


func _safe_point(w: Dictionary, s: float, side: float, offset: float) -> Vector3:
	if _near_car(s, side):
		return Vector3.INF
	var span := _track.get_kerb_span(s)
	var lat: float = (span.y if side > 0.0 else -span.x) + offset
	var pos := _pos_at(s, side, lat)
	var key := Vector2i(floori(pos.x), floori(pos.z))
	for x: int in range(-1, 2):
		for z: int in range(-1, 2):
			for p: Vector3 in _spectators.get(key + Vector2i(x, z), []):
				if Vector2(p.x - pos.x, p.z - pos.z).length_squared() < 0.81:
					return Vector3.INF
	for other: Dictionary in walkers:
		if other != w and (other.node as Node3D).visible and (other.target as Vector3).distance_squared_to(pos) < 1.44:
			return Vector3.INF
	if _crowd != null and (not _crowd.call("_clear", _track, pos, s, _half) or _crowd.call("_near_prop", pos)):
		return Vector3.INF
	var gy := _pavement._ground(pos, pos.y)
	if is_nan(gy) or not _pavement._off_road(_track, pos, 0.7, s) or _pavement._in_tunnel(pos):
		return Vector3.INF
	pos.y = gy
	return pos if _pavement._clear(pos) else Vector3.INF


func _physics_process(delta: float) -> void:
	if walkers.is_empty() or (_track is CityBuilder and not (_track as CityBuilder).helpers_idle()):
		return
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return
	# Track.set_reversed flips the racing line itself. Reproject parked cars and reset the camera hint.
	if _reverse != _track.is_reversed():
		_reverse = _track.is_reversed()
		_cam_s = -1.0
	var first: bool = _cam_s < 0.0
	if first:
		_collect_cars()
		_spectators.clear()
		_index_street_life()
		for person: Dictionary in _pavement.people:
			_index_spectator(person.pos)
		if _crowd != null:
			for person: Array in _crowd.get("placed"):
				_index_spectator((person[0] as Transform3D).origin)
		for w: Dictionary in walkers:
			(w.node as Node3D).visible = false
	_cam_s = _track.get_progress(cam.global_position, _cam_s if not first else Track.UNSET_HINT)
	for w: Dictionary in walkers:
		var rel: float = _rel(float(w.s))
		if first or rel < -BEHIND_M or rel > _ahead + 15.0:
			_respawn(w, _rng.randf_range(-BEHIND_M * 0.5 if first else _ahead * 0.75, _ahead))
			if (w.node as Node3D).visible:
				_place(w)
				(w.node as Node3D).reset_physics_interpolation()
		elif w.walking and (w.node as Node3D).visible:
			if w.step >= STEP_M:
				var next := fposmod(float(w.s) + float(w.dir) * STEP_M, _track.length)
				var target := _safe_point(w, next, w.side, w.lat)
				# Never interpolate across a kerb jump where pavement width changes abruptly.
				if not target.is_finite() or absf(target.y - w.target.y) > 0.18 or target.distance_squared_to(w.target) > 0.64:
					w.walking = false
					(w.anim as AnimationPlayer).play(&"idle", 0.2)
					continue
				w.start = w.target
				w.target = target
				w.step = 0.0
			var move := minf(float(w.speed) * delta, STEP_M - float(w.step))
			w.step += move
			w.s = fposmod(float(w.s) + float(w.dir) * move, _track.length)
			_place(w)


## Track distance of s ahead of the camera, wrapped to (-L/2, L/2].
func _rel(s: float) -> float:
	var d: float = fposmod(s - _cam_s, _track.length)
	return d - _track.length if d > _track.length * 0.5 else d


func _respawn(w: Dictionary, rel: float) -> void:
	for k: int in TRIES:
		var s: float = fposmod(_cam_s + rel + _rng.randf_range(-3.0, 3.0), _track.length)
		var side: float = -1.0 if _rng.randf() < 0.5 else 1.0
		var lat: float = _rng.randf_range(BAND_IN_M, BAND_OUT_M)
		var pos := _safe_point(w, s, side, lat)
		if not pos.is_finite():
			continue
		w.start = pos
		w.target = pos
		w.step = STEP_M
		w.s = s
		w.side = side
		w.lat = lat
		w.walking = _rng.randf() < WALK_SHARE
		w.dir = -1.0 if _rng.randf() < 0.5 else 1.0
		var anim: AnimationPlayer = w.anim
		if w.walking:
			w.speed = WALK_SPEED * _rng.randf_range(0.9, 1.15) * float(w.scale)
			anim.play(&"walk")
			anim.speed_scale = float(w.speed) / (WALK_SPEED * float(w.scale))
		else:
			w.speed = 0.0
			w.dir = _rng.randf_range(-PI, PI)  # standing: a heading instead of a direction
			anim.play(&"talk" if _rng.randf() < 0.45 else &"idle")
			anim.speed_scale = _rng.randf_range(0.85, 1.1)
		anim.seek(_rng.randf() * anim.current_animation_length, true)
		(w.node as Node3D).visible = true
		return
	(w.anim as AnimationPlayer).pause()
	(w.node as Node3D).visible = false  # no clear spot: try again next recycle
	w.s = _cam_s  # retry after the camera travels another BEHIND_M, not every tick


## Track distance and side of every parked car on this track (MultiMesh instances under ParkedCars cells).
func _collect_cars() -> void:
	cars.clear()
	var hint: float = Track.UNSET_HINT
	for mmi: Node in _track.find_children("Parked_body_lod0", "MultiMeshInstance3D", true, false):
		var mm: MultiMesh = (mmi as MultiMeshInstance3D).multimesh
		for i: int in mm.instance_count:
			var p: Vector3 = (mmi as MultiMeshInstance3D).global_transform * mm.get_instance_transform(i).origin
			var s: float = _track.get_progress(p, hint)
			var t: Vector3 = _track.get_tangent_at(s)
			var right: Vector3 = Vector3(t.x, 0.0, t.z).normalized().cross(Vector3.UP)
			cars.append(Vector2(s, signf((p - _track.get_point_at(s)).dot(right))))


func _near_car(s: float, side: float) -> bool:
	for c: Vector2 in cars:
		if c.y == side:
			var d: float = absf(fposmod(s - c.x, _track.length))
			if minf(d, _track.length - d) < CAR_CLEAR_M:
				return true
	return false


func _pos_at(s: float, side: float, lat: float) -> Vector3:
	var t: Vector3 = _track.get_tangent_at(s)
	t = Vector3(t.x, 0.0, t.z).normalized()
	return _track.get_point_at(s) + t.cross(Vector3.UP).normalized() * side * lat


func _place(w: Dictionary) -> void:
	var s: float = w.s
	var t: Vector3 = _track.get_tangent_at(s)
	t = Vector3(t.x, 0.0, t.z).normalized()
	var yaw: float = atan2(t.x, t.z) + (0.0 if float(w.dir) > 0.0 else PI) if w.walking else atan2(t.x, t.z) + float(w.dir)
	(w.node as Node3D).global_transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * float(w.scale)),
			(w.start as Vector3).lerp(w.target, float(w.step) / STEP_M))


## Triangles and skinned draws of the visible pool (budget lines in the capture log).
func cost() -> Dictionary:
	var tris: int = 0
	var draws: int = 0
	for w: Dictionary in walkers:
		if (w.node as Node3D).visible:
			draws += 1
			tris += 1100
	return {"walkers": walkers.size(), "draws": draws, "tris": tris}

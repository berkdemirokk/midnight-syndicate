class_name CrowdWalkers
extends Node3D
## Animated near crowd (prototype, lane E 2026-12-08): a small pool of skinned walkers (walker_*.glb, the CC BY crowd
## figures on the CC0 Quaternius UAL skeleton, built by assets_src/world/crowd_anim/build_walkers.py) that walk the
## pavement or stand idle / talking near the camera. The pool is recycled: a walker that falls behind the camera or
## runs out of range is moved to the far end of the range ahead, so a handful of skinned meshes reads as a living
## street. Add as a child of a Track (after the district crowd, if any). If the track has a "Crowd" child with the
## district clear checks (_clear, _near_prop: Taksim), spawn spots honour them, so nobody walks through a lamp or the
## tram. Count and range per preset; Low is 6 walkers x 1 100 triangles, 6 skinned draws.

const WALKER_DIR: String = "res://assets/world/crowd_anim/walker_%s.glb"
const SHADER: Shader = preload("res://world/crowd_anim/crowd_walker.gdshader")
const FIGURES: PackedStringArray = ["hoodie", "summer_dress", "shorts_cap", "denim_jacket", "flannel", "puffer", "backpack", "tracksuit"]
const COUNT: Dictionary = {"high": 16, "medium": 12, "low": 6}
const AHEAD_M: Dictionary = {"high": 70.0, "medium": 60.0, "low": 42.0}  ## range ahead of the camera along the track
const BEHIND_M: float = 12.0  ## a walker this far behind the camera is recycled
const BAND_IN_M: float = 1.0  ## lateral band past the road edge (Taksim pavement is about 3.8 m deep)
const BAND_OUT_M: float = 3.0
## Parked cars (CityBuilder ParkedCars) stand in the same pavement band: no walker spawns or walks within this
## track distance of a car on the same side (car half length about 2.3 m plus a step).
const CAR_CLEAR_M: float = 3.2
const LIFT_M: float = 0.2  ## CityBuilder.SIDEWALK_LIFT_M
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


func _ready() -> void:
	CityBuilder.after_built(self, _build)


func _build() -> void:
	_track = get_parent() as Track
	if _track == null or _track.length <= 0.0:
		return
	_crowd = _track.get_node_or_null("Crowd")
	if _crowd != null and not (_crowd.has_method("_clear") and _crowd.has_method("_near_prop")):
		_crowd = null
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
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.layers = TrafficCar.MIRROR_SKIP_BIT  # out of the wet-road mirror, like the standing figures
		var anim: AnimationPlayer = root.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		for a: StringName in anim.get_animation_list():
			anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
		var w: Dictionary = {"node": root, "anim": anim, "s": 0.0, "side": 1.0, "lat": 2.0, "dir": 1.0, "speed": 0.0,
				"walking": false, "scale": _rng.randf_range(0.9, 1.0)}
		walkers.append(w)
	print("[CROWD_WALKERS] walkers=%d preset=%s clear_checks=%s" % [walkers.size(), preset, _crowd != null])


func _process(delta: float) -> void:
	if walkers.is_empty():
		return
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return
	var first: bool = _cam_s < 0.0
	if first:
		_collect_cars()
	_cam_s = _track.get_progress(cam.global_position, _cam_s if not first else Track.UNSET_HINT)
	for w: Dictionary in walkers:
		if first:
			_respawn(w, _rng.randf_range(-BEHIND_M * 0.5, _ahead))
		elif w.walking:
			var next: float = fposmod(float(w.s) + float(w.dir) * float(w.speed) * delta, _track.length)
			if _near_car(next, float(w.side)):
				w.dir = -float(w.dir)  # turn back at a parked car instead of walking through it
			else:
				w.s = next
		var rel: float = _rel(float(w.s))
		if rel < -BEHIND_M or rel > _ahead + 15.0:
			_respawn(w, _rng.randf_range(_ahead * 0.75, _ahead))
		_place(w)


## Track distance of s ahead of the camera, wrapped to (-L/2, L/2].
func _rel(s: float) -> float:
	var d: float = fposmod(s - _cam_s, _track.length)
	return d - _track.length if d > _track.length * 0.5 else d


func _respawn(w: Dictionary, rel: float) -> void:
	for k: int in TRIES:
		var s: float = fposmod(_cam_s + rel + _rng.randf_range(-3.0, 3.0), _track.length)
		var side: float = -1.0 if _rng.randf() < 0.5 else 1.0
		var lat: float = _half + _rng.randf_range(BAND_IN_M, BAND_OUT_M)
		var pos: Vector3 = _pos_at(s, side, lat)
		if _near_car(s, side):
			continue
		if _crowd != null and (not _crowd.call("_clear", _track, pos, s, _half) or _crowd.call("_near_prop", pos)):
			continue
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
	(w.node as Node3D).visible = false  # no clear spot: try again next recycle
	w.s = fposmod(_cam_s - BEHIND_M * 2.0, _track.length)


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
	return _track.get_point_at(s) + t.cross(Vector3.UP).normalized() * side * lat + Vector3.UP * LIFT_M


func _place(w: Dictionary) -> void:
	var s: float = w.s
	var t: Vector3 = _track.get_tangent_at(s)
	t = Vector3(t.x, 0.0, t.z).normalized()
	var yaw: float = atan2(t.x, t.z) + (0.0 if float(w.dir) > 0.0 else PI) if w.walking else atan2(t.x, t.z) + float(w.dir)
	(w.node as Node3D).global_transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * float(w.scale)),
			_pos_at(s, w.side, w.lat))


## Triangles and skinned draws of the visible pool (budget lines in the capture log).
func cost() -> Dictionary:
	var tris: int = 0
	var draws: int = 0
	for w: Dictionary in walkers:
		if (w.node as Node3D).visible:
			draws += 1
			tris += 1100
	return {"walkers": walkers.size(), "draws": draws, "tris": tris}

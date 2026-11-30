class_name RaceWarmup
extends Node
## Pre-race pipeline warm-up (docs/design/HITCHES.md). The Mobile renderer specialises every material on how many omni
## lights, spot lights and reflection probes touch each mesh (each count clamps at 2), so a mesh meets a new pipeline
## the first time it sits under a new light combination. Measured on Bogaz, 30 s after GO: 862 compiles; without the
## car lights 305, without the reflection probes 516.
## Fix: before the countdown the main camera flies the route behind a black card, one view per frame. A "ghost rig"
## rides with the camera: copies of the real cars' meshes and of the player's lamps (headlights, underglow, nitro light,
## the camera's car fill light), switched through the light states the race produces. Every pipeline the race will ask
## for is then compiled while the grid is held. It draws in the main viewport on purpose: a SubViewport compiled
## measurably fewer of the same pipelines (see the doc). The grid timer is held meanwhile and the time spent is
## credited against the grid beat (RaceScene), so the countdown does not start much later.

const STEP_M: float = 60.0  ## route metres between two views
const MAX_STEPS: int = 400  ## cap whatever the track length
const REACH_SCALE: float = 2.0  ## ghost lamps reach this much further than the real ones
const CAM_BACK_M: float = 9.0
const CAM_UP_M: float = 2.6
const LOOK_AHEAD_M: float = 30.0
const RIG_UP_M: float = 0.5
const CAM_FAR_M: float = 900.0
const HOLD_VALUE: float = -1.0e9  ## RaceScene._grid_t while holding
const MIN_BEAT_S: float = 0.5  ## grid beat left after the warm-up
const CARD_LAYER: int = 120

static var guard_s: float = 4.0  ## never hold the grid longer than this (devtools may raise it)
static var diag_no_cars: bool = false  ## devtools: lamps only, no ghost cars
static var diag_states: int = 0  ## devtools: use only the first n light states (0 = all)
static var diag_step_m: float = 0.0  ## devtools: override STEP_M
static var diag_keep_vsync: bool = false  ## devtools: keep vsync on during the warm-up

var steps_visited: PackedFloat32Array = PackedFloat32Array()  ## route offsets with a job issued (tests read this)
var jobs_done: int = 0
var finished: bool = false
var elapsed_s: float = 0.0

var _track: Object = null
var _scene: Object = null  ## owner of the grid hold (RaceScene), may be null in tests
var _offsets: PackedFloat32Array = PackedFloat32Array()
var _states: Array[Vector4i] = []
var _cam: Camera3D = null
var _rig: Node3D = null
var _lamps: Array = []
var _card: CanvasLayer = null
var _job: int = 0
var _job_s: PackedFloat32Array = PackedFloat32Array()  ## route offset of each job
var _job_state: Array[Vector4i] = []  ## light state of each job
var _vsync: DisplayServer.VSyncMode = DisplayServer.VSYNC_ENABLED
var _max_fps: int = 0
var _saved: bool = false  ## vsync and fps cap are changed and still to be restored


## Route offsets to visit: every step_m along length, thinned evenly to at most max_steps.
static func plan(length: float, step_m: float = STEP_M, max_steps: int = MAX_STEPS) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if length <= 0.0 or step_m <= 0.0 or max_steps <= 0:
		return out
	var n: int = mini(max_steps, maxi(1, ceili(length / step_m)))
	for k: int in n:
		out.append(length * float(k) / float(n))
	return out


## Light states worth drawing, x spots (0..2), y underglow, z nitro light, w the camera's car fill light. The player's
## own state with and without nitro, the rivals' idle state, a nitro rival near the camera, and the in-between counts
## (one spot, one or two omni) that decide a mesh's light class at the edge of a headlight cone. Lamps that do not
## exist (day races: no spots, no underglow) are left out.
static func states_for(spots_on: bool, underglow_on: bool, fill_on: bool, spot_count: int = 2) -> Array[Vector4i]:
	var sp: int = spot_count if spots_on else 0
	var ug: int = int(underglow_on)
	var fl: int = int(fill_on)
	var all: Array[Vector4i] = [Vector4i(sp, ug, 0, fl), Vector4i(sp, ug, 1, fl), Vector4i(0, 0, 0, 0), Vector4i(0, 0, 1, fl),
		Vector4i(mini(sp, 1), 0, 0, 0), Vector4i(mini(sp, 1), ug, 1, 0)]
	var out: Array[Vector4i] = []
	for s: Vector4i in all:
		if not out.has(s):
			out.append(s)
	return out


## Adds the warm-up under host and holds scene._grid_t until it is done. track needs length, get_point_at and
## get_point_ahead (Track). scene may carry cars (Array[ArcadeCar]), player (ArcadeCar) and camera for the ghost rig.
static func start(host: Node, track: Object, scene: Object = null) -> RaceWarmup:
	for old: Node in host.get_children():  ## a restart during a warm-up: end the old one now so its restore runs first
		if old is RaceWarmup:
			host.remove_child(old)
			old.queue_free()
	var w := RaceWarmup.new()
	w.name = "RaceWarmup"
	w._track = track
	w._scene = scene
	w._offsets = plan(float(track.get("length")), diag_step_m if diag_step_m > 0.0 else STEP_M)
	host.add_child(w)
	return w


func _ready() -> void:
	var cars: Array = []
	var player: Node3D = null
	var cam_node: Node3D = null
	if _scene != null:
		cars = _scene.get("cars") as Array
		player = _scene.get("player") as Node3D
		cam_node = _scene.get("camera") as Node3D
	var lamps: Array[Light3D] = _player_lamps(player, cam_node)
	var spots_on: bool = false
	var under_on: bool = false
	var fill_on: bool = false
	var spot_count: int = 0
	for l: Light3D in lamps:
		var on: bool = l.is_visible_in_tree()
		match _lamp_kind(l):
			"head":
				spots_on = spots_on or on
				spot_count += 1
			"under":
				under_on = under_on or on
			"fill":
				fill_on = fill_on or on
	_states = states_for(spots_on, under_on, fill_on, clampi(spot_count, 1, 2))
	if diag_states > 0:
		_states = _states.slice(0, diag_states)
	if _offsets.is_empty():
		_finish()
		return
	_plan_jobs()
	_rig = Node3D.new()
	_rig.name = "Rig"
	_build_rig(_rig, _ghost_specs([] if diag_no_cars else cars), lamps, player)
	add_child(_rig)
	_lamps = _rig_lamps(_rig)
	_cam = Camera3D.new()
	_cam.cull_mask &= ~CarLod.MIRROR_LAYER_BIT
	_cam.fov = 85.0
	_cam.far = CAM_FAR_M
	add_child(_cam)
	_cam.current = true
	_card = CanvasLayer.new()  ## black card: the fly-through is never seen
	_card.layer = CARD_LAYER
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(black)
	add_child(_card)
	if diag_keep_vsync:
		return
	_vsync = DisplayServer.window_get_vsync_mode()
	_max_fps = Engine.max_fps
	_saved = true
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)  ## one view per frame: do not wait for the display


func _process(delta: float) -> void:
	if finished:
		return
	elapsed_s += delta
	if _scene != null:
		_scene.set("_grid_t", HOLD_VALUE)
	if _job >= _job_s.size() or elapsed_s > guard_s:
		_finish()
		return
	_place(_job)
	_job += 1
	jobs_done += 1


## Jobs: every route step under every light state.
func _plan_jobs() -> void:
	for s: float in _offsets:
		for st: Vector4i in _states:
			_job_s.append(s)
			_job_state.append(st)


## One job per frame: the rig and camera at the job's route offset, the rig's lamps in the job's light state.
func _place(job: int) -> void:
	var s: float = _job_s[job]
	var st: Vector4i = _job_state[job]
	if steps_visited.is_empty() or steps_visited[steps_visited.size() - 1] != s:
		steps_visited.append(s)
	var pos: Vector3 = (_track.call("get_point_at", s) as Vector3) + Vector3.UP * RIG_UP_M
	var ahead: Vector3 = (_track.call("get_point_ahead", s, LOOK_AHEAD_M) as Vector3) + Vector3.UP * RIG_UP_M
	var dir: Vector3 = ahead - pos
	dir.y = 0.0
	if dir.length() < 0.01:
		dir = Vector3.FORWARD
	dir = dir.normalized()
	_rig.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), pos)
	var eye: Vector3 = pos - dir * CAM_BACK_M + Vector3.UP * CAM_UP_M
	_cam.global_transform = Transform3D(Basis.looking_at(ahead - eye, Vector3.UP), eye)
	var spot_i: int = 0
	for l: Light3D in _lamps:
		match _lamp_kind(l):
			"head":
				l.visible = spot_i < st.x
				spot_i += 1
			"under":
				l.visible = st.y == 1
			"nitro":
				l.visible = st.z == 1
			"fill":
				l.visible = st.w == 1


func _finish() -> void:
	finished = true
	if _scene != null and is_instance_valid(_scene):
		var cam: Camera3D = _scene.get("camera") as Camera3D
		if cam != null and _cam != null:
			cam.make_current()
		_scene.set("_grid_t", clampf(elapsed_s, 0.0, maxf(0.0, RaceScene.GRID_BEAT_S - MIN_BEAT_S)))
	_restore()
	queue_free()


func _exit_tree() -> void:
	_restore()  ## also when the node is freed before _finish (race left or restarted mid warm-up)


func _restore() -> void:
	if not _saved:
		return
	_saved = false
	DisplayServer.window_set_vsync_mode(_vsync)
	Engine.max_fps = _max_fps


## The player's SpotLight3D / OmniLight3D nodes (headlights, underglow, nitro light) and the camera's car fill light.
static func _player_lamps(player: Node3D, cam: Node3D) -> Array[Light3D]:
	var out: Array[Light3D] = []
	if player == null:
		return out
	for n: Node in player.find_children("*", "Light3D", true, false):
		if n is SpotLight3D or n is OmniLight3D:
			out.append(n as Light3D)
	if cam != null:
		for n: Node in cam.find_children("*", "OmniLight3D", true, false):
			out.append(n as Light3D)
	return out


static func _lamp_kind(l: Light3D) -> String:
	if l is SpotLight3D:
		return "head"
	var p: Node = l.get_parent()
	if p != null and p is NitroFlame:
		return "nitro"
	if p != null and p is Camera3D:
		return "fill"
	if l.has_meta("warm_kind"):
		return str(l.get_meta("warm_kind"))
	return "under"


static func _rig_lamps(rig: Node3D) -> Array:
	var out: Array = []
	for n: Node in rig.find_children("*", "Light3D", true, false):
		out.append(n)
	return out


## One entry per distinct mesh+materials among the cars: the source node and its car-local transform.
static func _ghost_specs(cars: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen: Dictionary = {}
	for c: Variant in cars:
		var car: Node3D = c as Node3D
		if car == null or not is_instance_valid(car):
			continue
		var inv: Transform3D = car.global_transform.affine_inverse()
		for n: Node in car.find_children("*", "GeometryInstance3D", true, false):
			var gi: GeometryInstance3D = n as GeometryInstance3D
			if gi is not MeshInstance3D and gi is not MultiMeshInstance3D:
				continue
			if gi.layers != 0 and (gi.layers & ~CarLod.MIRROR_LAYER_BIT) == 0:
				continue  ## mirror-only copies are drawn by the planar mirror camera, not by this one
			var key: String = _geo_key(gi)
			if key.is_empty() or seen.has(key):
				continue
			seen[key] = true
			out.append({"src": gi, "xf": inv * gi.global_transform})
	return out


static func _geo_key(gi: GeometryInstance3D) -> String:
	var k: String = ""
	if gi is MeshInstance3D:
		var mi: MeshInstance3D = gi as MeshInstance3D
		if mi.mesh == null:
			return ""
		k = "m%d" % mi.mesh.get_instance_id()
		for i: int in mi.mesh.get_surface_count():
			var m: Material = mi.get_surface_override_material(i)
			k += "|%d" % (m.get_instance_id() if m != null else 0)
	else:
		var mm: MultiMeshInstance3D = gi as MultiMeshInstance3D
		if mm.multimesh == null:
			return ""
		k = "mm%d" % mm.multimesh.get_instance_id()
	if gi.material_override != null:
		k += "|o%d" % gi.material_override.get_instance_id()
	return k


static func _build_rig(rig: Node3D, ghosts: Array[Dictionary], lamps: Array[Light3D], player: Node3D) -> void:
	for g: Dictionary in ghosts:
		var src: GeometryInstance3D = g["src"] as GeometryInstance3D
		var copy: GeometryInstance3D = null
		if src is MeshInstance3D:
			var mi := MeshInstance3D.new()
			mi.mesh = (src as MeshInstance3D).mesh
			for i: int in mi.mesh.get_surface_count():
				mi.set_surface_override_material(i, (src as MeshInstance3D).get_surface_override_material(i))
			copy = mi
		else:
			var mm := MultiMeshInstance3D.new()
			mm.multimesh = (src as MultiMeshInstance3D).multimesh
			copy = mm
		copy.material_override = src.material_override
		copy.material_overlay = src.material_overlay
		copy.layers = src.layers
		copy.cast_shadow = src.cast_shadow
		copy.transform = g["xf"] as Transform3D
		rig.add_child(copy)
	if player == null:
		return
	var inv: Transform3D = player.global_transform.affine_inverse()
	for l: Light3D in lamps:
		var dup: Light3D = l.duplicate() as Light3D
		dup.set_meta("warm_kind", _lamp_kind(l))
		dup.transform = inv * l.global_transform
		if dup is OmniLight3D:  ## only the count of lights per mesh matters, so a longer reach covers more meshes per view
			(dup as OmniLight3D).omni_range *= REACH_SCALE
		elif dup is SpotLight3D:
			(dup as SpotLight3D).spot_range *= REACH_SCALE
			(dup as SpotLight3D).spot_angle = minf(80.0, (dup as SpotLight3D).spot_angle * REACH_SCALE)
		rig.add_child(dup)

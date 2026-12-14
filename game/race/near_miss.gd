class_name NearMiss
extends Node
## Gap audit row 15: a rival passing close at speed gives a small camera punch and a light buzz.
## A pass is a rival crossing the player's front-back line (either way: it overtakes, or the player overtakes it) within
## PASS_LATERAL_M to the side while the player is at speed. One cue per COOLDOWN_S. Uses only the chase camera's public
## add_trauma(); the punch is scaled by the reduced-motion level, and the buzz follows the haptics toggle (Settings.buzz).
## 2026-12-14: traffic counts too (no punch, the road is full of it) and every close pass whooshes at the passed car.
## RaceScene builds one under its World, so retry() gets a fresh one.

signal near_miss(rival: Node3D, lateral_m: float)

const PASS_LATERAL_M: float = 3.0  ## centre-to-centre side distance at the moment of the pass
const MIN_KMH: float = 80.0  ## the player's speed below which a pass is not a moment
const MAX_LONG_STEP_M: float = 12.0  ## a front-back jump bigger than this in one tick is a reset or teleport, not a pass
const COOLDOWN_S: float = 2.0
const PUNCH_TRAUMA: float = 0.12  ## camera shake added at full motion (a wall scrape tap is in the same range)
const BUZZ_MS: int = 12
const BUZZ_AMP: float = 0.3
const WHOOSH_DB: float = -3.0
const WHOOSH_PITCH: float = 0.7
const WHOOSH_UNIT_M: float = 9.0  ## as CarAudio's far players

var player: ArcadeCar = null
var rivals: Array[Node3D] = []
var camera: ChaseCamera = null
var race: RaceManager = null
var fired: int = 0  ## cues given this race (tests read it)
var _since_s: float = COOLDOWN_S
var _whoosh: AudioStreamPlayer3D = null
var _prev_long: Dictionary = {}  ## rival instance id -> its front-back offset last tick (m, + ahead)


func _ready() -> void:
	_whoosh = AudioStreamPlayer3D.new()
	_whoosh.name = "PassWhoosh"
	_whoosh.bus = AudioLib.BUS_SFX
	_whoosh.stream = AudioLib.get_stream(&"turbo_whoosh")
	_whoosh.volume_db = WHOOSH_DB
	_whoosh.pitch_scale = WHOOSH_PITCH
	_whoosh.unit_size = WHOOSH_UNIT_M
	_whoosh.attenuation_filter_db = 0.0
	add_child(_whoosh)


func setup(p: ArcadeCar, r: Array[Node3D], cam: ChaseCamera, rm: RaceManager) -> void:
	player = p
	rivals = r
	camera = cam
	race = rm
	_prev_long.clear()
	_since_s = COOLDOWN_S


func _physics_process(delta: float) -> void:
	_since_s += delta
	if not is_instance_valid(player) or (race != null and race.state != RaceManager.State.RACING):
		_prev_long.clear()
		return
	var xf: Transform3D = player.global_transform
	var fwd: Vector3 = -xf.basis.z.normalized()
	var right: Vector3 = xf.basis.x.normalized()
	for r: Node3D in rivals:
		if not is_instance_valid(r):
			continue
		var rel: Vector3 = r.global_position - xf.origin
		var lng: float = rel.dot(fwd)
		var id: int = r.get_instance_id()
		var prev: Variant = _prev_long.get(id, null)
		_prev_long[id] = lng
		if prev == null:
			continue
		var crossed: bool = signf(float(prev)) != signf(lng) and absf(lng - float(prev)) < MAX_LONG_STEP_M
		if crossed:
			check_pass(r, absf(rel.dot(right)))


## One crossing: gives the cue when it is close, fast and outside the cooldown. Returns true when it fired.
func check_pass(r: Node3D, lateral_m: float) -> bool:
	if lateral_m > PASS_LATERAL_M or player.speed_kmh < MIN_KMH or _since_s < COOLDOWN_S:
		return false
	_since_s = 0.0
	fired += 1
	if _whoosh != null and _whoosh.is_inside_tree():
		_whoosh.global_position = r.global_position
		_whoosh.play()
	if is_instance_valid(camera) and not r is TrafficCar:
		camera.add_trauma(PUNCH_TRAUMA * ChaseCamera.motion_gain(str(Settings.reduced_motion)))
	Settings.buzz(BUZZ_MS, BUZZ_AMP, true)
	near_miss.emit(r, lateral_m)
	return true

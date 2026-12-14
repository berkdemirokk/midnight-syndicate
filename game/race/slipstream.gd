class_name Slipstream
extends Node
## Close behind a rival (5 to 20 m, under 1.6 m to the side, above 120 km/h) for more than ARM_S the player is pulled along:
## a push of PUSH_MS2 through apply_central_force and nitro fills a little faster. Swinging out to pass keeps it for GRACE_S.
## `fill` (0..1) drives the HUD sign. Only the player gets it. No lines in the air, no blur.
## RaceScene builds one under its World, like NearMiss.

const MIN_KMH: float = 120.0
const GAP_MIN_M: float = 5.0
const GAP_MAX_M: float = 20.0
const SIDE_MAX_M: float = 1.6
const ARM_S: float = 0.5
const GRACE_S: float = 0.6
const PUSH_MS2: float = 2.0
const NITRO_PER_S: float = 0.04  ## on top of the normal fill

var player: ArcadeCar = null
var rivals: Array[ArcadeCar] = []
var race: RaceManager = null
var active: bool = false  ## the push is on
var fill: float = 0.0  ## 0 outside the draft, 0..1 while it builds, 1 while it pushes
var _t: float = 0.0  ## s in the draft
var _grace: float = 0.0  ## s of push left after leaving the draft


func setup(p: ArcadeCar, r: Array[ArcadeCar], rm: RaceManager) -> void:
	player = p
	rivals = r
	race = rm
	_t = 0.0
	_grace = 0.0
	active = false
	fill = 0.0


## True when a car at `rel` (rival minus player, world) is in the draft of a player facing `fwd` at `kmh`.
static func in_draft(rel: Vector3, fwd: Vector3, right: Vector3, kmh: float) -> bool:
	var lng: float = rel.dot(fwd)
	return kmh >= MIN_KMH and lng >= GAP_MIN_M and lng <= GAP_MAX_M and absf(rel.dot(right)) < SIDE_MAX_M


func _physics_process(delta: float) -> void:
	if not is_instance_valid(player) or race == null or race.state != RaceManager.State.RACING:
		_t = 0.0
		_grace = 0.0
		active = false
		fill = 0.0
		return
	var xf: Transform3D = player.global_transform
	var fwd: Vector3 = -xf.basis.z.normalized()
	var right: Vector3 = xf.basis.x.normalized()
	var drafting: bool = false
	for r: ArcadeCar in rivals:
		if is_instance_valid(r) and in_draft(r.global_position - xf.origin, fwd, right, player.speed_kmh):
			drafting = true
			break
	if drafting:
		_t += delta
		if _t > ARM_S:
			_grace = GRACE_S
	else:
		_t = 0.0 if _grace <= 0.0 else _t
		_grace = maxf(_grace - delta, 0.0)
	active = _grace > 0.0 and player.speed_kmh >= MIN_KMH * 0.8
	fill = 1.0 if active else clampf(_t / ARM_S, 0.0, 1.0) * float(drafting)
	if active:
		player.apply_central_force(Vector3(fwd.x, 0.0, fwd.z).normalized() * player.mass * PUSH_MS2)
		player.nitro_amount = minf(player.nitro_amount + NITRO_PER_S * delta, 1.0)

class_name Knockdown
extends Node
## A hard, deliberate hit on a rival (from behind or from the side, at speed) knocks it out of the fight: it spins and slides
## off its line for DOWN_S, then drives on. How: the rival's AIDriver is switched off (no pedals, no steering), the car gets a
## yaw spin and a sideways kick, sparks fly, and the AIDriver comes back on by itself. A watch after that puts a rival that is
## still standing back on the road. Rivals only: no traffic, no police, never online (RaceScene builds none there).
## The player gets a nitro reward, a strong buzz and a sound here; the call-out and the slow motion are RaceScene's.
## RaceScene builds one under its World, like NearMiss.

signal knocked_down(rival: ArcadeCar, contact: Vector3)

const MIN_PLAYER_KMH: float = 90.0
const MIN_CLOSING_MS: float = 7.0  ## the player's speed towards the rival minus the rival's own (25 km/h); a rub is 2-3 m/s
const MIN_PUSH_MS: float = 2.0  ## the player's own speed along the line to the rival: a rival that rams the player does not count
const COOLDOWN_S: float = 20.0  ## ordinary driving: about one a lap-quarter, it stays special
const DOWN_S: float = 0.85
const NEAR_M: float = 6.5  ## rivals this close are checked for contact
const SPIN_RAD_S: float = 2.5  ## brief slide, then let the driver countersteer
const SPIN_S: float = 0.45
const KICK_MS: float = 3.5  ## sideways speed given to the rival
const KEEP_SPEED: float = 0.95  ## share of his speed the player keeps through the hit
const SPEED_KEEP: float = 0.85
const DECEL_MS2: float = 3.0  ## the rival's coasting braking while it is down
const NITRO_REWARD: float = 0.25
const BUZZ_MS: int = 45
const BUZZ_AMP: float = 1.0
const WATCH_S: float = 3.5  ## after the AI is back: a rival still slower than WATCH_KMH is put back on the road
const WATCH_KMH: float = 20.0
const REPLACE_AHEAD_M: float = 5.0
const REPLACE_KMH: float = 55.0
const HISTORY: int = 4  ## ticks of velocity kept: the contact is seen a tick or two after it happened

var player: ArcadeCar = null
var rivals: Array[ArcadeCar] = []
var track: Track = null
var race: RaceManager = null
var fired: int = 0  ## knockdowns this race (tests read it)
var _since_s: float = COOLDOWN_S
var _down: Dictionary = {}  ## rival -> seconds of knockdown left
var _watch: Dictionary = {}  ## rival -> seconds of recovery watch left
var _spin: Dictionary = {}  ## rival -> Vector2(side, seconds of spin left): the car's own yaw cap would kill a spin set as velocity, so the body is turned directly
var _vel: Dictionary = {}  ## car -> Array[Vector3] of its last velocities, newest last


func setup(p: ArcadeCar, r: Array[ArcadeCar], t: Track, rm: RaceManager) -> void:
	player = p
	rivals = r
	track = t
	race = rm
	_since_s = COOLDOWN_S
	_down.clear()
	_watch.clear()
	_spin.clear()
	_vel.clear()


## The player's speed towards the rival minus the rival's own along the same line (m/s). n = unit line from player to rival.
static func closing_ms(v_player: Vector3, v_rival: Vector3, n: Vector3) -> float:
	return (v_player - v_rival).dot(n)


func is_down(r: ArcadeCar) -> bool:
	return _down.has(r)


func _physics_process(delta: float) -> void:
	_since_s += delta
	if not is_instance_valid(player):
		return
	var racing: bool = race != null and race.state == RaceManager.State.RACING
	_tick_down(delta, racing)
	if racing and _since_s >= COOLDOWN_S:
		_look_for_hit()
	_remember(player)
	for r: ArcadeCar in rivals:
		if is_instance_valid(r):
			_remember(r)


func _remember(c: ArcadeCar) -> void:
	var h: Array = _vel.get(c, [])
	h.append(c.linear_velocity)
	if h.size() > HISTORY:
		h.pop_front()
	_vel[c] = h


func _look_for_hit() -> void:
	var near: Array[ArcadeCar] = []
	for r: ArcadeCar in rivals:
		if is_instance_valid(r) and not _down.has(r) and r.global_position.distance_to(player.global_position) < NEAR_M:
			near.append(r)
	if near.is_empty():
		return
	var touching: Array[Node3D] = player.get_colliding_bodies()
	var fwd: Vector3 = -player.global_transform.basis.z
	for r: ArcadeCar in near:
		if not touching.has(r) or not _vel.has(player) or not _vel.has(r):
			continue
		var line: Vector3 = r.global_position - player.global_position
		line.y = 0.0
		if line.length() < 0.1:
			continue
		var n: Vector3 = line.normalized()
		if n.dot(Vector3(fwd.x, 0.0, fwd.z).normalized()) < -0.2:
			continue  # the rival is behind the player: not a hit by the player
		var vp: Vector3 = (_vel[player] as Array)[0]
		var vr: Vector3 = (_vel[r] as Array)[0]
		if check_hit(r, closing_ms(vp, vr, n), vp.dot(n), vp.length() * 3.6):
			if player.linear_velocity.length() < vp.length() * KEEP_SPEED:  # the player keeps about all his speed
				player.linear_velocity = Vector3(vp.x, player.linear_velocity.y, vp.z) * KEEP_SPEED
			return


## One contact: knocks the rival down when it is hard, deliberate and fast enough. Returns true when it did.
func check_hit(r: ArcadeCar, closing: float, push: float, player_kmh: float) -> bool:
	if _since_s < COOLDOWN_S or _down.has(r) or player_kmh < MIN_PLAYER_KMH or closing < MIN_CLOSING_MS or push < MIN_PUSH_MS:
		return false
	var ai: AIDriver = r.get_node_or_null("AIDriver") as AIDriver
	if ai == null:
		return false
	_since_s = 0.0
	fired += 1
	_down[r] = DOWN_S
	_watch.erase(r)
	ai.enabled = false
	r.input.clear()
	r.catch_up = 0.0  # a disabled AIDriver no longer updates it: the catch-up grip would shorten the spin
	var right: Vector3 = player.global_transform.basis.x
	var side: float = 1.0 if (r.global_position - player.global_position).dot(right) >= 0.0 else -1.0
	var v: Vector3 = r.linear_velocity * SPEED_KEEP + right * side * KICK_MS
	r.linear_velocity = v
	# Forward is -Z. Positive yaw turns left, so yaw away from the player.
	r.angular_velocity = Vector3(0.0, -side * SPIN_RAD_S, 0.0)
	_spin[r] = Vector2(-side, SPIN_S)
	var contact: Vector3 = (r.global_position + player.global_position) * 0.5 + Vector3(0.0, 0.4, 0.0)
	for c: Node in r.get_children():
		if c is CarFx:
			(c as CarFx).sparks.burst(contact)
	player.nitro_amount = minf(player.nitro_amount + NITRO_REWARD, 1.0)
	Settings.buzz(BUZZ_MS, BUZZ_AMP, true)
	UiSounds.play(&"impact_heavy", -1.0, 0.9)
	knocked_down.emit(r, contact)
	return true


func _tick_down(delta: float, racing: bool) -> void:
	for r: ArcadeCar in _down.keys():
		if not is_instance_valid(r):
			_down.erase(r)
			continue
		_down[r] = float(_down[r]) - delta
		_turn(r, delta)
		var h: Vector3 = Vector3(r.linear_velocity.x, 0.0, r.linear_velocity.z)
		if h.length() > 0.5:
			r.apply_central_force(-h.normalized() * r.mass * DECEL_MS2)
		if float(_down[r]) <= 0.0 or not racing:
			_down.erase(r)
			_spin.erase(r)
			var ai: AIDriver = r.get_node_or_null("AIDriver") as AIDriver
			if ai != null:
				ai.enabled = true
			_watch[r] = WATCH_S
	for r: ArcadeCar in _watch.keys():
		if not is_instance_valid(r):
			_watch.erase(r)
			continue
		_watch[r] = float(_watch[r]) - delta
		if float(_watch[r]) <= 0.0:
			_watch.erase(r)
			if racing and r.speed_kmh < WATCH_KMH:
				_put_back(r)


func _turn(r: ArcadeCar, delta: float) -> void:
	var sp: Vector2 = _spin.get(r, Vector2.ZERO)
	if sp.y <= 0.0:
		return
	var rate: float = SPIN_RAD_S * sp.y / SPIN_S * sp.x
	var xf: Transform3D = r.global_transform
	r.global_transform = Transform3D(xf.basis.rotated(Vector3.UP, rate * delta).orthonormalized(), xf.origin)
	_spin[r] = Vector2(sp.x, sp.y - delta)


## The AI's own recovery did not get it going: back onto the line a little ahead, already rolling.
func _put_back(r: ArcadeCar) -> void:
	if track == null:
		return
	var s: float = track.get_progress(r.global_position)
	var t: Vector3 = track.get_tangent_at(s)
	var p: Vector3 = track.get_point_at(s + REPLACE_AHEAD_M)
	r.reset_to(Transform3D(Basis.looking_at(t, Vector3.UP), p + Vector3(0.0, RaceScene.CAR_RESET_HEIGHT_M, 0.0)), false)
	r.linear_velocity = t * REPLACE_KMH / 3.6


func _exit_tree() -> void:
	for r: ArcadeCar in _down.keys():  # leaving mid-knockdown: no rival stays switched off
		if is_instance_valid(r):
			var ai: AIDriver = r.get_node_or_null("AIDriver") as AIDriver
			if ai != null:
				ai.enabled = true

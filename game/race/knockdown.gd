class_name Knockdown
extends Node
## A hard hit makes a rival slide out of the racing line. Turn its nose with the lateral impulse, then
## return the wheel to the AI. Jolt owns the body throughout the slide. Offline rivals only.
## The player gets a nitro reward, a strong buzz and a sound here; the call-out and the slow motion are RaceScene's.
## RaceScene builds one under its World, like NearMiss.

signal knocked_down(rival: ArcadeCar, contact: Vector3)

const MIN_PLAYER_KMH: float = 90.0
const MIN_CLOSING_MS: float = 7.0  ## the player's speed towards the rival minus the rival's own (25 km/h); a rub is 2-3 m/s
const MIN_PUSH_MS: float = 2.0  ## the player's own speed along the line to the rival: a rival that rams the player does not count
const COOLDOWN_S: float = 20.0  ## ordinary driving: about one a lap-quarter, it stays special
const DOWN_S: float = 0.9
const NEAR_M: float = 6.5  ## rivals this close are checked for contact
const YAW_KICK_RAD_S: float = 0.75
const KICK_MS: float = 7.5
const SIDE_ACCEL_MS2: float = 24.0
const MAX_EXIT_BOOST_MS: float = 4.0
const SEPARATION_S: float = 0.45
const GAP_M: float = 3.0
const CLEARANCE_M: float = 3.5  ## space for the slide and half the car
const KEEP_SPEED: float = 0.85  ## share of his speed the player keeps through the hit
const DECEL_MS2: float = 12.0  ## the rival's coasting braking while it is down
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
var _side: Dictionary = {}
var _watch: Dictionary = {}  ## rival -> seconds of recovery watch left
var _vel: Dictionary = {}  ## car -> Array[Vector3] of its last velocities, newest last


func setup(p: ArcadeCar, r: Array[ArcadeCar], t: Track, rm: RaceManager) -> void:
	player = p
	rivals = r
	track = t
	race = rm
	_since_s = COOLDOWN_S
	_down.clear()
	_side.clear()
	_watch.clear()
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
	var racing: bool = race != null and race.state == RaceManager.State.RACING and not race.player_finished()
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
			if n.dot(fwd) > 0.8 and not player.is_drifting and absf(player.input.steer) < 0.1:
				player.angular_velocity.y = clampf(player.angular_velocity.y, -0.1, 0.1)
			if player.linear_velocity.length() < vp.length() * KEEP_SPEED:  # the player keeps about all his speed
				player.linear_velocity = Vector3(vp.x * KEEP_SPEED, player.linear_velocity.y, vp.z * KEEP_SPEED)
			return


## One contact: knocks the rival down when it is hard, deliberate and fast enough. Returns true when it did.
func check_hit(r: ArcadeCar, closing: float, push: float, player_kmh: float) -> bool:
	if race != null and race.player_finished():
		return false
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
	_begin_slide(r)
	var contact: Vector3 = (r.global_position + player.global_position) * 0.5 + Vector3(0.0, 0.4, 0.0)
	for c: Node in r.get_children():
		if c is CarFx:
			(c as CarFx).sparks.burst(contact)
	player.nitro_amount = minf(player.nitro_amount + NITRO_REWARD, 1.0)
	Settings.buzz(BUZZ_MS, BUZZ_AMP, true)
	UiSounds.play(&"impact_heavy", -1.0, 0.9)
	knocked_down.emit(r, contact)
	return true


## Choose a side once. At a kerb a rear hit can deflect inwards, but never push a broadside through the player.
func _begin_slide(r: ArcadeCar) -> void:
	var gap: Vector3 = r.global_position - player.global_position
	var right: Vector3 = player.global_basis.x.slide(Vector3.UP).normalized()
	var side: float = 1.0 if gap.dot(right) >= 0.0 else -1.0
	var rear: bool = gap.dot(-player.global_basis.z) > 2.5
	if track != null:
		var s: float = track.get_progress(r.global_position)
		var tangent: Vector3 = track.get_tangent_at(s)
		right = Vector3(-tangent.z, 0.0, tangent.x).normalized()
		var span: Vector2 = track.get_kerb_span(s)
		var lat: float = track.get_lateral_offset(r.global_position, s)
		if rear and minf(lat - span.x, span.y - lat) < CLEARANCE_M:
			side = 1.0 if lat - span.x < span.y - lat else -1.0
	_side[r] = side
	var forward := Vector3(right.z, 0.0, -right.x)
	var speed: float = forward.dot(r.linear_velocity)
	if rear and speed > 0.0:
		# Leave room for the sideways impulse before slowing the rival.
		speed += clampf(forward.dot(player.linear_velocity) + 2.0 - speed, 0.0, MAX_EXIT_BOOST_MS)
	r.linear_velocity = forward * speed + right * side * KICK_MS + Vector3.UP * r.linear_velocity.y
	# A positive yaw turns Godot's -Z nose to the left.
	r.angular_velocity.y = -side * YAW_KICK_RAD_S


func _guide_slide(r: ArcadeCar, elapsed: float, delta: float) -> void:
	var h: Vector3 = r.linear_velocity.slide(Vector3.UP)
	if track != null:
		var t: Vector3 = track.get_tangent_at(track.get_progress(r.global_position))
		var right := Vector3(-t.z, 0.0, t.x).normalized()
		var side: float = _side[r]
		var remaining: float = GAP_M - (r.global_position - player.global_position).dot(right) * side
		if elapsed < SEPARATION_S and remaining > 0.0:
			var required: float = minf(KICK_MS, remaining * 6.0)
			var speed: float = h.dot(right) * side
			if speed < required:
				r.linear_velocity += right * side * minf(required - speed, delta * SIDE_ACCEL_MS2)
		var error: float = (-r.global_basis.z).signed_angle_to(t, Vector3.UP)
		var rate: float = clampf(error * 6.0, -1.0, 1.0)
		r.angular_velocity.y = lerpf(r.angular_velocity.y, rate, minf(1.0, delta * 10.0))
	if h.length() > 0.5 and elapsed > SEPARATION_S:
		r.apply_central_force(-h.normalized() * r.mass * DECEL_MS2)


func _tick_down(delta: float, racing: bool) -> void:
	for r: ArcadeCar in _down.keys():
		if not is_instance_valid(r):
			_down.erase(r)
			_side.erase(r)
			continue
		_down[r] = float(_down[r]) - delta
		if racing:
			_guide_slide(r, DOWN_S - float(_down[r]), delta)
		if float(_down[r]) <= 0.0 or not racing:
			_down.erase(r)
			_side.erase(r)
			var ai: AIDriver = r.get_node_or_null("AIDriver") as AIDriver
			if ai != null:
				ai.enabled = true
			if racing:
				_watch[r] = WATCH_S
	for r: ArcadeCar in _watch.keys():
		if not racing or not is_instance_valid(r):
			_watch.erase(r)
			continue
		_watch[r] = float(_watch[r]) - delta
		if float(_watch[r]) <= 0.0:
			_watch.erase(r)
			if racing and r.speed_kmh < WATCH_KMH:
				_put_back(r)


## The AI's own recovery did not get it going: back onto the line a little ahead, already rolling.
func _put_back(r: ArcadeCar) -> void:
	if track == null:
		return
	var s: float = track.get_progress(r.global_position) + REPLACE_AHEAD_M
	var p: Vector3 = track.get_point_at(s)
	var ai := r.get_node_or_null("AIDriver") as AIDriver
	if ai == null or not ai._spot_free(p):
		return
	var t: Vector3 = track.get_tangent_at(s)
	r.reset_to(Transform3D(Basis.looking_at(t, Vector3.UP), p + Vector3(0.0, RaceScene.CAR_RESET_HEIGHT_M, 0.0)), false)
	r.linear_velocity = t * REPLACE_KMH / 3.6


func _exit_tree() -> void:
	for r: ArcadeCar in _down.keys():  # leaving mid-knockdown: no rival stays switched off
		if is_instance_valid(r):
			var ai: AIDriver = r.get_node_or_null("AIDriver") as AIDriver
			if ai != null:
				ai.enabled = true

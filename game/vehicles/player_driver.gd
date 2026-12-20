class_name PlayerDriver
extends Node
## Writes car.input every physics tick from the keyboard, the left stick, tilt or the touch setters.
## Keyboard steering ramps toward its target; the stick is used directly. Options come from the
## Settings autoload (auto_accelerate, steering_mode) when it exists, otherwise from the fallbacks.
## Assist mode adds a capped steer toward the racing line on top of the manual input (WP-A4).

signal reset_requested

const MODE_TILT: String = "tilt"
const MODE_ASSIST: String = "assist"
## Touch brake-tap drift: a short tap of the brake pad while steering hard starts a drift (as the DRIFT button does);
## holding the pad still only brakes. Overnight round 2026-12-08: the drift entry has to be easy with thumbs.
const TAP_DRIFT_MAX_S: float = 0.3  ## a press released within this is a tap
const TAP_DRIFT_STEER: float = 0.6  ## steer at release that turns the tap into a drift
const TAP_DRIFT_PULSE_S: float = 0.25  ## handbrake pulse the tap sends (the DRIFT button tap the entry probe used)
const TAP_DRIFT_MIN_KMH: float = 80.0
const TAP_DRIFT_MAX_KMH: float = 180.0  ## above this a tap is only a brake: a drift from 187 km/h sheared the car into the wall (review 2026-12-15)
const TAP_DRIFT_STEER_HOLD_S: float = 0.12  ## the steer must have been at TAP_DRIFT_STEER this long: a trail-brake tap at turn-in is no drift request
## Touch NITRO pad: a press shorter than this latches the burn (a tap is what the coach asks for) until the tank is empty,
## the brake pad is pressed or the pad is tapped again. A held pad works as before.
const NITRO_TAP_S: float = 0.25
const NITRO_LATCH_CHECK_S: float = 0.15  ## a latch that has not started a burn by then (tank below the start charge) is dropped
const ASSIST_LOOK_S: float = 0.6  ## s, the racing line point the assist steers at is this far ahead at the current speed
const ASSIST_LOOK_MIN_M: float = 12.0  ## m, look-ahead floor (the plan's 12 m). A fixed 12 m gave 21 body contacts on bogaz, a fixed 30 m 2-20 (chaotic)
const ASSIST_LOOK_MAX_M: float = 45.0  ## m, look-ahead cap (AIDriver's look_ahead_max)
const ASSIST_SPEED_MARGIN: float = 0.9  ## the speed hold targets this share of the autopilot's line speed: the capped steer cannot turn as hard as the AI
const ASSIST_SPEED_AHEAD_S: float = 0.6  ## s, the speed target is also read this far ahead (as AIDriver does)
const ASSIST_SPEED_AHEAD_M: float = 40.0  ## m, cap of that look-ahead
const ASSIST_THROTTLE_GAIN: float = 0.5  ## throttle per m/s below the target (AIDriver's gain)
const ASSIST_BRAKE_GAIN: float = 0.2  ## brake per m/s above the target (AIDriver's gain)
const ALIGN_MIN_KMH: float = 30.0
const ALIGN_MAX_RAD: float = PI / 3.0  ## pointing further away from the road than this the car does not straighten itself
## Second half of the pad ramp: one tap at 200 km/h moved the car 2.8-4.2 m until 2026-12-14. The first answer keeps its speed.
const PAD_FINE_FROM: float = 0.25  ## steer beyond which the ramp slows
const PAD_FINE_MULT: float = 0.55  ## at PAD_FINE_FULL_KMH and above; 0.4 misses 90 % lock in 0.3 s (test_touch_steer)
const PAD_FINE_START_KMH: float = 80.0
const PAD_FINE_FULL_KMH: float = 200.0
## Start of a new pad press at speed (DIRECTIVE #055 D): the ramp begins at PAD_EASE_MIN of its rate and is back to full after
## PAD_EASE_S of holding, so a 0.1 s tap at 200 km/h moves the car about 1.3 m. Nothing below 80 km/h, full effect at 200.
const PAD_EASE_MIN: float = 0.17  ## 0.15 until 2026-12-15 (1.24 m measured): the first tenth of a press read as no answer. 0.25 / 0.12 s would be 1.8 m, past the 1.0-1.5 m of #055 D
const PAD_EASE_S: float = 0.14
const PAD_STEER_REF: float = 4.4  ## the starter's spec.steer_speed: its pad ramp is the reference
const PAD_CAR_MULT_MIN: float = 0.85
const PAD_CAR_MULT_MAX: float = 1.2
const PAD_DEVICE: int = 0
const STICK_AXIS: int = JOY_AXIS_LEFT_X
const MIN_DIV: float = 0.0001  ## divisor floor, not a tunable

@export var enabled: bool = true
@export var car_path: NodePath  ## empty = the parent node, which must be an ArcadeCar
@export var auto_accelerate_fallback: bool = true  ## used when Settings has no auto_accelerate
@export var steering_mode_fallback: String = "buttons"  ## buttons | tilt
@export_group("Keyboard steering")
@export var turn_rate_low: float = 6.0  ## steer units per second at standstill
@export var turn_rate_high: float = 2.2  ## steer units per second at speed_norm_kmh and above
@export var centre_rate_mult: float = 2.5  ## returning to centre is this many times faster than turning in
@export var speed_norm_kmh: float = 286.0  ## speed at which turn_rate_high applies
@export_group("Touch steering")
@export var touch_turn_rate_low: float = 7.0  ## steer units per second toward a touch zone at standstill (full lock in 0.14 s)
@export var touch_turn_rate_high: float = 6.0  ## the same at touch_speed_norm_kmh and above (full lock in 0.17 s); was 3.0 with the car's own follow lag on top, which read as no answer on the iPhone
@export var touch_speed_norm_kmh: float = 200.0  ## speed at which touch_turn_rate_high applies
@export var align_rate: float = 8.0  ## 1/s. With no pad held the car turns back along the road at this rate (see _align_steer); 0 = off
@export var align_cap_deg: float = 3.0  ## and with at most this wheel angle
@export var align_in_s: float = 0.15  ## it fades in over this time after the pad is let go
@export_group("Stick")
@export var stick_deadzone: float = 0.15
@export var stick_exponent: float = 1.6
@export_group("Tilt")
@export var tilt_deadzone: float = 0.05  ## fraction of tilt_full_ms2
@export var tilt_full_ms2: float = 4.0  ## accelerometer reading (m/s^2) that gives full steer
@export var tilt_exponent: float = 1.4
@export var tilt_invert: bool = false
@export_group("Steer assist")
@export var assist_cap_deg: float = 6.0  ## largest wheel angle the assist adds (degrees); manual input adds on top

## Steer written to car.input (-1 left .. +1 right). Read by tests and the HUD.
var steer: float = 0.0
var touch_steer: float = 0.0
var _touch_source: bool = false  ## the last steer came from the touch pad (not the keyboard or a stick): VehicleInput.steer_direct
var touch_brake: bool = false
var touch_nitro: bool = false
var touch_handbrake: bool = false
var _pad_held_s: float = 0.0  ## seconds the current steer pad (one side) has been held, 0 when none
var _pad_side: float = 0.0
var _brake_press_s: float = -1.0  ## seconds the touch brake pad has been held, -1 when up
var _tap_drift_s: float = 0.0  ## handbrake pulse left from a brake tap
var _hard_steer_s: float = 0.0  ## seconds the steer has been at TAP_DRIFT_STEER or more
var _nitro_press_s: float = -1.0  ## seconds the touch nitro pad has been held, -1 when up
var _nitro_latched: bool = false  ## a short press keeps the burn on (see NITRO_TAP_S)
var _nitro_latch_s: float = 0.0
var _nitro_second_tap: bool = false  ## the press that came while latched: it ends the burn and never latches again
var race_over := false
var touch_device: bool = DisplayServer.is_touchscreen_available()  ## touch has no gas zone: auto throttle is forced (test seam)

var _pads_prev: int = 0  ## touch pads held last tick, as bits (_pads_held)
var _grid_tapped: bool = false  ## a pad was pressed while the car waited on the grid: the throttle is on until GO

var _car: ArcadeCar = null
var _settings: Node = null
var _tilt_neutral: Vector3 = Vector3.ZERO
var _tilt_calibrated: bool = false
var _track: Track = null  ## for assist mode, found once by _find_track
var _track_searched: bool = false
var _track_s: float = -1.0  ## track progress hint for assist mode (-1 = search the whole line)
var _align_w: float = 0.0  ## 0..1, share of the alignment steer in use
var assist_steer_last: float = 0.0  ## assist steer applied this physics tick, -1..1 (read-only for tests and HUD)


func _ready() -> void:
	if not car_path.is_empty():
		_car = get_node_or_null(car_path) as ArcadeCar
	else:
		_car = get_parent() as ArcadeCar
	if _car == null:
		push_error("PlayerDriver needs an ArcadeCar as its parent or car_path")
	else:
		_car.drift_servo = true  # the drift angle follows the player's steer (ArcadeCar step 8)
	_settings = get_node_or_null("/root/Settings")


# A quick press and release can both arrive before the next physics tick.
static func _action_strength(action: StringName) -> float:
	var strength := Input.get_action_strength(action)
	return 1.0 if strength == 0.0 and Input.is_action_just_pressed(action) else strength


func _physics_process(delta: float) -> void:
	if _car == null:
		return
	var vi: VehicleInput = _car.input
	var pads: int = _pads_held()
	var pad_pressed: bool = (pads & ~_pads_prev) != 0
	_pads_prev = pads
	if not enabled or race_over:
		vi.clear()
		# Holding the brake at walking speed would engage reverse.
		if race_over and _car.forward_speed > maxf(1.0, _car.spec.reverse_engage_ms):
			vi.brake = 1.0
		steer = 0.0
		return
	var pedal := _action_strength(&"accelerate")
	if touch_device and _car.is_frozen_for_grid():
		# No throttle pedal on a phone: until 2026-12-14 the automatic throttle was held from the first lamp, so a perfect
		# start was out of reach. A new press on any pad is the throttle here, and nothing else acts before GO.
		_grid_tapped = _grid_tapped or pad_pressed
		vi.clear()
		steer = 0.0
		vi.throttle = 1.0 if _grid_tapped else pedal
		return
	_grid_tapped = false
	var brake_in: float = maxf(_action_strength(&"brake"), 1.0 if touch_brake else 0.0)
	var throttle: float = 0.0
	if brake_in <= 0.0:
		throttle = 1.0 if _auto_accelerate() else pedal
	if _setting_str("steering_mode", steering_mode_fallback) == MODE_ASSIST and pedal <= 0.0 and brake_in <= 0.0:
		var sp: Vector2 = _assist_speed()  # no pedal held: without it a zero-input lap ends in the walls at top speed; a held pedal stays manual
		throttle = minf(throttle, sp.x)
		brake_in = maxf(brake_in, sp.y)
	vi.throttle = throttle
	vi.brake = brake_in
	vi.steer = _update_steer(delta)
	vi.steer_direct = _touch_source and _setting_str("steering_mode", steering_mode_fallback) != MODE_TILT
	vi.handbrake = _handbrake_in(delta, vi.steer)
	vi.nitro = (_nitro_in(delta, brake_in > 0.0) or _action_strength(&"nitro") > 0.0) and brake_in <= 0.0  # no burn against the player's own brake
	if Input.is_action_just_pressed("reset_car"):
		reset_requested.emit()


## The touch pads held now, one bit each; left and right are two pads.
func _pads_held() -> int:
	return int(touch_nitro) | int(touch_handbrake) << 1 | int(touch_brake) << 2 | int(touch_steer < 0.0) << 3 | int(touch_steer > 0.0) << 4


## Manual handbrake and the pulse from a short touch brake tap during a hard turn.
func _handbrake_in(delta: float, steer_now: float) -> bool:
	_tap_drift_s = maxf(_tap_drift_s - delta, 0.0)
	_hard_steer_s = _hard_steer_s + delta if absf(steer_now) >= TAP_DRIFT_STEER else 0.0
	if touch_handbrake or _action_strength(&"handbrake") > 0.0:
		# A brake press overlapping manual drift cannot also be a tap on release.
		cancel_brake_tap()
		return true
	if touch_brake:
		_brake_press_s = 0.0 if _brake_press_s < 0.0 else _brake_press_s + delta
	elif _brake_press_s >= 0.0:
		if _brake_press_s <= TAP_DRIFT_MAX_S and absf(steer_now) >= TAP_DRIFT_STEER and _hard_steer_s >= TAP_DRIFT_STEER_HOLD_S \
				and _car.speed_kmh >= TAP_DRIFT_MIN_KMH and _car.speed_kmh <= TAP_DRIFT_MAX_KMH:
			_tap_drift_s = TAP_DRIFT_PULSE_S
		_brake_press_s = -1.0
	return _tap_drift_s > 0.0


## The nitro key this tick: the held pad, or the latch a short press left (NITRO_TAP_S).
func _nitro_in(delta: float, braking: bool) -> bool:
	if touch_nitro:
		if _nitro_press_s < 0.0:
			_nitro_press_s = 0.0
			_nitro_second_tap = _nitro_latched
			_nitro_latched = false
		else:
			_nitro_press_s += delta
		if braking:
			_nitro_press_s = INF  # releasing both pads together must not start a fresh burn
	elif _nitro_press_s >= 0.0:
		if _nitro_press_s < NITRO_TAP_S and not _nitro_second_tap:
			_nitro_latched = true
			_nitro_latch_s = 0.0
		_nitro_press_s = -1.0
		_nitro_second_tap = false
	if _nitro_latched:
		_nitro_latch_s += delta
		if braking or (_nitro_latch_s > NITRO_LATCH_CHECK_S and not _car.nitro_active):  # brake, empty tank or no start
			_nitro_latched = false
	return touch_nitro or _nitro_latched


## A slide between pedals is one gesture. Ignore any tap until the brake is up.
func cancel_brake_tap() -> void:
	_brake_press_s = INF if touch_brake else -1.0
	_tap_drift_s = 0.0


## Interrupted touches are not deliberate releases. Preserve any pad still held by another finger.
func cancel_touch_taps(brake: bool = true, nitro: bool = true) -> void:
	if brake and not touch_brake:
		cancel_brake_tap()
	if nitro and not touch_nitro:
		_nitro_press_s = -1.0
		_nitro_latched = false


func set_touch_steer(value: float) -> void:
	touch_steer = clampf(value, -1.0, 1.0)
	if touch_steer != 0.0:
		_touch_source = true


func set_touch_brake(on: bool) -> void:
	touch_brake = on


func set_touch_nitro(on: bool) -> void:
	touch_nitro = on


func set_touch_handbrake(on: bool) -> void:
	touch_handbrake = on


## Assist mode steers on this track. Without it the driver finds the first Track in the tree (shortcut, see _ensure_track).
func set_track(track: Track) -> void:
	_track = track
	_track_searched = true


## Sets the neutral tilt to the device's current pose. Also runs once automatically.
func calibrate_tilt() -> void:
	_tilt_neutral = Input.get_accelerometer()
	_tilt_calibrated = true


func _update_steer(delta: float) -> float:
	var mode: String = _setting_str("steering_mode", steering_mode_fallback)
	if mode == MODE_TILT:
		steer = _tilt_steer()
		return steer
	var manual: float = _manual_steer(delta)
	if mode == MODE_ASSIST:
		assist_steer_last = _assist_steer()
		# Never pull across centre against the player's steering, including at drift entry.
		# The wheel can still point the old way after the player switches pads.
		if manual * assist_steer_last < 0.0 or (_touch_source and touch_steer * assist_steer_last < 0.0):
			assist_steer_last = 0.0
		return clampf(manual + assist_steer_last, -1.0, 1.0)  # steer keeps the manual value only (ramp state)
	return manual + _align_steer(manual, delta)


func _manual_steer(delta: float) -> float:
	var stick: float = _shape(Input.get_joy_axis(PAD_DEVICE, STICK_AXIS), stick_deadzone, stick_exponent)
	if stick != 0.0:
		_touch_source = false
		steer = stick
		return steer
	var target: float = touch_steer
	if target == 0.0:
		target = (1.0 if _action_strength(&"steer_right") > 0.0 else 0.0) \
			- (1.0 if _action_strength(&"steer_left") > 0.0 else 0.0)
		if target != 0.0:
			_touch_source = false
	var high: float = clampf(_car.speed_kmh / maxf(speed_norm_kmh, MIN_DIV), 0.0, 1.0)
	var rate: float = lerpf(turn_rate_low, turn_rate_high, high)
	if touch_steer != 0.0:
		# the pad is binary: a 14/s ramp (full lock in 70 ms) turned a tap at 120 km/h into a spin, so the ramp is speed-scaled
		rate = lerpf(touch_turn_rate_low, touch_turn_rate_high, clampf(_car.speed_kmh / maxf(touch_speed_norm_kmh, MIN_DIV), 0.0, 1.0))
		if _car.spec != null:
			rate *= pad_car_mult(_car.spec.steer_speed)
		if touch_steer != _pad_side:
			_pad_side = touch_steer
			_pad_held_s = 0.0
		if not touch_handbrake and not _car.is_drifting:
			rate *= pad_fine_mult(steer, touch_steer, _car.speed_kmh) * pad_ease_mult(_pad_held_s, _car.speed_kmh)
		_pad_held_s += delta
	else:
		_pad_side = 0.0
		_pad_held_s = 0.0
	# Unwind in real time on release and touch reversals. Once the wheel crosses
	# centre, steer_step spends the remaining tick at the normal turn-in rate.
	var centre_mult := centre_rate_mult
	if (target == 0.0 or (touch_steer != 0.0 and steer * target < 0.0)) and is_equal_approx(Engine.time_scale, SlowMo.OFFLINE_PACE):
		centre_mult /= SlowMo.OFFLINE_PACE
	steer = steer_step(steer, target, rate, centre_mult, delta)
	return steer


## Share of the pad ramp rate in use: a tap at speed is a correction, a held pad still reaches full lock.
static func pad_fine_mult(current: float, target: float, kmh: float) -> float:
	if absf(current) < PAD_FINE_FROM or signf(current) != signf(target):
		return 1.0
	return lerpf(1.0, PAD_FINE_MULT, clampf((kmh - PAD_FINE_START_KMH) / (PAD_FINE_FULL_KMH - PAD_FINE_START_KMH), 0.0, 1.0))


## Share of the ramp rate while a new pad press is young: small at speed, 1.0 below 80 km/h and once held PAD_EASE_S.
static func pad_ease_mult(held_s: float, kmh: float) -> float:
	var at_speed: float = clampf((kmh - PAD_FINE_START_KMH) / (PAD_FINE_FULL_KMH - PAD_FINE_START_KMH), 0.0, 1.0)
	return lerpf(1.0, lerpf(PAD_EASE_MIN, 1.0, pow(clampf(held_s / PAD_EASE_S, 0.0, 1.0), 2.0)), at_speed)


## Pad ramp scale of a car against the starter: the spec's steer_speed, clamped. The starter is exactly 1.0.
static func pad_car_mult(steer_speed: float) -> float:
	return clampf(steer_speed / PAD_STEER_REF, PAD_CAR_MULT_MIN, PAD_CAR_MULT_MAX)


## One ramp step toward target. Movement toward centre runs at rate * centre_mult; a reversal (steer and target on
## opposite sides) crosses the centre at that quicker rate, then builds the new lock at rate. Steady state is unchanged.
static func steer_step(current: float, target: float, rate: float, centre_mult: float, delta: float) -> float:
	var budget: float = delta  ## time left in this step
	var cur: float = current
	if cur != 0.0 and (target == 0.0 or signf(target) != signf(cur)):
		var to_centre: float = absf(cur) / maxf(rate * centre_mult, MIN_DIV)
		if to_centre >= budget:
			return move_toward(cur, 0.0, rate * centre_mult * budget)
		budget -= to_centre
		cur = 0.0
	return move_toward(cur, target, rate * budget)


## Touch pads only, no pad held: turns the car parallel to the road where it is. Until 2026-12-14 a 0.35 s tap at 120 km/h
## left it 12 degrees across the road for good: it went on into the rail unless the player tapped the other way too.
## It reads the road at the car, not ahead, so it follows no corner by itself. Off in a drift and in the air.
func _align_steer(manual: float, delta: float) -> float:
	var err: float = 0.0
	var on: bool = manual == 0.0 and touch_steer == 0.0 and (_touch_source or touch_device) and not _car.is_drifting \
		and _car.is_grounded and _car.speed_kmh > ALIGN_MIN_KMH and _car.spec != null and _ensure_track()
	if on:
		var t: Vector3 = _track.get_tangent_at(_track_progress())
		var f: Vector3 = -_car.global_transform.basis.z
		err = Vector2(f.x, f.z).angle_to(Vector2(t.x, t.z))
		on = absf(err) < ALIGN_MAX_RAD
	_align_w = move_toward(_align_w, 1.0, delta / maxf(align_in_s, MIN_DIV)) if on else 0.0
	if not on:
		return 0.0
	var cap: float = deg_to_rad(align_cap_deg)
	return _align_w * _wheel_to_steer(clampf(align_rate * err * _car.spec.wheelbase / maxf(_car.forward_speed, 1.0), -cap, cap))


## Steer input (-1..1) that gives this wheel angle at the car's speed.
func _wheel_to_steer(wheel_rad: float) -> float:
	var spec: CarSpec = _car.spec
	var lock_deg: float = lerpf(spec.steer_angle_low_deg, spec.steer_angle_high_deg, clampf(_car.forward_speed / maxf(spec.top_speed_kmh / 3.6, MIN_DIV), 0.0, 1.0))
	return clampf(wheel_rad / deg_to_rad(maxf(lock_deg, MIN_DIV)), -1.0, 1.0)


## Pure pursuit to the racing line ASSIST_LOOK_S ahead (12..45 m), the same geometry as AIDriver, capped at assist_cap_deg of wheel angle.
func _assist_steer() -> float:
	if not _ensure_track() or _car.spec == null:
		return 0.0
	var pos: Vector3 = _car.global_position
	var ahead: float = _track_progress() + clampf(maxf(_car.forward_speed, 0.0) * ASSIST_LOOK_S, ASSIST_LOOK_MIN_M, ASSIST_LOOK_MAX_M)
	var t: Vector3 = _track.get_tangent_at(ahead)
	var target: Vector3 = _track.get_point_at(ahead) + Vector3(-t.z, 0.0, t.x) * _track.get_line_offset(ahead)
	var b: Basis = _car.global_transform.basis
	var fwd: Vector3 = Vector3(-b.z.x, 0.0, -b.z.z).normalized()
	var rgt: Vector3 = Vector3(b.x.x, 0.0, b.x.z).normalized()
	var d: Vector3 = target - pos
	d.y = 0.0
	var lx: float = d.dot(rgt)
	var lz: float = d.dot(fwd)
	var ld2: float = maxf(lx * lx + lz * lz, MIN_DIV)
	var wheel: float = atan(2.0 * _car.spec.wheelbase * lx / ld2)
	var cap: float = deg_to_rad(assist_cap_deg)
	return _wheel_to_steer(clampf(wheel, -cap, cap))


## Throttle and brake that hold the autopilot's target speed: x = throttle cap, y = brake (assist mode only).
func _assist_speed() -> Vector2:
	if not _ensure_track():
		return Vector2(1.0, 0.0)
	var s: float = _track_progress()
	var v: float = maxf(_car.forward_speed, 0.0)
	var want: float = minf(_track.get_line_speed(s), _track.get_line_speed(s + clampf(ASSIST_SPEED_AHEAD_S * v, 0.0, ASSIST_SPEED_AHEAD_M)))
	var err: float = want * ASSIST_SPEED_MARGIN - v
	if err >= 0.0:
		return Vector2(clampf(err * ASSIST_THROTTLE_GAIN, 0.0, 1.0), 0.0)
	return Vector2(0.0, clampf(-err * ASSIST_BRAKE_GAIN, 0.0, 1.0))


func _track_progress() -> float:
	_track_s = _track.get_progress(_car.global_position, _track_s)
	return _track_s


func _ensure_track() -> bool:
	if not _track_searched:
		_track_searched = true
		_track = _find_track(get_tree().root)  # shortcut: one tree scan, race_scene does not pass the track; upgrade: pass it from race_scene
	return _track != null and _car != null


func _find_track(n: Node) -> Track:
	if n is Track:
		return n as Track
	for c: Node in n.get_children():
		var f: Track = _find_track(c)
		if f != null:
			return f
	return null


func _tilt_steer() -> float:
	var acc: Vector3 = Input.get_accelerometer()
	if acc.length_squared() < MIN_DIV:  # no sensor reports zero
		return 0.0
	if not _tilt_calibrated:
		calibrate_tilt()
	var v: float = clampf((acc.x - _tilt_neutral.x) / maxf(tilt_full_ms2, MIN_DIV), -1.0, 1.0)
	if tilt_invert:
		v = -v
	return _shape(v, tilt_deadzone, tilt_exponent)


## Deadzone with rescale to 0..1, then a power curve for finer control near centre.
static func _shape(v: float, deadzone: float, exponent: float) -> float:
	var a: float = absf(v)
	if a <= deadzone:
		return 0.0
	var n: float = clampf((a - deadzone) / maxf(1.0 - deadzone, MIN_DIV), 0.0, 1.0)
	return signf(v) * pow(n, exponent)


func _auto_accelerate() -> bool:
	return bool(_setting("auto_accelerate", auto_accelerate_fallback)) or touch_device


func _setting_str(key: String, fallback: String) -> String:
	return str(_setting(key, fallback))


func _setting(key: String, fallback: Variant) -> Variant:
	if _settings == null:
		return fallback
	var v: Variant = _settings.get(key)
	return fallback if v == null else v

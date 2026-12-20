class_name ArcadeCar
extends RigidBody3D
## Arcade car on a RigidBody3D: four raycast springs and per-wheel tyre forces. Forward is -Z.
## Spring and tyre forces act at each ray contact, applied as a central force plus the torque
## (contact - centre of mass) x force. Every tunable lives in spec (CarSpec).
## Public names, types and signals are a contract (ARCHITECTURE.md).

signal drift_started
signal drift_ended(score: float)
signal nitro_started
signal nitro_ended
signal hit(impulse: float, world_pos: Vector3)
## Lighter than hit: fires from TOUCH_MIN_IMPULSE (paint rubs, kerb kisses), also on every hit; kind is &"wall", &"car", &"prop" or &"ground",
## speed_ms about the normal closing speed (mass independent). One per kind per TOUCH_COOLDOWN_S. Added 2026-12-15 for the contact sound.
signal touch(kind: StringName, speed_ms: float, world_pos: Vector3)
signal launch_rated(perfect: bool)  ## at GO (release from the grid): perfect = throttle went down in the launch window

const WHEEL_COUNT: int = 4
const FL: int = 0
const FR: int = 1
const RL: int = 2
const RR: int = 3
const FRONT_COUNT: int = 2
const KMH_PER_MS: float = 3.6
const DIV_EPS: float = 1e-6  ## numeric guard for normalisation and division by a tiny value, not a tunable
const MIN_DIVISOR: float = 0.01  ## floor for speeds, radii and travel used as divisors, not a tunable
const BODY_LAYER: int = 2
const BODY_MASK: int = 43  ## world 1 + vehicles 2 + props 8 + track guard wall 32 (TrackGuard)
const RAY_MASK: int = 9  ## world 1 + props 8
## Body contacts (walls, props, cars) only. Tyres are rays, so grip is unaffected. Low friction keeps a glancing
## scrape from killing momentum; a little bounce gives the hit some life.
const BODY_FRICTION: float = 0.05  ## shortcut: one value for every class, upgrade to a CarSpec field with car_spec.gd
const BODY_BOUNCE: float = 0.1
const TOUCH_MIN_IMPULSE: float = 500.0  ## N*s per tick; hit_min_impulse (1500) is untouched, telemetry counts hit
const TOUCH_COOLDOWN_S: float = 0.12
const KIND_WALL: StringName = &"wall"
const KIND_CAR: StringName = &"car"
const KIND_PROP: StringName = &"prop"
const KIND_GROUND: StringName = &"ground"
const TOUCH_KINDS: Array[StringName] = [KIND_WALL, KIND_CAR, KIND_PROP, KIND_GROUND]
## A wall hit may spin the car, but not like a top: the corner impulse of a 15 degree scrape gave 6-17 rad/s in one tick.
## Yaw rate is clamped to this while the body touches something (a drift or a hard corner stays far below it).
const IMPACT_YAW_MAX_RAD_S: float = 3.5
## Turn-in overshoot and wobble: a held steer showed a yaw peak twice the steady rate, a dip to near zero and a second rise
## about every second. Torque against the fast part of the yaw rate only (rate minus its own 0.5 s average), so a steady
## corner is untouched. Off in a drift and on the handbrake, where the slide is the point.
const YAW_WOBBLE_DAMP: float = 3.0  ## shortcut: one value for every class, upgrade to a CarSpec field with car_spec.gd
const YAW_WOBBLE_AVG_S: float = 0.5
## Turn-in yaw ceiling: the front tyres reach their peak before the rear builds slip, so the yaw rate jumped to 1.5x
## (120 km/h) and 1.75x (180 km/h) of what the grip can hold, then fell back (telemetry 2026-12-04). Yaw rate above what the
## tyres can turn the velocity with (grip x g x downforce gain / speed) is damped quickly; a steady corner sits below it.
const YAW_CAP_G_SHARE: float = 0.93  ## share of the tyre grip g a yaw rate may ask for before the damper acts
const YAW_CAP_DAMP: float = 70.0  ## 1/s, how hard the excess yaw rate is pulled back
const YAW_CAP_SWING_K: float = 3.0  ## a swing from one corner into the next carries this much of the yaw it is reversing on top of the cap
const YAW_CAP_PARTIAL_GAIN: float = 0.4  ## the cap is this much looser for half a wheel or less: a nudge is not a full-lock turn-in
const YAW_CAP_PARTIAL_FROM: float = 0.45  ## steer input (0..1) below which the loosening is complete
const YAW_CAP_PARTIAL_END: float = 0.75  ## and above which it is gone
const YAW_CAP_MIN_SPEED_MS: float = 10.0  ## below this the cap uses this speed, so a crawl hairpin is not clamped
## Release: with the wheel (nearly) centred, extra yaw damping so the car straightens in about half a second instead of
## wobbling on for 0.6-0.8 s. It fades out as the steer rises, so a held corner and a drift are untouched.
const YAW_CENTRED_DAMP: float = 8.0  ## 1/s, extra yaw rate decay at a fully centred wheel
const YAW_CENTRED_DELAY_S: float = 0.3  ## s the wheel must stay centred before the damping starts: the nose keeps its swing for a moment
const YAW_CENTRED_FADE_S: float = 0.1  ## s the damping takes to build up after that delay
const YAW_CONTACT_HOLD_S: float = 0.4  ## s after a body contact (wall, car) during which the cap and the centred damper stay off: they fought the impact spin and held a 286 km/h car square to a thin wall until it tunnelled
## Sustained guard-rail contact: TrackGuard is frictionless on purpose (a scrape must not lose everything to seams), but a
## car held against it should still feel the rub. After GUARD_SCRUB_DELAY_S the tangential speed is bled by
## spec.guard_scrub_coefficient x the normal impulse the wall carries, so a clean glance keeps its response and only a long
## contact loses speed, like a real barrier. The delay also keeps the first impact (and its spin) untouched.
const GUARD_SCRUB_DELAY_S: float = 0.15  ## s of continuous guard contact before the scrub starts; 0.25 until 2026-12-14
const GUARD_SCRUB_FULL_MS: float = 20.0  ## below this speed along the wall the scrub fades out: it slows a car, it never holds one on the wall
const GUARD_STEER_KEEP: float = 0.08  ## player car standing at the guard: share of the steer angle left when the pad points into the wall, full again at GUARD_SCRUB_FULL_MS. Front wheels at full lock into the wall ate nearly all the drive of the 240 km/h starter: it crept along at 12 km/h (CI, 2026-12-15)
## Player car: riding the wall costs speed by time, whatever the load on it. Until 2026-12-15 a car with nobody at the wheel
## leaned on the guard for 33 s of a 54 s race and won it. It grows in over GUARD_RIDE_FULL_S, so a touch costs next to
## nothing and a held ride settles near 90 km/h; it fades out below GUARD_RIDE_FROM_MS, so it never holds a car on the wall.
const GUARD_RIDE_MS2: float = 16.0
const GUARD_RIDE_FULL_S: float = 1.2
const GUARD_RIDE_FROM_MS: float = 20.0
const GUARD_RIDE_SPAN_MS: float = 10.0
const YAW_CENTRED_BAND: float = 0.3  ## steer input (0..1) at which that damping has faded out
const LEGACY_DOWNSHIFT_AT: float = 0.85  ## cars without gear ratios shift down at this share of the upshift speed
const SHIFT_CUT_KEEP: float = 0.35  ## share of the drive force kept during an upshift torque cut
## Perfect start: throttle pressed on the grid no earlier than this before GO (the red "1" lamp is the last second, plus
## a little slack for a thumb on glass). Held from earlier, the launch is a plain one. Same rule for every driver.
const LAUNCH_WINDOW_S: float = 1.25
const LAUNCH_BOOST_S: float = 1.6  ## s of extra drive after a perfect start
const LAUNCH_BOOST_MULT: float = 1.3  ## drive force multiplier during it (nitro is 1.5-1.6): enough to take a place off a slow-reacting rival
## Feel-first pass 2026-12-08: one factor on every car's forward drive (player and AI alike, so the class ranking and the
## AI pace stay matched) and one on the extra force of nitro (nitro_force_mult - 1). Tuned with tests/test_speed_targets.gd.
const ARCADE_DRIVE_MULT: float = 1.25  ## flat ground, Sable: 187 -> 218 km/h at 8 s; GT and Lynx keep their lead
const PUSH_FULL_MS: float = 5.0  ## the body push reaches full strength at this forward speed (18 km/h)
const NITRO_EXTRA_MULT: float = 1.8  ## Sable burst +29 -> +48 km/h 3 s into a burn

## Speed-sensitive turn-in: quick at a crawl, calmer at the top. Multiplies spec.steer_speed on turn-in only (centring
## keeps steer_return_speed). Not a CarSpec field because car_spec.gd is outside this package.
const STEER_TURN_IN_LOW_MULT: float = 1.35  ## shortcut: one curve for every class, upgrade to a CarSpec field
const STEER_TURN_IN_HIGH_MULT: float = 0.8
## Exit push: a drift or a grip turn that ends above drift_entry_speed_kmh gets a short engine-force boost.
const EXIT_PUSH_TIME_S: float = 0.3
const EXIT_PUSH_MULT: float = 1.15
const DRIFT_EXIT_PUSH_TIME_S: float = 1.1  ## and lasts longer: the yaw cap keeps a grip turn's speed, so the drift exit has to catch up for longer (exit push test, Vela)
const DRIFT_EXIT_PUSH_MULT: float = 1.4  ## a drift costs speed in the slide, so its exit pays more than a grip turn's: a clean drift exit is as quick as the grip line
## Player car: a drift held for DRIFT_BOOST_MIN_S pays a push on the body when it ends, longer for a longer slide. The exit
## push above goes through the tyres and only won back what the slide had cost: a drifted lap was 0.4 to 2.5 s slower.
const DRIFT_BOOST_MS2: float = 8.0
const DRIFT_BOOST_MIN_S: float = 0.6
const DRIFT_BOOST_SHARE: float = 0.7  ## s of push per s of drift
const DRIFT_BOOST_MAX_S: float = 1.6
## A rival far behind the leading player drives a better car until it is back in the mirrors.
const CATCH_UP_GRIP: float = 0.35
const CATCH_UP_DRIVE: float = 0.5
const DRIFT_INTO_ASSIST_CUT: float = 0.35  ## share of the counter-steer assist given back to the player while they steer into the slide
## Drift sweet spot (overnight round 2026-12-08): nitro refills fastest between these slip angles. The servo puts a
## held steer of about 0.45..1 there (29 deg at 0.6), so it is a wide, readable band; the HUD drift popup turns gold.
const DRIFT_SWEET_LO_DEG: float = 18.0
const DRIFT_SWEET_HI_DEG: float = 44.0  ## a held pad is full steer and the servo then sits at 39-43 deg; 34 until 2026-12-14
const DRIFT_SWEET_REFILL_MULT: float = 1.4  ## (2.0 until 2026-12-15: 0.32/s refill against a 0.3125/s drain made a held drift pay for its own nitro; 0.16 x 1.4 = 0.224/s is a net -0.09/s while it burns) x nitro_refill_drift inside the band; it falls to half at no slip and past drift_max_angle_deg
const DRIFT_PUSH_MS2: float = 5.0  ## player car: push along the path in a slide with the throttle on, so a clean drift keeps its speed (150 -> 134 km/h without it)
const DRIFT_PUSH_FADE_FROM: float = 0.95  ## share of the top speed where that push starts to fade; gone at 1.0
## Player car: a held grip turn costs speed, as tyre scrub does. Until 2026-12-14 a full-lock bend gained as much speed as a
## straight, so nobody ever needed the brake. Deceleration = share x (lateral acceleration - free part).
const TURN_SCRUB_SHARE: float = 0.30
const TURN_SCRUB_FREE_MS2: float = 5.0  ## a lane change or a gentle bend is free
const TURN_SCRUB_MAX_MS2: float = 25.0  ## lateral acceleration cap: the spin of an impact is not a corner
const DRIFT_SERVO_KP: float = 30.0  ## 1/s^2, drift angle servo stiffness (about 0.35 s to settle on a new angle)
const DRIFT_SERVO_KD: float = 9.0  ## 1/s, servo damping on the slip rate (near critical with KP)
const DRIFT_SERVO_MAX_SHARE: float = 0.8  ## full steer into the slide asks for this share of drift_max_angle_deg
const DRIFT_SERVO_LIFT_SHARE: float = 0.55  ## off throttle the asked angle shrinks to this share: a lift tidies the slide
const DRIFT_SERVO_COUNTER_BOOST: float = 1.4  ## a counter-steer straightens up to this much quicker than a centred wheel (0.8 until 2026-12-15)
const DRIFT_SERVO_RELEASE_SHARE: float = 0.7  ## share of that boost a released wheel and a lifted DRIFT pad get: the slide is let go, the car straightens at once
const DRIFT_FAST_FROM_KMH: float = 100.0  ## above this the servo asks for a smaller slip angle: a shallow long slide stays on a 14 m road
const DRIFT_FAST_TO_KMH: float = 220.0
const DRIFT_FAST_ANGLE_SHARE: float = 0.6  ## share of the angle asked at DRIFT_FAST_TO_KMH (about 25 deg of 41)
const HANDBRAKE_FAST_KMH: float = 150.0  ## above this the rear grip drop of a handbrake is spread over HANDBRAKE_RAMP_S
const HANDBRAKE_RAMP_S: float = 0.15
const DRIFT_SERVO_DAMP_SHARE: float = 0.25  ## share of the drift yaw damping (drift_yaw_damp_mult) kept while the servo holds the angle
const GRIP_TURN_YAW_RAD_S: float = 0.45  ## yaw rate that counts as a grip turn (the push arms when it falls below)

@export var spec: CarSpec

## Written every physics tick by a driver node (player, AI, police). Never null after _ready.
var input: VehicleInput = VehicleInput.new()

# Read-only state for camera, HUD, VFX, audio, AI:
var speed_kmh: float = 0.0
var forward_speed: float = 0.0  ## m/s along -Z, negative when reversing
var is_grounded: bool = false
var grounded_wheels: int = 0
var is_drifting: bool = false
var drift_angle_deg: float = 0.0  ## signed slip angle of the body
var drift_score: float = 0.0  ## score of the current drift chain
var nitro_amount: float = 1.0  ## 0..1
var nitro_active: bool = false
var gear: int = 1
var rpm_norm: float = 0.0  ## 0..1
var wheel_contact: Array[bool] = [false, false, false, false]  ## FL, FR, RL, RR
var wheel_compression: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])  ## 0..1
var wheel_spin_rad: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var wheel_slip: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])  ## 0..1, for smoke and skid audio
var steer_angle_rad: float = 0.0  ## wheel angle, positive = right
## Player car only (PlayerDriver sets it): the drift angle follows the steer through a yaw servo. AI and police keep the
## plain model their drivers were tuned on.
var drift_servo: bool = false

var _gravity: float = 9.8
var _frozen: bool = false
var _grid_throttle_s: float = 0.0  ## s the throttle has been held while frozen on the grid (0 = not pressed)
var _launch_boost_t: float = 0.0  ## s of perfect-start boost left
var launch_perfect: bool = false  ## read-only: the last release from the grid was a perfect start
var _mounts: PackedVector3Array = PackedVector3Array()  ## car-local ray origins FL, FR, RL, RR
var _ray: PhysicsRayQueryParameters3D = null
var _hit_point: PackedVector3Array = PackedVector3Array()
var _hit_normal: PackedVector3Array = PackedVector3Array()
var _distance: PackedFloat32Array = PackedFloat32Array()  ## mount to ground along the ray
var _compression: PackedFloat32Array = PackedFloat32Array()  ## spring compression in m, positive = squashed
var _spring: PackedFloat32Array = PackedFloat32Array()  ## spring normal force in N after clamps
var _drift_exit_t: float = 0.0
var catch_up: float = 0.0  ## 0..1, set by AIDriver for a rival behind the leading player: share of CATCH_UP_GRIP and CATCH_UP_DRIVE
var _exit_push_t: float = 0.0  ## seconds of exit push left
var _drift_t: float = 0.0  ## length of the running drift
var _drift_boost_t: float = 0.0  ## seconds of drift boost left
var _exit_push_mult: float = EXIT_PUSH_MULT
var _turning: bool = false  ## a grip turn above the threshold is in progress
var _shift_t: float = 0.0
var _since_shift: float = 10.0
var _rpm_raw: float = 0.0
## 1/s, how fast the shown rpm (rev counter and engine pitch) follows the real one. 20 until 2026-12-15: with the audio smoothing
## the pitch lagged the car by about 75 ms.
const RPM_DISP_RATE: float = 32.0
var _rpm_disp: float = 0.0
var _brake_applied: float = 0.0
var _rear_scale: float = 1.0  ## smoothed rear grip multiplier for drift entry, throttle control and exit
var _centred_t: float = 0.0  ## s the wheel has been (nearly) centred
var _contact_t: float = 0.0  ## s left of the post-contact hold that keeps the yaw cap and centred damper off
var _guard_contact_s: float = 0.0
var last_hit_kind: StringName = &""  ## kind of the strongest contact of the last tick that reached TOUCH_MIN_IMPULSE (set before hit and touch emit)
var last_hit_speed_ms: float = 0.0  ## its about-normal closing speed, m/s
var _touch_cool: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _guard_side: float = 0.0  ## side of the car the guard wall is on (1 right, -1 left), 0 clear of it
var _guard_ride_s: float = 0.0  ## fills in contact and drains out of it, so a bouncing ride counts as one
var _yaw_avg: float = 0.0  ## rad/s, slow average of the yaw rate (YAW_WOBBLE_AVG_S)
var _static_load_f: float = 1.0
var _static_load_r: float = 1.0
var _slip_prev: float = 0.0
var _servo_dir: float = 0.0  ## side of the slide the drift servo holds (+1 / -1), 0 when off


func _ready() -> void:
	if spec == null:
		spec = CarSpec.new()
	if spec.engine_force_curve == null:
		spec.engine_force_curve = CarSpec.make_default_force_curve()
	if spec.torque_curve == null:
		spec.torque_curve = CarSpec.make_default_torque_curve()
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	mass = spec.mass_kg
	_static_load_f = maxf(mass * _gravity * spec.weight_front * 0.5, MIN_DIVISOR)
	_static_load_r = maxf(mass * _gravity * (1.0 - spec.weight_front) * 0.5, MIN_DIVISOR)
	can_sleep = false
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp = 0.0
	continuous_cd = true
	contact_monitor = true
	var body_mat := PhysicsMaterial.new()
	body_mat.friction = BODY_FRICTION
	body_mat.bounce = BODY_BOUNCE
	physics_material_override = body_mat
	max_contacts_reported = spec.max_contacts_reported
	collision_layer = BODY_LAYER
	collision_mask = BODY_MASK
	_ensure_collider()

	var static_compression: float = mass * _gravity / WHEEL_COUNT / maxf(spec.spring_stiffness, MIN_DIVISOR)
	var hw_f: float = spec.track_front * 0.5
	var hw_r: float = spec.track_rear * 0.5
	var z_f: float = -spec.wheelbase * 0.5
	var z_r: float = spec.wheelbase * 0.5
	var y: float = spec.mount_height
	_mounts = PackedVector3Array([
		Vector3(-hw_f, y, z_f), Vector3(hw_f, y, z_f),
		Vector3(-hw_r, y, z_r), Vector3(hw_r, y, z_r)])
	_hit_point.resize(WHEEL_COUNT)
	_hit_normal.resize(WHEEL_COUNT)
	_distance.resize(WHEEL_COUNT)
	_compression.resize(WHEEL_COUNT)
	_spring.resize(WHEEL_COUNT)
	for i: int in WHEEL_COUNT:
		_hit_normal[i] = Vector3.UP
		# Remote cars never run the suspension rays. Start at loaded ride height.
		_distance[i] = spec.suspension_rest - minf(static_compression, spec.suspension_travel)

	# Centre of mass: static load sets the ground height at rest, the spec sets the height above it.
	var ground_local_y: float = y - (spec.suspension_rest - static_compression)
	var cg_z: float = spec.wheelbase * (0.5 - spec.weight_front)
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, ground_local_y + spec.center_of_mass_height, cg_z)

	_ray = PhysicsRayQueryParameters3D.new()
	_ray.collision_mask = RAY_MASK
	_ray.collide_with_areas = false
	var ex: Array[RID] = [get_rid()]
	_ray.exclude = ex


func _ensure_collider() -> void:
	for c: Node in get_children():
		if c is CollisionShape3D:
			return
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = spec.body_size
	cs.shape = box
	add_child(cs)


func _physics_process(delta: float) -> void:
	var b: Basis = global_transform.basis
	var up: Vector3 = b.y
	var fwd_car: Vector3 = -b.z
	var com: Vector3 = global_transform * center_of_mass
	var v: Vector3 = linear_velocity
	var w: Vector3 = angular_velocity
	var v_long: float = v.dot(fwd_car)
	var v_lat: float = v.dot(b.x)
	var speed_ms: float = v.length()
	var kmh: float = speed_ms * KMH_PER_MS
	var top_ms: float = maxf(spec.top_speed_kmh / KMH_PER_MS, MIN_DIVISOR)
	var throttle: float = 0.0
	var brake: float = 0.0
	var steer_in: float = 0.0
	var handbrake: bool = false
	var nitro_key: bool = false
	if _frozen:
		_grid_throttle_s = _grid_throttle_s + delta if input.throttle > 0.0 else 0.0
	else:
		throttle = clampf(input.throttle, 0.0, 1.0)
		brake = clampf(input.brake, 0.0, 1.0)
		steer_in = clampf(input.steer, -1.0, 1.0)
		handbrake = input.handbrake
		nitro_key = input.nitro

	# 1. Raycast suspension: contact point, normal and distance per wheel.
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var ray_len: float = spec.suspension_rest + spec.suspension_travel
	var grounded: int = 0
	for i: int in WHEEL_COUNT:
		var mount_w: Vector3 = global_transform * _mounts[i]
		_ray.from = mount_w
		_ray.to = mount_w - up * ray_len
		var hit: Dictionary = space.intersect_ray(_ray)
		wheel_contact[i] = not hit.is_empty()
		if wheel_contact[i]:
			_hit_point[i] = hit["position"]
			_hit_normal[i] = hit["normal"]
			_distance[i] = mount_w.distance_to(_hit_point[i])
			grounded += 1
		else:
			_distance[i] = ray_len

	# 2. Spring-damper with bump stop, then anti-roll per axle, clamped to [0, max].
	var k: float = spec.spring_stiffness
	var c: float = spec.spring_damping
	for i: int in WHEEL_COUNT:
		_compression[i] = 0.0
		_spring[i] = 0.0
		if not wheel_contact[i]:
			continue
		var x: float = spec.suspension_rest - _distance[i]
		var s_rate: float = (v + w.cross(_hit_point[i] - com)).dot(_hit_normal[i])
		var f: float = k * x - c * s_rate
		if x > spec.suspension_travel:
			f += spec.bump_stop_stiffness * (x - spec.suspension_travel)
		_compression[i] = x
		_spring[i] = f
	# Anti-roll: the more compressed side of an axle gets extra force, the other side loses it.
	if wheel_contact[FL] and wheel_contact[FR]:
		var arb_f: float = spec.anti_roll * (_compression[FL] - _compression[FR])
		_spring[FL] += arb_f
		_spring[FR] -= arb_f
	if wheel_contact[RL] and wheel_contact[RR]:
		var arb_r: float = spec.anti_roll * (_compression[RL] - _compression[RR])
		_spring[RL] += arb_r
		_spring[RR] -= arb_r
	var travel: float = maxf(spec.suspension_travel, MIN_DIVISOR)
	for i: int in WHEEL_COUNT:
		if not wheel_contact[i]:
			wheel_compression[i] = 0.0
			continue
		_spring[i] = clampf(_spring[i], 0.0, spec.max_spring_force)
		wheel_compression[i] = clampf(_compression[i] / travel, 0.0, 1.0)
		if _spring[i] > 0.0:
			_apply_at(_hit_point[i], _hit_normal[i] * _spring[i], com)

	# 3. Slip angle and drift state.
	var slip: float = 0.0
	if speed_ms > spec.drift_min_speed_ms:
		slip = rad_to_deg(atan2(-v_lat, absf(v_long)))
	drift_angle_deg = slip
	if is_drifting:
		_drift_t += delta
		drift_score += spec.drift_score_rate * (absf(slip) / maxf(spec.drift_score_slip_norm_deg, MIN_DIVISOR)) \
			* (kmh / maxf(spec.drift_score_speed_norm_kmh, MIN_DIVISOR)) * delta
		# The handbrake is the player asking for a drift: the slip angle needs about half a second to build, and
		# without this the drift ended (and paid the exit push) 0.35 s into its own entry.
		if absf(slip) < spec.drift_min_angle_deg and not handbrake:
			_drift_exit_t += delta
		else:
			_drift_exit_t = 0.0
		if _drift_exit_t >= spec.drift_exit_time or kmh < spec.drift_entry_speed_kmh * spec.drift_stop_fraction:
			is_drifting = false
			if kmh > spec.drift_entry_speed_kmh:
				_exit_push_t = DRIFT_EXIT_PUSH_TIME_S
				_exit_push_mult = DRIFT_EXIT_PUSH_MULT
				if drift_servo and _drift_t >= DRIFT_BOOST_MIN_S:
					_drift_boost_t = minf(_drift_t * DRIFT_BOOST_SHARE, DRIFT_BOOST_MAX_S)
			drift_ended.emit(drift_score)
	elif grounded >= 2 and kmh > spec.drift_entry_speed_kmh and (handbrake or absf(slip) > spec.drift_entry_slip_deg):
		is_drifting = true
		drift_score = 0.0
		_drift_t = 0.0
		_drift_exit_t = 0.0
		drift_started.emit()

	# Grip turn: the push arms when a turn above the drift entry speed ends. Arm above the yaw threshold,
	# release only when the wheel is centred and yaw is under half the threshold (hysteresis: a held steer never arms).
	if is_drifting or kmh <= spec.drift_entry_speed_kmh:
		_turning = false
	elif absf(w.dot(up)) > GRIP_TURN_YAW_RAD_S:
		_turning = true
	elif _turning and absf(steer_in) < 0.1 and absf(w.dot(up)) < GRIP_TURN_YAW_RAD_S * 0.5:
		_turning = false
		_exit_push_t = EXIT_PUSH_TIME_S
		_exit_push_mult = EXIT_PUSH_MULT

	# 4. Steering: speed-sensitive lock, first-order follow, counter-steer assist while drifting.
	var over: float = 0.0
	if is_drifting:
		over = clampf((absf(slip) - spec.drift_max_angle_deg * spec.counter_steer_start)
			/ maxf(spec.drift_max_angle_deg * (1.0 - spec.counter_steer_start), MIN_DIVISOR), 0.0, 1.0)
	var t_speed: float = clampf(absf(v_long) / top_ms, 0.0, 1.0)
	var max_steer: float = steering_lock(t_speed)
	# The player's hand decides the drift: steering into the slide (same side as the slip) lets the angle grow, so the
	# assist backs off; a centred wheel or a counter-steer brings the rear grip back (step 7), so the slide ends.
	var into: float = clampf(steer_in * signf(slip), 0.0, 1.0) if is_drifting else 0.0
	var steer_cmd: float = _assisted_steer(steer_in, slip, over * (1.0 - DRIFT_INTO_ASSIST_CUT * into))
	var steer_target: float = steer_cmd * max_steer
	if _contact_t <= 0.0:
		_guard_side = 0.0
	elif drift_servo and steer_target * _guard_side > 0.0:
		steer_target *= lerpf(GUARD_STEER_KEEP, 1.0, smoothstep(3.0, GUARD_SCRUB_FULL_MS, speed_ms))
	var steer_rate: float = spec.steer_speed * lerpf(STEER_TURN_IN_LOW_MULT, STEER_TURN_IN_HIGH_MULT, t_speed)
	# A reversal first has to unwind the old lock, even if the new demand is larger.
	var unwinding := drift_servo and (is_drifting or _contact_t > 0.0) and steer_target * steer_angle_rad < 0.0
	if spec.steer_return_speed > 0.0 and (absf(steer_target) < absf(steer_angle_rad) or unwinding):
		steer_rate = spec.steer_return_speed  # centring is quicker than turn-in
	if input.steer_direct:
		steer_angle_rad = steer_target  # the touch driver already ramps the steer: one smoothing stage only
	else:
		steer_angle_rad = lerpf(steer_angle_rad, steer_target, clampf(steer_rate * delta, 0.0, 1.0))

	# 5. Nitro: start on key with enough charge, drain while active, refill otherwise.
	var nitro_go: bool = nitro_key and nitro_amount > 0.0 and (nitro_active or nitro_amount >= spec.nitro_min_to_start)
	if nitro_go != nitro_active:
		nitro_active = nitro_go
		if nitro_go:
			nitro_started.emit()
		else:
			nitro_ended.emit()
	if nitro_active:
		nitro_amount = maxf(0.0, nitro_amount - delta / maxf(spec.nitro_capacity_s, MIN_DIVISOR))
	else:
		var refill: float = spec.nitro_refill_drift * drift_refill_scale(drift_angle_deg, spec.drift_max_angle_deg) if is_drifting else spec.nitro_refill_passive
		nitro_amount = minf(1.0, nitro_amount + refill * delta)

	# 6. Longitudinal demand. Drive, reverse and engine braking share the driven axles.
	_exit_push_t = maxf(0.0, _exit_push_t - delta)
	_drift_boost_t = maxf(0.0, _drift_boost_t - delta)
	_launch_boost_t = maxf(0.0, _launch_boost_t - delta)
	var eng: float = 0.0
	var arcade_push: float = 0.0  ## the feel-pass and nitro extra drive, pushed on the body: through the rear tyres grip clipped it unevenly between cars
	var brake_total: float = 0.0
	if throttle > 0.0:
		var cap_ms: float = top_ms * (spec.nitro_top_speed_mult if nitro_active else 1.0)
		if v_long < cap_ms:
			var ratio: float = clampf(v_long / top_ms, 0.0, 1.0)
			if _geared():
				eng = _gear_drive_force() * throttle
			else:
				eng = spec.engine_force * spec.engine_force_curve.sample(ratio) * throttle
			arcade_push = eng * (ARCADE_DRIVE_MULT * (1.0 + CATCH_UP_DRIVE * catch_up) - 1.0)
			if nitro_active:
				arcade_push += eng * ARCADE_DRIVE_MULT * (spec.nitro_force_mult - 1.0) * NITRO_EXTRA_MULT
			if _launch_boost_t > 0.0:
				eng *= LAUNCH_BOOST_MULT
			if _exit_push_t > 0.0:
				eng *= _exit_push_mult
	elif brake > 0.0 and v_long < spec.reverse_engage_ms:
		if -v_long < spec.reverse_speed_kmh / KMH_PER_MS:
			eng = -spec.engine_force * spec.reverse_force_share * brake
	var ramp: float = spec.brake_ramp_rate * (1.0 if brake > _brake_applied else 2.0) * delta
	_brake_applied = move_toward(_brake_applied, brake, ramp)
	if brake > 0.0 and v_long >= spec.reverse_engage_ms:
		brake_total = spec.brake_force * _brake_applied
	var eb_total: float = spec.engine_brake if (throttle <= 0.0 and brake <= 0.0) else 0.0

	# 7. Tyre forces per wheel: lateral grip with a friction circle, then longitudinal forces.
	var mw: float = mass / WHEEL_COUNT
	var rear_target: float = 1.0
	if is_drifting or handbrake:
		var lift_mult: float = spec.drift_lift_grip_mult if spec.drift_lift_grip_mult > 0.0 else spec.drift_rear_grip_mult
		rear_target = lerpf(lift_mult, spec.drift_rear_grip_mult, 1.0 if handbrake else throttle)
		if spec.drift_straighten_steer > 0.0 and not handbrake:
			# wheel straightened: the player lets the drift go, so rear grip returns (smoothly, see below)
			# only steer held into the slide keeps the rear loose: a counter-steer now recovers the car as a centred
			# wheel does (it used to count as "held", so counter-steering never ended a drift: telemetry 2026-12-04)
			rear_target = lerpf(1.0, rear_target, clampf(clampf(steer_in * signf(drift_angle_deg), 0.0, 1.0) / spec.drift_straighten_steer, 0.0, 1.0))
	# grip drops at once, comes back at drift_grip_recover so a drift exit is a ramp, not a snap
	if rear_target < _rear_scale:
		# fast handbrake: full steer and a sudden rear slide at once sheared the car sideways at 187 km/h (review 2026-12-15)
		_rear_scale = maxf(rear_target, _rear_scale - (1.0 - rear_target) / HANDBRAKE_RAMP_S * delta) if handbrake and kmh > HANDBRAKE_FAST_KMH else rear_target
	else:
		_rear_scale = lerpf(_rear_scale, rear_target, clampf(spec.drift_grip_recover * delta, 0.0, 1.0))
	var rear_mult: float = _rear_scale
	var roll_each: float = spec.rolling_resistance / WHEEL_COUNT
	var sat_peak: float = tan(deg_to_rad(spec.peak_slip_deg))
	for i: int in WHEEL_COUNT:
		if not wheel_contact[i] or _spring[i] <= 0.0:
			wheel_slip[i] = 0.0
			continue
		var front: bool = i < FRONT_COUNT
		var n: Vector3 = _hit_normal[i]
		var cp: Vector3 = _hit_point[i]
		var load_n: float = _spring[i]
		var f0: Vector3 = _safe_normalize(fwd_car - n * fwd_car.dot(n), fwd_car)
		var steer_w: float = steer_angle_rad if front else 0.0
		var fwd_w: Vector3 = f0.rotated(n, -steer_w)
		var side: Vector3 = _safe_normalize(fwd_w.cross(n), b.x)
		var vc: Vector3 = v + w.cross(cp - com)
		var vl: float = vc.dot(fwd_w)
		var vs: float = vc.dot(side)
		var mu: float = (spec.grip_front if front else spec.grip_rear * rear_mult) * (1.0 + CATCH_UP_GRIP * catch_up)
		if spec.load_sensitivity > 0.0:
			var rel: float = clampf(load_n / (_static_load_f if front else _static_load_r), 0.25, 3.0)
			mu *= pow(rel, -spec.load_sensitivity)  # load moved onto a tyre buys less grip than it takes from the other
		var fmax: float = mu * load_n
		var sat: float = maxf(maxf(spec.lateral_stiffness, absf(vl) * sat_peak), DIV_EPS)
		var f_lat: float = -fmax * (_tyre_curve(vs / sat) if spec.tyre_falloff_ratio < 1.0 else clampf(vs / sat, -1.0, 1.0))
		var cap_long: float = sqrt(maxf(0.0, fmax * fmax - f_lat * f_lat))
		if not front and is_drifting and throttle > 0.0:
			cap_long = maxf(cap_long, load_n * spec.drift_throttle_grip)
		var drive_share: float = spec.drive_front_share if front else 1.0 - spec.drive_front_share
		var share: float = spec.brake_front_share if front else 1.0 - spec.brake_front_share
		var resistance: float = brake_total * share * 0.5 + roll_each
		if not front and handbrake:
			resistance += spec.handbrake_force * 0.5
		resistance += eb_total * drive_share * 0.5
		var f_long: float = _resist(resistance, vl, delta, mw)
		f_long += eng * drive_share * 0.5
		f_long = clampf(f_long, -cap_long, cap_long)
		_apply_at(cp, side * f_lat + fwd_w * f_long, com)
		wheel_slip[i] = clampf(absf(f_lat) / maxf(fmax, MIN_DIVISOR), 0.0, 1.0)

	# 8. Body forces: drag, downforce, upright and yaw damping, arcade air assists.
	apply_central_force(-v * (spec.drag * speed_ms))
	if arcade_push > 0.0 and grounded >= 2:
		# Faded in from standstill: a car wedged nose-first on a wall or a parked car gets no shove, so it can back out.
		apply_central_force(fwd_car * arcade_push * clampf(v_long / PUSH_FULL_MS, 0.0, 1.0))
	if _drift_boost_t > 0.0 and grounded >= 2 and v_long > 0.0 and v_long < top_ms * spec.nitro_top_speed_mult:
		apply_central_force(fwd_car * (mass * DRIFT_BOOST_MS2 * throttle))
	if drift_servo and grounded >= 2 and speed_ms > spec.drift_min_speed_ms:
		if is_drifting:
			var push_fade: float = clampf((1.0 - speed_ms / top_ms) / (1.0 - DRIFT_PUSH_FADE_FROM), 0.0, 1.0)
			apply_central_force(v / speed_ms * (mass * DRIFT_PUSH_MS2 * throttle * push_fade))
		elif not handbrake:
			var lat_ms2: float = minf(absf(w.dot(up)) * speed_ms, TURN_SCRUB_MAX_MS2)
			apply_central_force(-v / speed_ms * (mass * TURN_SCRUB_SHARE * maxf(lat_ms2 - TURN_SCRUB_FREE_MS2, 0.0)))
	apply_central_force(-up * (spec.downforce * speed_ms * speed_ms))
	var tilt_axis: Vector3 = _safe_normalize(up.cross(Vector3.UP), Vector3.ZERO)
	var tilt: float = acos(clampf(up.dot(Vector3.UP), -1.0, 1.0))
	var w_tilt: Vector3 = w - up * w.dot(up)
	apply_torque(tilt_axis * (spec.upright_stiffness * tilt) - w_tilt * spec.upright_damping)
	var servo_on: bool = drift_servo and grounded >= 2 and (is_drifting or handbrake) and speed_ms > spec.drift_min_speed_ms
	apply_torque(-up * (spec.yaw_damping * mass * w.dot(up) * (1.0 + spec.drift_yaw_damp_mult * over * (DRIFT_SERVO_DAMP_SHARE if servo_on else 1.0))))
	# Drift angle servo (player car): in a slide both axles sit past their grip peak, so the front wheels alone cannot
	# turn the car (telemetry 2026-12-04: counter-steer and a centred wheel gave the same angle, 29 deg for a second).
	# The angle the hand asks for is reached by a yaw torque instead: full steer into the slide asks for
	# DRIFT_SERVO_MAX_SHARE of drift_max_angle_deg, a centred wheel or a counter-steer asks for a straight car.
	var slip_rate: float = (slip - _slip_prev) / maxf(delta, DIV_EPS)
	_slip_prev = slip
	if servo_on:
		if _servo_dir == 0.0:  # the slide's side is fixed when it starts: an over-correction ends it, it never flicks it
			_servo_dir = signf(slip) if absf(slip) > 1.0 else signf(steer_in)
		var s_rel: float = clampf(steer_in * _servo_dir, -1.0, 1.0)
		var want: float = pow(maxf(s_rel, 0.0), 0.8) * spec.drift_max_angle_deg * DRIFT_SERVO_MAX_SHARE
		want *= lerpf(DRIFT_SERVO_LIFT_SHARE, 1.0, throttle if not handbrake else 1.0)
		want *= lerpf(1.0, DRIFT_FAST_ANGLE_SHARE, clampf((kmh - DRIFT_FAST_FROM_KMH) / (DRIFT_FAST_TO_KMH - DRIFT_FAST_FROM_KMH), 0.0, 1.0))
		var err: float = deg_to_rad(want * _servo_dir - slip)
		var counter: float = clampf(-s_rel, 0.0, 1.0)
		if not handbrake and s_rel < 0.15:
			counter = maxf(counter, DRIFT_SERVO_RELEASE_SHARE)  # wheel centred and DRIFT lifted: the player lets the slide go
		var boost: float = 1.0 + DRIFT_SERVO_COUNTER_BOOST * counter
		var kp: float = DRIFT_SERVO_KP * boost
		var i_yaw: float = mass / 12.0 * (spec.body_size.x * spec.body_size.x + spec.body_size.z * spec.body_size.z)
		apply_torque(-up * (i_yaw * (kp * err - DRIFT_SERVO_KD * sqrt(boost) * deg_to_rad(slip_rate))))  # damping follows sqrt(kp): the same damping ratio at every boost, no overshoot into a spin
	else:
		_servo_dir = 0.0
	var yaw_rate: float = w.dot(up)
	var i_yaw_all: float = mass / 12.0 * (spec.body_size.x * spec.body_size.x + spec.body_size.z * spec.body_size.z)
	_yaw_avg = lerpf(_yaw_avg, yaw_rate, clampf(delta / YAW_WOBBLE_AVG_S, 0.0, 1.0))
	if grounded >= 2 and not is_drifting and not handbrake:
		apply_torque(-up * (YAW_WOBBLE_DAMP * mass * (yaw_rate - _yaw_avg)))
	_contact_t = maxf(_contact_t - delta, 0.0)
	var in_contact: bool = _contact_t > 0.0
	if grounded >= 2 and not is_drifting and not handbrake and not in_contact:
		var grip_g: float = minf(spec.grip_front, spec.grip_rear) * (1.0 + spec.downforce * speed_ms * speed_ms / maxf(mass * _gravity, MIN_DIVISOR))
		var partial: float = clampf((YAW_CAP_PARTIAL_END - absf(steer_in)) / (YAW_CAP_PARTIAL_END - YAW_CAP_PARTIAL_FROM), 0.0, 1.0)
		var yaw_cap: float = YAW_CAP_G_SHARE * (1.0 + YAW_CAP_PARTIAL_GAIN * partial) * grip_g * _gravity / maxf(speed_ms, YAW_CAP_MIN_SPEED_MS)
		yaw_cap += YAW_CAP_SWING_K * maxf(-signf(yaw_rate) * _yaw_avg, 0.0)
		var yaw_excess: float = absf(yaw_rate) - yaw_cap
		if yaw_excess > 0.0:
			apply_torque(-up * (YAW_CAP_DAMP * i_yaw_all * yaw_excess * signf(yaw_rate)))
	if grounded >= 2 and not is_drifting and not handbrake and not in_contact:
		var centred: float = 1.0 - clampf(absf(steer_in) / YAW_CENTRED_BAND, 0.0, 1.0)
		_centred_t = _centred_t + delta if centred > 0.5 else 0.0
		centred *= clampf((_centred_t - YAW_CENTRED_DELAY_S) / YAW_CENTRED_FADE_S, 0.0, 1.0)
		apply_torque(-up * (YAW_CENTRED_DAMP * i_yaw_all * yaw_rate * centred))
	if grounded == 0:
		apply_central_force(Vector3.DOWN * (mass * _gravity * (spec.airborne_gravity_mult - 1.0)))
		apply_torque(up * (-steer_in * spec.air_control_torque))
		if spec.air_pitch_align > 0.0 and speed_ms > 5.0:
			var pitch_err: float = atan2(v.y, Vector2(v.x, v.z).length()) - asin(clampf(fwd_car.y, -1.0, 1.0))
			apply_torque(b.x * (pitch_err * spec.air_pitch_align))
		apply_torque(-w * spec.air_ang_damp)

	# 9. Read-outs for camera, HUD, VFX, audio and AI.
	speed_kmh = kmh
	forward_speed = v_long
	grounded_wheels = grounded
	is_grounded = grounded > 0
	_update_gear_and_rpm(kmh, v_long, delta)
	advance_wheels(v_long, delta)


func steering_lock(t_speed: float) -> float:
	return deg_to_rad(lerpf(spec.steer_angle_low_deg, spec.steer_angle_high_deg, pow(t_speed, spec.steer_speed_exponent)))


## A fast wheel can turn more than PI between samples. Choose the revolution
## closest to the signed travel instead of always taking the shorter arc.
func wheel_phase_near(index: int, previous: float, delta: float) -> float:
	var radius := spec.wheel_radius_front if index < FRONT_COUNT else spec.wheel_radius_rear
	var expected := previous + forward_speed * delta / maxf(radius, MIN_DIVISOR)
	var phase := wheel_spin_rad[index]
	return phase + TAU * roundf((expected - phase) / TAU)


func advance_wheels(v_long: float, delta: float) -> void:
	for i: int in WHEEL_COUNT:
		var radius: float = maxf(spec.wheel_radius_front if i < FRONT_COUNT else spec.wheel_radius_rear, MIN_DIVISOR)
		wheel_spin_rad[i] = wrapf(wheel_spin_rad[i] + (v_long / radius) * delta, 0.0, TAU)


## What the collider of a contact is, from its layer: 32 guard wall, 2 vehicle, 8 prop; the world layer is ground when the
## surface faces up and a wall (building, landmark) otherwise.
static func contact_kind(other: Object, normal_y: float) -> StringName:
	var layer: int = (other as CollisionObject3D).collision_layer if other is CollisionObject3D else 1
	if layer & 32:
		return KIND_WALL
	if layer & 2:
		return KIND_CAR
	if layer & 8:
		return KIND_PROP
	return KIND_GROUND if absf(normal_y) > 0.7 else KIND_WALL


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if state.get_contact_count() > 0:
		_contact_t = YAW_CONTACT_HOLD_S
		var up_axis: Vector3 = state.transform.basis.y
		var yaw_rate: float = state.angular_velocity.dot(up_axis)
		if absf(yaw_rate) > IMPACT_YAW_MAX_RAD_S:
			state.angular_velocity -= up_axis * (yaw_rate - signf(yaw_rate) * IMPACT_YAW_MAX_RAD_S)
	var best: float = 0.0
	var best_local: Vector3 = Vector3.ZERO
	var best_i: int = -1
	var total: float = 0.0  ## every contact of the tick: a flat face reports two points that share the impulse
	var guard_impulse: float = 0.0  ## N*s this tick against a frictionless guard wall
	var guard_normal: Vector3 = Vector3.ZERO
	var guard_x: float = 0.0  ## load-weighted lateral place of the guard contacts in car space
	for i: int in state.get_contact_count():
		var impulse: Vector3 = state.get_contact_impulse(i)
		var imp: float = impulse.length()
		total += imp
		if imp > best:
			best = imp
			best_local = state.get_contact_local_position(i)
			best_i = i
		var other: Object = state.get_contact_collider_object(i)
		var body: StaticBody3D = other as StaticBody3D
		if body != null and body.collision_layer == 32:  # TrackGuard's layer: the wall in front of the kerb
			var material: PhysicsMaterial = body.physics_material_override
			var normal: Vector3 = state.get_contact_local_normal(i)
			if material != null and material.friction == 0.0 and not material.rough and absf(normal.y) < 0.3:
				var load_impulse: float = absf(impulse.dot(normal))
				guard_impulse += load_impulse
				guard_normal += Vector3(normal.x, 0.0, normal.z) * load_impulse
				guard_x += (state.get_contact_local_position(i) - state.transform.origin).dot(state.transform.basis.x) * load_impulse
	if guard_normal.length_squared() > DIV_EPS:
		_guard_contact_s += state.step
		_guard_side = signf(guard_x)
		var n: Vector3 = guard_normal.normalized()
		var horizontal: Vector3 = Vector3(state.linear_velocity.x, 0.0, state.linear_velocity.z)
		var tangent: Vector3 = horizontal - n * horizontal.dot(n)
		var tangent_speed: float = tangent.length()
		if tangent_speed > DIV_EPS:
			var reduction: float = 0.0
			if _guard_contact_s > GUARD_SCRUB_DELAY_S:
				# Ease out of a slow scrape without changing the full-speed wall ride penalty.
				var scrub := minf(tangent_speed / GUARD_SCRUB_FULL_MS, 1.0)
				reduction = spec.guard_scrub_coefficient * scrub * scrub * guard_impulse * state.inverse_mass
			if drift_servo:
				reduction += GUARD_RIDE_MS2 * _guard_ride_s / GUARD_RIDE_FULL_S * clampf((tangent_speed - GUARD_RIDE_FROM_MS) / GUARD_RIDE_SPAN_MS, 0.0, 1.0) * state.step
			state.linear_velocity -= tangent / tangent_speed * minf(reduction, tangent_speed)
	else:
		_guard_contact_s = 0.0
	_guard_ride_s = clampf(_guard_ride_s + (state.step if _guard_contact_s > 0.0 else -state.step), 0.0, GUARD_RIDE_FULL_S)
	for k: int in _touch_cool.size():
		_touch_cool[k] = maxf(0.0, _touch_cool[k] - state.step)
	if best >= TOUCH_MIN_IMPULSE and best_i >= 0:
		last_hit_kind = contact_kind(state.get_contact_collider_object(best_i), state.get_contact_local_normal(best_i).y)
		last_hit_speed_ms = total / mass  # measured: a 20 m/s wall hit sums to 26300 N*s on a 1320 kg car, the bounce does not add
	if best >= spec.hit_min_impulse:
		hit.emit(best, best_local)  # already a global position (PhysicsDirectBodyState3D contact positions are)
	if best >= TOUCH_MIN_IMPULSE and best_i >= 0:
		var slot: int = TOUCH_KINDS.find(last_hit_kind)
		if _touch_cool[slot] <= 0.0:
			_touch_cool[slot] = TOUCH_COOLDOWN_S
			touch.emit(last_hit_kind, last_hit_speed_ms, best_local)


## True while the drift sits in the sweet-spot band (nitro refills at DRIFT_SWEET_REFILL_MULT).
func in_drift_sweet_spot() -> bool:
	return is_drifting and absf(drift_angle_deg) >= DRIFT_SWEET_LO_DEG and absf(drift_angle_deg) <= DRIFT_SWEET_HI_DEG


## Drift nitro refill multiplier for a slip angle: 0.5 at no slip rising to 1 at the band, DRIFT_SWEET_REFILL_MULT inside it,
## back from 1 to 0.5 between the band and max_deg.
static func drift_refill_scale(slip_deg: float, max_deg: float) -> float:
	var a: float = absf(slip_deg)
	if a < DRIFT_SWEET_LO_DEG:
		return lerpf(0.5, 1.0, a / DRIFT_SWEET_LO_DEG)
	if a <= DRIFT_SWEET_HI_DEG:
		return DRIFT_SWEET_REFILL_MULT
	return lerpf(1.0, 0.5, clampf((a - DRIFT_SWEET_HI_DEG) / maxf(max_deg - DRIFT_SWEET_HI_DEG, MIN_DIVISOR), 0.0, 1.0))


## Seconds of unbroken contact with a wall guard (0 when clear): the camera's scrape tap and rumble.
func wall_contact_s() -> float:
	return _guard_contact_s


## Teleport, zero velocities, reset drift and (optionally) nitro.
func reset_to(xf: Transform3D, refill_nitro: bool = true) -> void:
	global_transform = xf
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	reset_physics_interpolation()
	if is_drifting:
		is_drifting = false
		drift_ended.emit(drift_score)
	drift_score = 0.0
	_drift_exit_t = 0.0
	if nitro_active:
		nitro_active = false
		nitro_ended.emit()
	if refill_nitro:
		nitro_amount = 1.0
	steer_angle_rad = 0.0
	_shift_t = 0.0
	_since_shift = spec.min_shift_gap_s
	_rpm_raw = 0.0
	_rpm_disp = spec.idle_rpm
	rpm_norm = 0.0
	_brake_applied = 0.0
	_rear_scale = 1.0
	_yaw_avg = 0.0
	_centred_t = 0.0
	_contact_t = 0.0
	_guard_contact_s = 0.0
	_guard_ride_s = 0.0
	_guard_side = 0.0
	_drift_boost_t = 0.0
	_slip_prev = 0.0
	_servo_dir = 0.0
	_exit_push_t = 0.0
	_launch_boost_t = 0.0
	_turning = false
	gear = 1


## Read-only: true while the exit push boost runs (a drift or grip turn just ended above the entry speed).
func is_exit_push_active() -> bool:
	return _exit_push_t > 0.0


## Read-only: true while a grip turn above the yaw threshold is in progress.
func is_grip_turning() -> bool:
	return _turning


## While frozen the car holds its place on the grid and ignores input (engine may still rev).
func set_frozen_for_grid(frozen: bool) -> void:
	if _frozen and not frozen:
		launch_perfect = _grid_throttle_s > 0.0 and _grid_throttle_s <= LAUNCH_WINDOW_S
		_launch_boost_t = LAUNCH_BOOST_S if launch_perfect else 0.0
		launch_rated.emit(launch_perfect)
	_grid_throttle_s = 0.0
	_frozen = frozen
	freeze = frozen
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO


## Read-only: true while the car is held on the grid.
func is_frozen_for_grid() -> bool:
	return _frozen


## Keep signed suspension displacement for replays. The 0..1 dashboard value loses droop and bump stops.
func wheel_travel_m(index: int) -> float:
	return spec.suspension_rest - _distance[index]


func apply_replay_travel(index: int, travel_m: float) -> void:
	_distance[index] = spec.suspension_rest - travel_m
	wheel_compression[index] = clampf(travel_m / maxf(spec.suspension_travel, MIN_DIVISOR), 0.0, 1.0) if wheel_contact[index] else 0.0


## Local-space wheel centre for visuals, index 0..3 = FL, FR, RL, RR.
func get_wheel_local_position(index: int) -> Vector3:
	if index < 0 or index >= WHEEL_COUNT or _mounts.size() < WHEEL_COUNT:
		return Vector3.ZERO
	var m: Vector3 = _mounts[index]
	var radius: float = spec.wheel_radius_front if index < FRONT_COUNT else spec.wheel_radius_rear
	return Vector3(m.x, m.y - _distance[index] + radius, m.z)


func _geared() -> bool:
	return spec.gear_ratios.size() > 0


## Counter-steer assist on the steer command; `over` already carries the share given back to a driver steering into the slide.
func _assisted_steer(steer_in: float, slip: float, over: float) -> float:
	if over <= 0.0:
		return steer_in
	# PlayerDriver enables the drift servo. Preserve the original spec blend for AI cars.
	var input_priority: float = 1.0 if drift_servo else clampf(spec.counter_steer_input_priority, 0.0, 1.0)
	var assist_weight: float = clampf(over * spec.counter_steer_assist, 0.0, 1.0)
	var legacy_command: float = lerpf(steer_in, -signf(slip), assist_weight)
	# With full input priority the assist scales with player input, so it approaches zero
	# continuously at centre and cannot reverse the player's direction.
	var authority_command: float = steer_in - signf(slip) * absf(steer_in) * (1.0 - absf(steer_in)) * assist_weight * 0.5
	return lerpf(legacy_command, authority_command, input_priority)


func _total_ratio(g: int) -> float:
	return spec.gear_ratios[clampi(g, 1, spec.gear_ratios.size()) - 1] * spec.final_drive


## Wheel drive force from engine torque, current gear and rpm. Zero during a shift cut and at the limiter.
func _gear_drive_force() -> float:
	if _rpm_raw >= spec.redline_rpm:
		return 0.0
	var cut: float = SHIFT_CUT_KEEP if _shift_t > 0.0 else 1.0  # a hard zero here kicked the yaw rate of a held corner at every shift
	var rpm_eff: float = maxf(_rpm_raw, spec.launch_rpm)
	var torque: float = spec.peak_torque_nm * spec.torque_curve.sample(clampf(rpm_eff / spec.redline_rpm, 0.0, 1.0))
	var force: float = torque * _total_ratio(maxi(gear, 1)) * spec.drivetrain_efficiency / maxf(spec.drive_radius(), MIN_DIVISOR)
	if spec.drive_force_limit_n > 0.0:
		force = minf(force, spec.drive_force_limit_n)
	return cut * force


## Slip-angle tyre curve, x = slip / peak slip: smooth rise to the peak, then a fall to the sliding grip.
func _tyre_curve(x: float) -> float:
	var a: float = absf(x)
	var f: float
	if a <= 1.0:
		f = sin(a * PI * 0.5)
	else:
		var t: float = clampf((a - 1.0) / maxf(spec.tyre_falloff_slip_mult - 1.0, MIN_DIVISOR), 0.0, 1.0)
		f = lerpf(1.0, spec.tyre_falloff_ratio, t * t * (3.0 - 2.0 * t))
	return signf(x) * f


func _update_gearbox(v_long: float, delta: float) -> void:
	var n: int = spec.gear_ratios.size()
	_shift_t = maxf(0.0, _shift_t - delta)
	_since_shift += delta
	if v_long < -spec.reverse_engage_ms:
		gear = 0
		rpm_norm = clampf(-v_long / maxf(spec.reverse_speed_kmh / KMH_PER_MS, MIN_DIVISOR), 0.0, 1.0)
		_rpm_raw = 0.0
		_rpm_disp = spec.idle_rpm
		return
	if gear < 1:
		gear = 1
	var r: float = maxf(spec.drive_radius(), MIN_DIVISOR)
	_rpm_raw = maxf(v_long, 0.0) / r * _total_ratio(gear) * 60.0 / TAU
	if _shift_t <= 0.0 and _since_shift >= spec.min_shift_gap_s:
		if _rpm_raw >= spec.upshift_rpm_norm * spec.redline_rpm and gear < n:
			gear += 1
			_shift_t = spec.shift_time_s
			_since_shift = 0.0
		elif _rpm_raw < spec.downshift_rpm_norm * spec.redline_rpm and gear > 1:
			gear -= 1
			_since_shift = 0.0
	# Drive force and the tachometer must use the selected gear, including on the shift tick.
	_rpm_raw = maxf(v_long, 0.0) / r * _total_ratio(gear) * 60.0 / TAU
	# on the grid (frozen) a held throttle revs the engine against the limiter of the launch rpm: the countdown is heard
	var shown: float = maxf(_rpm_raw, spec.launch_rpm if input.throttle > 0.0 else spec.idle_rpm)
	_rpm_disp = lerpf(_rpm_disp, shown, clampf(RPM_DISP_RATE * delta, 0.0, 1.0))
	rpm_norm = clampf((_rpm_disp - spec.idle_rpm) / maxf(spec.redline_rpm - spec.idle_rpm, MIN_DIVISOR), 0.0, 1.0)


func _update_gear_and_rpm(kmh: float, v_long: float, delta: float) -> void:
	if _geared():
		_update_gearbox(v_long, delta)
		return
	if v_long < -spec.reverse_engage_ms:
		gear = 0
		rpm_norm = clampf(-v_long / maxf(spec.reverse_speed_kmh / KMH_PER_MS, MIN_DIVISOR), 0.0, 1.0)
		_rpm_disp = spec.idle_rpm
		return
	var band: float = maxf(spec.top_speed_kmh / float(maxi(spec.gear_count, 1)), MIN_DIVISOR)
	var g: int = clampi(int(kmh / band) + 1, 1, maxi(spec.gear_count, 1))
	if g == gear - 1 and kmh > float(g) * band * LEGACY_DOWNSHIFT_AT:
		g = gear  # no hunting between two gears at the shift speed
	gear = g
	# Display only (rev counter and engine sound): rpm is proportional to the speed in the gear, so an upshift falls by the
	# gear ratio g / (g + 1). Until 2026-12-14 every upshift fell to idle and climbed from there in all 33 cars without ratios.
	var rpm: float = minf(kmh / (float(g) * band), 1.0) * spec.upshift_rpm_norm * spec.redline_rpm
	rpm = maxf(rpm, spec.launch_rpm if g == 1 and input.throttle > 0.0 else spec.idle_rpm)
	_rpm_disp = lerpf(_rpm_disp, rpm, clampf(RPM_DISP_RATE * delta, 0.0, 1.0))
	rpm_norm = clampf((_rpm_disp - spec.idle_rpm) / maxf(spec.redline_rpm - spec.idle_rpm, MIN_DIVISOR), 0.0, 1.0)


## Force that opposes the wheel's motion, limited so it cannot reverse the motion within one tick.
func _resist(mag: float, v_wheel: float, delta: float, mw: float) -> float:
	var limit: float = absf(v_wheel) * mw / maxf(delta, DIV_EPS)
	return -signf(v_wheel) * minf(absf(mag), limit)


## Central force plus the torque of its offset from the centre of mass.
func _apply_at(point: Vector3, force: Vector3, com: Vector3) -> void:
	apply_central_force(force)
	apply_torque((point - com).cross(force))


func _safe_normalize(v: Vector3, fallback: Vector3) -> Vector3:
	if v.length_squared() < DIV_EPS:
		return fallback
	return v.normalized()

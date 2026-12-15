class_name CarVisual
extends Node3D
## Cosmetic driver of a car model. Lives under the ArcadeCar and only reads its state.
## Wheels and brakes are placed in car space from ArcadeCar, so the model follows physics without
## touching the car. Physics values are stored per tick and interpolated per frame with the physics fraction.

const WHEEL_NAMES: PackedStringArray = ["wheel_FL", "wheel_FR", "wheel_RL", "wheel_RR"]
const BRAKE_NAMES: PackedStringArray = ["brake_FL", "brake_FR", "brake_RL", "brake_RR"]
const MAT_PAINT: String = "M_Paint"
const MAT_LIGHT_REAR: String = "M_LightRear"
const MAT_BRAKE_DISC: String = "M_BrakeDisc"
const WING_NAME: String = "wing"  ## optional model node: pitched about its own origin (put the origin on the hinge)
const DISC_MIN_THICK_M: float = 0.01  ## thinner brake meshes are flat wheel-face plates (vintage cars): no glow
const DISC_SHADER_PATH: String = "res://vehicles/disc_glow.gdshader"
const DISC_RING_INNER: float = 0.62  ## the friction ring: from this share of the disc radius ...
const DISC_RING_OUTER: float = 0.96  ## ... to this; the hat and the wheel face stay dark
const DISC_RING_PROUD_M: float = 0.002
const DISC_RING_SEGMENTS: int = 24
const WHEEL_COUNT: int = 4
const FRONT_COUNT: int = 2
const MIN_DT: float = 0.0001  ## divisor floor for the acceleration estimate, not a tunable
const BRAKE_HALO: float = 3.2  ## braking: the tail halo burns this much more on top of its running level
const STATIC_SAG_M: float = 0.05  ## fallback when a car has no spec: its own weight compresses the springs about this much (measured 0.046-0.058 on the starter)
const ARCH_TRAVEL_M: float = 0.032  ## Combined pitch and roll travel at the most compressed corner.
const ARCH_LIMIT_M: float = 0.044  ## Reserve 12 mm more for suspension movement before lifting the shell.
const PITCH_GAIN: float = 1.25  ## dive and squat are the cue on a rear-view camera: pitch reads stronger than roll
const PITCH_CAP_RAD: float = 0.0873  ## Soft spring target, constrained by the wheel arches before rendering.
const TILT_MASS_REF_KG: float = 1320.0  ## the starter: tilt scale 1.0
const TILT_MASS_EXP: float = 0.8
const TILT_MASS_MIN: float = 0.75
const TILT_MASS_MAX: float = 1.35

@export var tilt_max_rad: float = 0.068  ## body roll soft clamp (tanh), pitch uses PITCH_CAP_RAD (3.9 deg; 3.2 until 2026-12-14 hardly read from the chase camera); 0.03 read as a rigid box
@export var tilt_per_accel: float = 0.0075  ## rad per m/s^2 of acceleration for the 1320 kg starter (0.0050 until 2026-12-15, 0.0038 before 2026-12-14); scaled by mass, pitch x PITCH_GAIN
@export var tilt_spring_hz: float = 2.1  ## body sway natural frequency: the body settles with one small rebound
@export var tilt_damping: float = 0.55  ## damping ratio of the sway (1 = no rebound)
@export var tilt_per_compression: float = 0.12  ## rad per unit of suspension compression difference
@export var tilt_smooth_hz: float = 6.0  ## 1/s, how fast the body follows the target tilt
@export var light_rest: float = CarMaterials.REAR_REST  ## rear light emission multiplier at rest
@export var light_brake: float = CarMaterials.REAR_BRAKE  ## rear light emission multiplier while braking
@export var light_smooth_hz: float = 12.0
@export var brake_input_min: float = 0.05  ## brake input below this does not light the rear lamps
@export var disc_heat_per_s: float = 0.6  ## heat gained per second of hard braking at disc_heat_ref_kmh (1 = glowing)
@export var disc_heat_ref_kmh: float = 160.0  ## braking from higher speed heats faster, capped at 1.3 times
@export var disc_heat_min_kmh: float = 90.0  ## below this speed braking does not heat the discs visibly
@export var disc_heat_min_brake: float = 0.5  ## a light touch of the brake never makes them glow
@export var disc_cool_s: float = 1.2  ## time constant of the cool-down: the glow is gone 2-3 s after the stop
@export var disc_glow_energy: float = 1.0  ## a third of round 2's emission: dim red, orange only at the peak
@export var wing_brake_deg: float = 14.0  ## air-brake angle (trailing edge up) under hard braking
@export var wing_nitro_deg: float = -4.0  ## flatter under nitro
@export var wing_hz: float = 5.0  ## how fast the wing follows

static var living_parts: bool = true  ## devtools before/after: off = no disc glow, no lamp glow, no wing (set before setup)

var _car: ArcadeCar = null
var _model: Node3D = null
var _tilt_node: Node3D = null  ## the node that carries the body tilt (the Visual under the car)
var _tilt_rest: Transform3D = Transform3D.IDENTITY
var _wheels: Array[Node3D] = []
var _brakes: Array[Node3D] = []  ## LOD0 also anchors the hot-disc overlay.
var _active_brakes: Array[Node3D] = []
var _wheel_lod := 0
var _wheel_rest: Array[Basis] = []
var _brake_rest: Array[Basis] = []
var _prev_pos: Array[Vector3] = []
var _curr_pos: Array[Vector3] = []
var _prev_spin: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _curr_spin: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _prev_steer: float = 0.0
var _curr_steer: float = 0.0
var _prev_vel: Vector3 = Vector3.ZERO
var _accel_local: Vector3 = Vector3.ZERO  ## m/s^2 in car space, x right, z backward
var _compression: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _wheel_rest_y: Array[float] = []
var _pitch: float = 0.0
var _roll: float = 0.0
var _pitch_v: float = 0.0
var _tgt_pitch: float = 0.0
var _tgt_roll: float = 0.0
var _roll_v: float = 0.0
var _light_now: float = 0.0
var _paint_mats: Array[StandardMaterial3D] = []
var _light_mats: Array[StandardMaterial3D] = []
var _disc_mat: ShaderMaterial = null  ## one per car, shared by its four glow rings
var _rings: Array[MeshInstance3D] = []
var _disc_heat: float = 0.0
## Last values written to the light and disc materials (NAN = never): a material parameter write re-uploads the material
## on the render thread, so _process writes only a change (per car, every frame; iPhone stutter pass 2026-12-09).
var _light_written: float = NAN
var _disc_written: Vector2 = Vector2(NAN, NAN)  ## (heat, energy)
var _wing: Node3D = null
var _wing_rest: Basis = Basis.IDENTITY
var _wing_deg: float = 0.0
var _lamp_glow: LampGlow = null
var _headlights: Headlights = null
var _headlights_look: int = 0  ## frames left to look for the car's Headlights (CarFx is added after the visual)
var _warned: bool = false


func _init() -> void:
	process_physics_priority = 1  ## after the car (priority 0) has stepped this tick


## A CarLod model builds its per-car engine materials in its own _ready, which runs before this one (the model is an
## earlier child of the car) and replaces the copies setup() made. Take those: before this, brake lights and paint
## changes in a race went to materials no mesh used.
func _ready() -> void:
	if _model is CarLod:
		_paint_mats.clear()
		_light_mats.clear()
		_collect_materials(_model, false)


## Binds to a car and its model. The model must be a descendant of the car. Call once, after the car is built.
func setup(car: ArcadeCar, model: Node3D) -> void:
	_car = car
	_model = model
	_tilt_node = model.get_parent() as Node3D
	if _tilt_node == null or _tilt_node == car:
		_tilt_node = model
	_tilt_rest = _tilt_node.transform
	# The body tilt, the wheels and the moving parts are posed in _process, with the tick fraction already in them. Left on, the engine blended
	# each pose with the frame before by the same fraction, so body and wheels trembled whenever frames and ticks drifted apart (2026-12-15).
	_tilt_node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for i: int in WHEEL_COUNT:
		var w: Node3D = _find(WHEEL_NAMES[i])
		var b: Node3D = _find(BRAKE_NAMES[i])
		_wheels.append(w)
		_brakes.append(b)
		_wheel_rest.append(_chain(w).basis if w != null else Basis.IDENTITY)
		_brake_rest.append(_chain(b).basis if b != null else Basis.IDENTITY)
		var p: Vector3 = _car.get_wheel_local_position(i)
		_prev_pos.append(p)
		_curr_pos.append(p)
		_compression[i] = _car.wheel_compression[i]
		_prev_spin[i] = _car.wheel_spin_rad[i]
		_curr_spin[i] = _car.wheel_spin_rad[i]
	_active_brakes = _brakes
	_prev_steer = _car.steer_angle_rad
	_curr_steer = _car.steer_angle_rad
	_prev_vel = _car.linear_velocity
	_seat_model_on_suspension()
	_collect_materials(model)
	if not living_parts:
		return
	_build_disc_rings()
	_wing = model.find_child(WING_NAME, true, false) as Node3D
	if _wing != null:
		_wing_rest = _wing.basis
	_build_lamp_glow()


## The model's wheels rest where its author put them (Noctra: wheel centres 0.49 m above where the suspension holds
## them), so the body floated over wheels pulled down to the physics position, and LOD1/LOD2 cars hovered. Lower the
## whole model so its resting wheel centres sit at the physics rest height (mount - rest length + radius + static sag).
func _seat_model_on_suspension() -> void:
	if _car.spec == null:
		return
	var model_y: float = 0.0
	var phys_y: float = 0.0
	var n: int = 0
	for i: int in WHEEL_COUNT:
		if _wheels[i] == null:
			continue
		var radius: float = _car.spec.wheel_radius_front if i < FRONT_COUNT else _car.spec.wheel_radius_rear
		model_y += _chain(_wheels[i]).origin.y
		var rest_y := _car.spec.mount_height - _car.spec.suspension_rest + radius + static_sag_m(_car.spec)
		phys_y += rest_y
		_wheel_rest_y.append(rest_y)
		n += 1
	if n == 0:
		return
	_tilt_rest.origin.y += (phys_y - model_y) / float(n)
	_tilt_node.transform = _tilt_rest


## The real static sag of a car: a quarter of its weight on one spring, never more than the suspension can give.
static func static_sag_m(spec: CarSpec) -> float:
	if spec == null or spec.spring_stiffness <= 0.0:
		return STATIC_SAG_M
	return clampf(spec.mass_kg * 9.8 / 4.0 / spec.spring_stiffness, 0.02, maxf(spec.suspension_travel * 0.8, 0.02))


## Tilt scale of a car by its mass: a 1000 kg hatch sits lighter on its springs than a 2150 kg brute (x0.78 to x1.34).
static func tilt_mass_scale(mass_kg: float) -> float:
	return clampf(pow(maxf(mass_kg, 1.0) / TILT_MASS_REF_KG, TILT_MASS_EXP), TILT_MASS_MIN, TILT_MASS_MAX)


## Smooth clamp: follows x for small values, never passes cap (so launch, brake and a cruise pull stay different).
static func soft_clamp(x: float, cap: float) -> float:
	return cap * tanh(x / cap)


## Sets the albedo of every M_Paint material. Materials were duplicated in setup, so cars never share them.
func set_paint(colour: Color) -> void:
	# Layered paint replaces surface materials after setup. Recolour the active LODs too.
	if _model is CarLod:
		(_model as CarLod).paint_colour = colour
		CarMaterials.set_paint(_model, colour)
		return
	for m: StandardMaterial3D in _paint_mats:
		m.albedo_color = colour


## Car-space origin of a wheel node, read from the scene tree (not from the cached target).
func wheel_car_origin(index: int) -> Vector3:
	if not has_wheel(index):
		return Vector3.ZERO
	return _chain(_wheels[index]).origin


func has_wheel(index: int) -> bool:
	return index >= 0 and index < _wheels.size() and _wheels[index] != null


func _physics_process(delta: float) -> void:
	if _car == null:
		return
	for i: int in WHEEL_COUNT:
		_prev_pos[i] = _curr_pos[i]
		_curr_pos[i] = _car.get_wheel_local_position(i)
		_prev_spin[i] = fposmod(_curr_spin[i], TAU)
		_curr_spin[i] = _car.wheel_phase_near(i, _prev_spin[i], delta)
		_compression[i] = _car.wheel_compression[i]
	_prev_steer = _curr_steer
	_curr_steer = _car.steer_angle_rad
	var v: Vector3 = _car.linear_velocity
	var a: Vector3 = (v - _prev_vel) / maxf(delta, MIN_DT)
	_prev_vel = v
	_accel_local = _car.global_basis.transposed() * a


func _process(delta: float) -> void:
	if _car == null:
		return
	var f: float = Engine.get_physics_interpolation_fraction()
	_update_tilt(delta, f)
	_place_wheels(f)
	_update_lights(delta)
	_update_living_parts(delta)


func _update_tilt(delta: float, f: float = 1.0) -> void:
	var per_accel: float = tilt_per_accel * (tilt_mass_scale(_car.spec.mass_kg) if _car.spec != null else 1.0)
	var ax: float = -_accel_local.z * per_accel * PITCH_GAIN  # braking (negative forward accel) dips the nose
	var ay: float = -_accel_local.x * per_accel  # the body leans away from the centre of a turn
	var comp_front: float = (_compression[0] + _compression[1]) * 0.5
	var comp_rear: float = (_compression[2] + _compression[3]) * 0.5
	var comp_left: float = (_compression[0] + _compression[2]) * 0.5
	var comp_right: float = (_compression[1] + _compression[3]) * 0.5
	ax += (comp_rear - comp_front) * tilt_per_compression
	ay += (comp_left - comp_right) * tilt_per_compression
	# Sprung body: a second-order follow (spring tilt_spring_hz, damping tilt_damping) instead of a first-order lag, so a hard
	# brake or a quick flick of the wheel shows the weight move and settle with one small rebound. tilt_smooth_hz is kept
	# as the input pre-filter (it takes the per-tick noise out of the finite-difference acceleration).
	var k: float = 1.0 - exp(-tilt_smooth_hz * 2.0 * delta)
	_tgt_pitch = lerpf(_tgt_pitch, soft_clamp(ax, PITCH_CAP_RAD), k)
	_tgt_roll = lerpf(_tgt_roll, soft_clamp(ay, tilt_max_rad), k)
	var w: float = TAU * tilt_spring_hz
	var dt: float = minf(delta, 0.05)
	_pitch_v += (w * w * (_tgt_pitch - _pitch) - 2.0 * tilt_damping * w * _pitch_v) * dt
	_roll_v += (w * w * (_tgt_roll - _roll) - 2.0 * tilt_damping * w * _roll_v) * dt
	_pitch = clampf(_pitch + _pitch_v * dt, -PITCH_CAP_RAD * 1.2, PITCH_CAP_RAD * 1.2)
	_roll = clampf(_roll + _roll_v * dt, -tilt_max_rad * 1.2, tilt_max_rad * 1.2)
	if _tilt_node != null:
		_tilt_node.transform = _body_pose(f)


## Wheels stay on their physical contacts. Limit the extra artistic lean by axle reach,
## then let the shell rise if a bump pushes a wheel farther into the arch.
func _body_pose(f: float) -> Transform3D:
	var lean := Vector3(_pitch, 0.0, _roll)
	var pose := _tilt_rest
	var lift := 0.0
	if _wheel_rest_y.size() == WHEEL_COUNT:
		var reach := 0.0
		var compression := 0.0
		for i: int in WHEEL_COUNT:
			var p := _prev_pos[i].lerp(_curr_pos[i], f)
			var dip := _pitch * p.z - _roll * p.x
			reach = maxf(reach, absf(dip))
			compression = maxf(compression, p.y - _wheel_rest_y[i])
		if reach > 0.00001:
			lean *= soft_clamp(reach, ARCH_TRAVEL_M) / reach
		if compression > ARCH_LIMIT_M - ARCH_TRAVEL_M:
			for i: int in WHEEL_COUNT:
				var p := _prev_pos[i].lerp(_curr_pos[i], f)
				lift = maxf(lift, p.y - _wheel_rest_y[i] + lean.x * p.z - lean.z * p.x - ARCH_LIMIT_M)
	pose.basis = Basis.from_euler(lean) * _tilt_rest.basis
	pose.origin.y += lift
	return pose


func _place_wheels(f: float) -> void:
	# Setup finds the first wheel set (LOD0). Rebind only on the frame a different
	# set is drawn, before CarWheelBatch copies the poses. Far LODs omit brakes.
	if _model is CarLod:
		var lod := _model as CarLod
		if _wheel_lod != lod.get_active_lod():
			_wheel_lod = lod.get_active_lod()
			var wheels := lod.get_wheel_nodes()
			if wheels.size() == WHEEL_COUNT:
				_wheels = wheels
				_active_brakes = lod.get_brake_nodes()
	var steer: float = lerpf(_prev_steer, _curr_steer, f)
	var steer_basis: Basis = Basis(Vector3.UP, -steer)  ## positive steer = right; a right turn is a negative yaw
	for i: int in WHEEL_COUNT:
		var pos: Vector3 = _prev_pos[i].lerp(_curr_pos[i], f)
		var spin: float = lerpf(_prev_spin[i], _curr_spin[i], f)
		var yaw: Basis = steer_basis if i < FRONT_COUNT else Basis.IDENTITY
		var w: Node3D = _wheels[i]
		if w != null:
			_set_car_pose(w, Transform3D(yaw * _wheel_rest[i] * Basis(Vector3.RIGHT, spin), pos))
		var br: Node3D = _active_brakes[i] if i < _active_brakes.size() else null
		if br != null:
			_set_car_pose(br, Transform3D(yaw * _brake_rest[i], pos))


func _update_lights(delta: float) -> void:
	var braking: bool = _car.input != null and _car.input.brake > brake_input_min
	var target: float = light_brake if braking else light_rest
	_light_now = settle(lerpf(_light_now, target, 1.0 - exp(-light_smooth_hz * delta)), target)
	if not param_changed(_light_written, _light_now):
		return
	_light_written = _light_now
	for m: StandardMaterial3D in _light_mats:
		m.emission_energy_multiplier = _light_now


## Below this a material parameter change is not written (light energy and disc heat, 0..~3).
const PARAM_EPS: float = 0.002


## An exponential follow never lands on its target: snap the last PARAM_EPS so the writes stop. Pure, tested.
static func settle(value: float, target: float) -> float:
	return target if absf(value - target) < PARAM_EPS else value


## True when value must be written over last (NAN = never written). Pure, tested.
static func param_changed(last: float, value: float) -> bool:
	return is_nan(last) or absf(value - last) >= PARAM_EPS or (value == 0.0) != (last == 0.0)


## Brake disc heat glow and the wing angle: cosmetic, from the car's own input and speed.
func _update_living_parts(delta: float) -> void:
	var brake: float = _car.input.brake if _car.input != null else 0.0
	if brake >= disc_heat_min_brake and _car.speed_kmh >= disc_heat_min_kmh:
		var speed_k: float = clampf(_car.speed_kmh / disc_heat_ref_kmh, 0.0, 1.3)
		_disc_heat = minf(_disc_heat + brake * speed_k * disc_heat_per_s * delta, 1.0)
	else:
		_disc_heat *= exp(-delta / disc_cool_s)
	var glow: float = smoothstep(0.35, 1.0, _disc_heat)
	if _disc_mat != null:
		if param_changed(_disc_written.x, glow):
			_disc_written.x = glow
			_disc_mat.set_shader_parameter("heat", glow)
		if param_changed(_disc_written.y, disc_glow_energy):
			_disc_written.y = disc_glow_energy
			_disc_mat.set_shader_parameter("energy", disc_glow_energy)
	for i: int in _rings.size():
		var ring: MeshInstance3D = _rings[i]
		if ring == null:
			continue
		ring.visible = glow > 0.01
		if ring.visible:
			ring.transform = (_brakes[i] as Node3D).transform
	_update_lamp_glow()
	if _wing != null:
		var target: float = 0.0
		if brake > brake_input_min and _car.speed_kmh > 60.0:
			target = wing_brake_deg * brake
		elif _car.nitro_active:
			target = wing_nitro_deg
		_wing_deg = lerpf(_wing_deg, target, 1.0 - exp(-wing_hz * delta))
		_wing.basis = Basis(Vector3.RIGHT, deg_to_rad(_wing_deg)) * _wing_rest


## The night lamp glow sits on the tilting body, built from the model's own lamp meshes.
func _build_lamp_glow() -> void:
	var front: MeshInstance3D = _model.find_child("lights_front", true, false) as MeshInstance3D
	var rear: MeshInstance3D = _model.find_child("lights_rear", true, false) as MeshInstance3D
	if front == null and rear == null:
		return
	var to_local: Transform3D = _chain(_tilt_node).affine_inverse()
	var heads := PackedVector3Array()
	var tails := PackedVector3Array()
	if front != null:
		for p: Vector3 in LampGlow.lamp_centres(front, _chain(front), true):
			heads.append(to_local * p)
	if rear != null:
		for p: Vector3 in LampGlow.lamp_centres(rear, _chain(rear), false):
			tails.append(to_local * p)
	_lamp_glow = LampGlow.new()
	_lamp_glow.name = "LampGlow"
	_tilt_node.add_child(_lamp_glow)
	_lamp_glow.build(heads, tails, true, to_local.basis * Vector3.FORWARD)
	_headlights_look = 600


## Lamps glow when the car's head lamps are on (CarFx: sunset and night). Beams only with real spots (the player).
func _update_lamp_glow() -> void:
	if _lamp_glow == null:
		return
	if _headlights == null and _headlights_look > 0:
		_headlights_look -= 1
		for c: Node in _car.get_children():
			if c is CarFx:
				_headlights = (c as CarFx).headlights
	var on: bool = false
	if _headlights != null:
		for c: Node in _headlights.get_children():
			if c is Node3D and (c as Node3D).visible:
				on = true
	if not on:
		if _lamp_glow.visible:
			_lamp_glow.set_gains(0.0, 0.0, 0.0)
		return
	var brake_k: float = clampf((_light_now - light_rest) / maxf(light_brake - light_rest, MIN_DT), 0.0, 1.0)
	_lamp_glow.set_gains(_headlights.lens_gain, 1.0 + BRAKE_HALO * brake_k, 0.0 if _headlights.lamp_pools else 1.0)


## One dim glow ring per brake disc (disc_glow.gdshader), on the friction zone just outboard of the disc face, as a
## sibling of the brake node (a batched brake node is hidden, so a child of it would be too). Hidden while cold.
## A flat plate (the vintage cars' added brake) is the visible wheel face, not a disc behind spokes: no ring.
func _build_disc_rings() -> void:
	_disc_mat = ShaderMaterial.new()
	_disc_mat.shader = load(DISC_SHADER_PATH) as Shader
	for i: int in WHEEL_COUNT:
		var b: MeshInstance3D = _brakes[i] as MeshInstance3D
		if b == null or b.mesh == null or b.get_parent() == null:
			_rings.append(null)
			continue
		var box: AABB = b.mesh.get_aabb()
		var sz: Vector3 = box.size
		var axis: int = 0 if sz.x <= sz.y and sz.x <= sz.z else (1 if sz.y <= sz.z else 2)
		if sz[axis] < DISC_MIN_THICK_M:
			_rings.append(null)
			continue
		var r: float = 0.5 * minf(sz[(axis + 1) % 3], sz[(axis + 2) % 3])
		var out_car: Vector3 = Vector3(signf(_chain(b).origin.x), 0.0, 0.0)
		var out_local: Vector3 = (_chain(b).basis.inverse() * out_car)
		var n: Vector3 = Vector3.ZERO
		n[axis] = signf(out_local[axis]) if out_local[axis] != 0.0 else 1.0
		var centre: Vector3 = box.get_center() + n * (sz[axis] * 0.5 + DISC_RING_PROUD_M)
		var ring := MeshInstance3D.new()
		ring.name = "DiscGlow%d" % i
		ring.mesh = _ring_mesh(centre, n, r * DISC_RING_INNER, r * DISC_RING_OUTER)
		ring.material_override = _disc_mat
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.visible = false
		b.get_parent().add_child(ring)
		_rings.append(ring)


static func _ring_mesh(centre: Vector3, n: Vector3, r0: float, r1: float) -> ArrayMesh:
	var u: Vector3 = n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var v: Vector3 = n.cross(u).normalized()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: int in DISC_RING_SEGMENTS:
		var a0: float = TAU * float(k) / DISC_RING_SEGMENTS
		var a1: float = TAU * float(k + 1) / DISC_RING_SEGMENTS
		var d0: Vector3 = u * cos(a0) + v * sin(a0)
		var d1: Vector3 = u * cos(a1) + v * sin(a1)
		for p: Array in [[d0, r0, 0.0], [d0, r1, 1.0], [d1, r1, 1.0], [d0, r0, 0.0], [d1, r1, 1.0], [d1, r0, 0.0]]:
			st.set_normal(n)
			st.set_uv(Vector2(float(p[2]), 0.0))
			st.add_vertex(centre + (p[0] as Vector3) * float(p[1]))
	return st.commit()


## Heat of the brake discs, 0 cold to 1 glowing (tests, captures).
func disc_heat() -> float:
	return _disc_heat


## Writes a car-space pose into a node by converting through its parent chain, which may carry the tilt.
func _set_car_pose(node: Node3D, car_xf: Transform3D) -> void:
	var parent: Node3D = node.get_parent() as Node3D
	var parent_xf: Transform3D = _chain(parent) if parent != null else Transform3D.IDENTITY
	node.transform = parent_xf.affine_inverse() * car_xf


## Transform of node in car space: the product of local transforms from node up to the car, node included.
func _chain(node: Node) -> Transform3D:
	var xf: Transform3D = Transform3D.IDENTITY
	var n: Node = node
	while n != null and n != _car and n is Node3D:
		xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf


func _find(node_name: String) -> Node3D:
	var n: Node = _model.find_child(node_name, true, false)
	if n == null:
		if not _warned:
			push_warning("CarVisual: model has no node named %s" % node_name)
		return null
	return n as Node3D


## Collects the M_Paint and M_LightRear materials. own = true gives every such surface its own duplicate first, so
## cars built from one scene stay independent; false takes the materials as they are (CarLod's are per car already).
func _collect_materials(root: Node, own: bool = true) -> void:
	_light_written = NAN  # new or re-collected materials: the next _update_lights writes them
	for n: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi.mesh == null:
			continue
		# A mesh-wide override would replace every surface, so move it onto each surface first.
		var base: Material = mi.material_override
		if base != null:
			mi.material_override = null
			for s: int in mi.mesh.get_surface_count():
				mi.set_surface_override_material(s, base)
		for s: int in mi.mesh.get_surface_count():
			var mat: Material = mi.get_active_material(s)
			if not (mat is StandardMaterial3D):
				continue
			var mat_name: String = mat.resource_name
			if mat_name != MAT_PAINT and mat_name != MAT_LIGHT_REAR:
				continue
			var dup: StandardMaterial3D = mat as StandardMaterial3D
			if own:
				dup = dup.duplicate() as StandardMaterial3D
				mi.set_surface_override_material(s, dup)
			var into: Array[StandardMaterial3D] = _paint_mats if mat_name == MAT_PAINT else _light_mats
			if not into.has(dup):  # one material serves all three LODs of a CarLod
				into.append(dup)
			if mat_name == MAT_LIGHT_REAR:
				dup.emission_enabled = true

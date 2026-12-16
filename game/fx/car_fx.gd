class_name CarFx
extends Node3D
## Put under an ArcadeCar. Drives nitro flames, tyre smoke, hit sparks, headlights
## from the car's signals and state only. Everything it creates is a child of this node, so freeing
## the car frees every emitter. Pools are built once in _ready; nothing is allocated per frame.

const RL: int = 2  ## rear-left index in ArcadeCar.wheel_slip
const RR: int = 3
const NITRO_FULL_KMH: float = 250.0

const TIP_NODES: String = "exhaust_tip_*"  ## empty nodes at the tail pipe outlets of a car model (prepare_vehicle.py, LOD0)
const NO_PIPE_HALF_GAP_M: float = 0.25  ## a model without pipes: two flames this far either side of the centre line
const NO_PIPE_HEIGHT_M: float = 0.32  ## and this high above the road
const NO_PIPE_INSET_M: float = 0.05  ## in from the tail end of the body box
const TRAIL_INSET_M: float = 0.1  ## nitro air streaks: in from the body box corners
const TRAIL_ABOVE_BOX_M: float = 0.15  ## and this far above the collision box top: about the rear deck line
## Approximate rear contact points: wheelbase 2.66 m, rear track 1.64 m (check against the spec).
@export var rear_wheel_offsets: PackedVector3Array = PackedVector3Array([Vector3(-0.82, -0.2, 1.33), Vector3(0.82, -0.2, 1.33)])
## Rear slip angle above which tyre smoke starts, and the angle range over which it reaches full amount.
@export var smoke_slip_deg: float = 8.0
## Wheelspin smoke only from a standing start: below this speed and at this throttle or more.
@export var smoke_launch_max_kmh: float = 15.0
@export var smoke_launch_throttle: float = 0.5
const SMOKE_SLIP_RANGE_DEG: float = 12.0
## Slip and drift smoke need this speed: a bump or spin at 20-30 km/h does not cook the tyres.
@export var smoke_min_kmh: float = 35.0
const SMOKE_MIN_SPEED_MS: float = 3.0  ## below this the slip angle is noise
const DRIFT_SMOKE_MIN: float = 0.9  ## a drift always smokes hard, whatever its slip angle (0.8 until the 2026-12-15 fx2 pass); a wider slip adds the last tenth
## Hard braking from speed (player only): light dark marks and a thin haze at the rear tyres.
const BRAKE_MARK_MIN: float = 0.8  ## pedal
const BRAKE_MARK_KMH: float = 120.0
const BRAKE_MARK_STRENGTH: float = 0.5  ## alpha share of a drift mark
const BRAKE_SMOKE: float = 0.3  ## share of the smoke emitters
## Wall scrape: while the car rides a guard wall, a small spark puff every SCRAPE_STEP_S (0.13 s at 30 km/h down to 0.1 s at 200).
const SCRAPE_MIN_S: float = 0.08  ## seconds of unbroken wall contact before it counts as a scrape, not a bump
const SCRAPE_MIN_KMH: float = 30.0
const SCRAPE_STEP_S: Vector2 = Vector2(0.13, 0.1)
const HIT_FULL_IMPULSE: float = 12000.0  ## N*s: a hit this hard throws the full spark count
const WIND_FRACTION: float = 0.3  ## puffs trail at 30% of the car's velocity
## Rear slip angle above which a wheel leaves a skid mark (drifts always do).
@export var skid_slip_deg: float = 15.0
@export var spark_min_impulse: float = 0.0  ## the car only emits hit above spec.hit_min_impulse already
@export var headlights_on: bool = true
## Rivals: the lamps are glow pools on the road, no SpotLight3D (Headlights.lamp_pools). The player keeps its spots.
@export var lamp_pools: bool = false
@export var wet_road: bool = false  ## race_scene: the night road is wet; the nitro road pool is full only then

var car: ArcadeCar = null
var flames: NitroFlame
var smoke: TireSmoke
var sparks: Sparks
var headlights: Headlights
var skid: SkidMarks
var trail: AirTrail  ## player only: nitro air streaks off the rear corners
var flecks: RoadFlecks  ## player only: dust over the road that rushes past at speed
var _wheel_world: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var _slip_out: PackedFloat32Array = PackedFloat32Array([0.0, 0.0])
var _marks: PackedByteArray = PackedByteArray([0, 0])
var _exclude: Array[RID] = []  ## the car itself, for the road probe
var _contact_local: Vector3 = Vector3.ZERO  ## last contact point in car space (hit or touch): where a scrape throws its sparks
var _contact_valid: bool = false
var _scrape_clock: float = 0.0


func _ready() -> void:
	car = get_parent() as ArcadeCar
	if car == null:
		push_warning("CarFx must be a child of an ArcadeCar; effects disabled")
		set_process(false)
		return
	# Flame meshes take the car body's render layers, so the car-only fill light treats them like the body.
	var body_layers: int = 1
	for n: Node in car.find_children("*", "MeshInstance3D", true, false):
		body_layers = (n as MeshInstance3D).layers
		break
	flames = NitroFlame.new()
	flames.with_light = not lamp_pools or NitroFlame.diag_rival_light  # rivals (pool lamps) get no nitro light
	smoke = TireSmoke.new()
	smoke.set_puff_layers(body_layers)
	skid = SkidMarks.new()
	skid.layers = body_layers  ## the car fill light and test expect every car mesh on the body layers
	sparks = Sparks.new()
	headlights = Headlights.new()
	headlights.lamp_pools = lamp_pools
	headlights.mesh_layers = body_layers
	add_child(flames)
	flames.set_mesh_layers(body_layers)
	add_child(smoke)
	add_child(skid)
	add_child(sparks)
	_exclude.append(car.get_rid())
	if car.spec != null:  # the wheel contacts follow the car's own track and wheelbase (the default is the starter's)
		var hw: float = car.spec.track_rear * 0.5
		var z: float = car.spec.wheelbase * 0.5
		var y: float = car.spec.mount_height
		rear_wheel_offsets = PackedVector3Array([Vector3(-hw, y, z), Vector3(hw, y, z)])
	add_child(headlights)
	if not lamp_pools:  # the player: rivals keep their budget (lamp_pools is set before the CarFx enters the tree)
		trail = AirTrail.new()
		trail.car = car
		trail.corners = trail_points()
		trail.layers = body_layers  ## every mesh under the car sits on the car layers (test_race_scene fill-light check)
		add_child(trail)
		flecks = RoadFlecks.new()
		flecks.car = car
		flecks.daylight = not headlights_on
		flecks.layers = body_layers
		add_child(flecks)
	flames.set_exhaust_points(flame_points())
	flames.daylight = not headlights_on  # race_scene turns the lamps on at sunset and night only
	flames.set_wet_road(wet_road)
	flames.set_active(false)
	headlights.set_on(headlights_on)
	car.nitro_started.connect(_on_nitro_started)
	car.nitro_ended.connect(_on_nitro_ended)
	car.hit.connect(_on_hit)
	car.touch.connect(_on_touch)
	smoke.set_night(headlights_on)


## Car-space points (forward is -Z) where the nitro flames start: the tail pipe markers of the car's model. A model
## without them (the electric Kestrel GT, the Bruiser with its side pipes, the dev mule) gets two points low at its
## tail, from the spec.
func flame_points() -> PackedVector3Array:
	var out := PackedVector3Array()
	for n: Node in car.find_children(TIP_NODES, "Node3D", true, false):
		var xf: Transform3D = Transform3D.IDENTITY
		var up: Node = n
		while up != null and up != car and up is Node3D:
			xf = (up as Node3D).transform * xf
			up = up.get_parent()
		out.append(xf.origin)
	if out.is_empty():
		var sp: CarSpec = car.spec if car.spec != null else CarSpec.new()  # a CarFx that enters the tree with its car is ready first
		var y: float = sp.mount_height - sp.suspension_rest + CarVisual.STATIC_SAG_M + NO_PIPE_HEIGHT_M  # road level at rest, car space
		var z: float = sp.body_size.z * 0.5 - NO_PIPE_INSET_M
		out = PackedVector3Array([Vector3(-NO_PIPE_HALF_GAP_M, y, z), Vector3(NO_PIPE_HALF_GAP_M, y, z)])
	return out


## Car-space points at the rear corners, high on the tail, where the nitro air streaks peel off (from the spec box).
func trail_points() -> PackedVector3Array:
	var sp: CarSpec = car.spec if car.spec != null else CarSpec.new()
	var half_w: float = sp.body_size.x * 0.5 - TRAIL_INSET_M
	var y: float = sp.body_size.y * 0.5 + TRAIL_ABOVE_BOX_M  # the box is centred on the car origin; the deck sits above it
	var z: float = sp.body_size.z * 0.5 - TRAIL_INSET_M
	return PackedVector3Array([Vector3(-half_w, y, z), Vector3(half_w, y, z)])


func _exit_tree() -> void:
	if car != null and is_instance_valid(car):
		if car.nitro_started.is_connected(_on_nitro_started):
			car.nitro_started.disconnect(_on_nitro_started)
		if car.nitro_ended.is_connected(_on_nitro_ended):
			car.nitro_ended.disconnect(_on_nitro_ended)
		if car.hit.is_connected(_on_hit):
			car.hit.disconnect(_on_hit)
		if car.touch.is_connected(_on_touch):
			car.touch.disconnect(_on_touch)


func _process(delta: float) -> void:
	if car == null or not is_instance_valid(car):
		return
	var xf: Transform3D = car.global_transform
	# Nitro flame strength follows speed while the flames are on.
	flames.set_strength(clampf(car.speed_kmh / NITRO_FULL_KMH, 0.0, 1.0))
	# Tyre smoke: rear wheels only, and only while sliding. wheel_slip is grip usage (high under
	# plain acceleration), so it is not used here.
	var lateral: float = car.linear_velocity.dot(xf.basis.x)
	var wind: Vector3 = -car.linear_velocity * WIND_FRACTION
	wind.y = 0.0
	var light_mark: bool = false  ## a mark laid by braking only: fainter than a drift mark
	var braking: bool = not lamp_pools and car.input.brake >= BRAKE_MARK_MIN and car.speed_kmh >= BRAKE_MARK_KMH
	for i: int in 2:
		var idx: int = RL + i
		var amount: float = 0.0
		_marks[i] = 0
		if car.wheel_contact[idx]:
			var slip_deg: float = _rear_slip_deg(i, xf)
			if car.speed_kmh >= smoke_min_kmh:
				amount = clampf((slip_deg - smoke_slip_deg) / SMOKE_SLIP_RANGE_DEG, 0.0, 1.0)
				if car.is_drifting:
					amount = maxf(amount, DRIFT_SMOKE_MIN)
			if amount == 0.0 and car.speed_kmh < smoke_launch_max_kmh and car.input.throttle >= smoke_launch_throttle:
				amount = 0.14 if wet_road else 0.4  ## less tyre smoke on a wet launch
			var sliding: bool = car.is_drifting or slip_deg >= skid_slip_deg
			if braking and not sliding:
				amount = maxf(amount, BRAKE_SMOKE)
				light_mark = true
			_marks[i] = 1 if (sliding or braking) else 0
		_slip_out[i] = amount
		_wheel_world[i] = xf * rear_wheel_offsets[i]
	smoke.update_puffs(_wheel_world, _slip_out, xf.basis.x * signf(lateral), absf(lateral), wind, car.linear_velocity)
	skid.update(_wheel_world, _marks, delta, car.get_world_3d().direct_space_state, _exclude, BRAKE_MARK_STRENGTH if light_mark else 1.0)
	_scrape(xf, delta)


## A spark puff every SCRAPE_STEP_S while the car rides a wall guard (wall_contact_s feeds the camera and the sound too).
func _scrape(xf: Transform3D, delta: float) -> void:
	var contact_s: float = car.wall_contact_s()
	if contact_s <= 0.0:
		_contact_valid = false
		_scrape_clock = 0.0
		return
	if not _contact_valid or contact_s < SCRAPE_MIN_S or car.speed_kmh < SCRAPE_MIN_KMH:
		return
	_scrape_clock -= delta
	if _scrape_clock > 0.0:
		return
	_scrape_clock = lerpf(SCRAPE_STEP_S.x, SCRAPE_STEP_S.y, clampf(car.speed_kmh / NITRO_FULL_KMH, 0.0, 1.0))
	sparks.scrape(xf * _contact_local, car.linear_velocity)


## Lateral slip angle in degrees at rear wheel i: the velocity of that contact point, body frame.
func _rear_slip_deg(i: int, xf: Transform3D) -> float:
	var r: Vector3 = xf.basis * (rear_wheel_offsets[i] - car.center_of_mass)
	var v: Vector3 = car.linear_velocity + car.angular_velocity.cross(r)
	if v.length() < SMOKE_MIN_SPEED_MS:
		return 0.0
	var lat: float = absf(v.dot(xf.basis.x))
	var long: float = absf(v.dot(-xf.basis.z))
	return rad_to_deg(atan2(lat, long))


func _on_nitro_started() -> void:
	flames.set_active(true)
	flames.pop()
	if trail != null:
		trail.set_active(true)


func _on_nitro_ended() -> void:
	flames.set_active(false)
	if trail != null:
		trail.set_active(false)


func _on_hit(impulse: float, world_pos: Vector3) -> void:
	_remember_contact(world_pos)
	if impulse >= spark_min_impulse:
		sparks.burst(world_pos, car.linear_velocity, clampf(impulse / HIT_FULL_IMPULSE, 0.3, 1.0))


func _on_touch(_kind: StringName, _speed_ms: float, world_pos: Vector3) -> void:
	_remember_contact(world_pos)


func _remember_contact(world_pos: Vector3) -> void:
	_contact_local = car.global_transform.affine_inverse() * world_pos
	_contact_valid = true


func set_headlights(on: bool) -> void:
	headlights.set_on(on)

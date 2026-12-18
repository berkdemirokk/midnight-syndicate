class_name Sparks
extends Node3D
## Pool of one-shot bursts of stretched hot sparks with gravity. Call burst(world_pos) on impact.
## The pool is built once in _ready; a burst reuses the next emitter, so nothing is allocated per hit.

const POOL_SIZE: int = 4
const DEBRIS_AMOUNT: int = 12
const DEBRIS_LIFE_S: float = 0.8
const DEBRIS_M: float = 0.35
const DIRECTED_MIN_MS: float = 3.0  ## below this horizontal speed the carry has no direction: round burst
const DEBRIS_COLOUR: Color = Color(0.55, 0.5, 0.45, 1.0)

@export var spark_amount: int = 90  ## 60 before the 2026-12-08 feel pass
@export var lifetime: float = 0.45

var _pool: Array[GPUParticles3D] = []
var _pms: Array[ParticleProcessMaterial] = []  ## one per pooled emitter: each burst aims its own
var _debris: GPUParticles3D = null  ## small grey-brown puffs of grit and paint dust; one emitter, restarted per burst
var _debris_left: float = 0.0
var _next: int = 0
var burst_count: int = 0  ## bursts since _ready, for tests and the perf log


func _ready() -> void:
	var mat := FxUtil.billboard_material(true, Color(2.5, 1.6, 0.8, 1.0))  # HDR so the glow picks the hot core up
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED  # BILLBOARD_PARTICLES overrode align_y: sparks were upright dots, not streaks
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA  # at 200 km/h the chase camera drove through the cloud: 60 % of the screen
	mat.distance_fade_min_distance = 2.5
	mat.distance_fade_max_distance = 7.0
	var ramp: GradientTexture1D = FxUtil.ramp(PackedColorArray([Color(1.0, 1.0, 0.8, 1.0), Color(1.0, 0.5, 0.15, 1.0), Color(0.6, 0.1, 0.0, 0.0)]))
	var amount: int = maxi(1, roundi(spark_amount * Settings.get_preset().particle_amount_scale))
	for i: int in POOL_SIZE:
		var pm := ParticleProcessMaterial.new()
		pm.gravity = Vector3(0.0, -18.0, 0.0)
		pm.scale_min = 0.6
		pm.scale_max = 1.0
		pm.particle_flag_align_y = true
		pm.color_ramp = ramp
		_aim(pm, Vector3.ZERO)
		_pms.append(pm)
		var e := FxUtil.emitter(amount, lifetime, pm, mat, Vector2(0.07, 0.5))  # 0.11 x 0.85 before the 2026-12-11 near-lens fix; 0.08 x 0.6 before that
		e.one_shot = true
		e.explosiveness = 1.0  # one burst: every spark leaves at once, not spread over the lifetime
		e.local_coords = false
		add_child(e)
		_pool.append(e)
	_debris = _make_debris()
	add_child(_debris)
	set_process(false)


## carry: the car's velocity. Given, the sparks are thrown along it (up a little) in a narrow fan: along the wall the car
## rides, not in a random cloud. Zero (a car-to-car bump): the old round burst. power 0..1 scales how many sparks leave.
func burst(world_pos: Vector3, carry: Vector3 = Vector3.ZERO, power: float = 1.0) -> void:
	_throw(world_pos, carry, power)
	_debris.global_position = world_pos
	_debris.visible = true
	_debris.restart()
	_debris.emitting = true
	_debris_left = DEBRIS_LIFE_S + 0.1
	set_process(true)


## A scrape puff: sparks only (no debris), same pool. CarFx calls it every 0.1 s while the car rides a wall.
func scrape(world_pos: Vector3, carry: Vector3, power: float = 0.4) -> void:
	_throw(world_pos, carry, power)


func _throw(world_pos: Vector3, carry: Vector3, power: float) -> void:
	var slot: int = _next
	var e := _pool[slot]
	_next = (_next + 1) % POOL_SIZE
	burst_count += 1
	_aim(_pms[slot], carry)
	e.amount_ratio = clampf(power, 0.1, 1.0)
	e.global_position = world_pos
	e.restart()
	e.emitting = true


## Directed fan along the car's horizontal velocity: 0.9 of it, 0.4 up, spread 30 degrees. Speeds 3 + 0.5 v .. 7 + 0.7 v with v
## capped at 30 m/s (a car at 108 km/h: 18 to 28 m/s, so the sparks trail the car for the 0.45 s they live).
func _aim(pm: ParticleProcessMaterial, carry: Vector3) -> void:
	var flat: Vector3 = Vector3(carry.x, 0.0, carry.z)
	var v: float = flat.length()
	if v < DIRECTED_MIN_MS:
		pm.direction = Vector3.UP
		pm.spread = 80.0
		pm.initial_velocity_min = 5.0
		pm.initial_velocity_max = 13.0
		return
	pm.direction = (flat / v * 0.9 + Vector3.UP * 0.4).normalized()
	pm.spread = 30.0
	var vc: float = minf(v, 30.0)
	pm.initial_velocity_min = 3.0 + 0.5 * vc
	pm.initial_velocity_max = 7.0 + 0.7 * vc


## The debris emitter is hidden between bursts, so an idle car draws nothing for it.
func _process(delta: float) -> void:
	_debris_left -= delta
	if _debris_left <= 0.0:
		_debris.visible = false
		set_process(false)


func stop() -> void:
	for e: GPUParticles3D in _pool:
		e.emitting = false
	if _debris != null:
		_debris.emitting = false


## Debris: a dozen soft dust puffs that pop out, slow down and drop, mixed (not additive), so they read on a sunlit road.
func _make_debris() -> GPUParticles3D:
	var mat := FxUtil.billboard_material(false, DEBRIS_COLOUR)
	mat.albedo_texture = FxUtil.smoke_sprite()
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 75.0
	pm.initial_velocity_min = 1.5
	pm.initial_velocity_max = 4.5
	pm.gravity = Vector3(0.0, -5.0, 0.0)
	pm.damping_min = 2.0
	pm.damping_max = 4.0
	pm.scale_min = 0.5
	pm.scale_max = 1.1
	pm.scale_curve = _grow_curve()
	pm.color_ramp = FxUtil.ramp(PackedColorArray([Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.0)]))
	var e := FxUtil.emitter(DEBRIS_AMOUNT, DEBRIS_LIFE_S, pm, mat, Vector2(DEBRIS_M, DEBRIS_M))
	e.one_shot = true
	e.explosiveness = 0.9
	e.local_coords = false
	e.name = "Debris"
	e.visible = false
	return e


func _grow_curve() -> CurveTexture:
	var c := Curve.new()
	c.add_point(Vector2(0.0, 0.4))
	c.add_point(Vector2(1.0, 1.0))
	var t := CurveTexture.new()
	t.curve = c
	return t


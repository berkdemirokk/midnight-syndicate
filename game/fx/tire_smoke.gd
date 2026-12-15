class_name TireSmoke
extends Node3D
## Soft grey puffs from the rear wheel contacts while the car slides. CarFx decides when and how much;
## this node places puffs, trails them back with the car's wind and fades them over FADE_S.
## Lit shading (matte) plus a dim emission floor, so street lights and the car fill light show them at night.
## Puff count follows Settings particle_amount_scale.

const FADE_S: float = 2.4  ## owner reference: drift smoke trails the car as a thick cloud (was 1.6)
const PUFF_COLOR: Color = Color(0.84, 0.86, 0.92, 1.0)  ## 0.78-0.84 grey melted into the sunlit asphalt (fx_feel day 2026-12-08)
const PUFF_PEAK_ALPHA: float = 0.42  ## 0.3 until the 2026-12-15 fx2 pass: a drift showed only a faint haze (review 10, F1); area is unchanged, only the opacity
const MAX_DRIFT_MS: float = 4.0  ## sideways puff speed cap
const MAX_WIND_MS: float = 2.5  ## trail speed cap (8 before CARRY: the puffs left the frame at once)
## Puffs leave with this share of the car's velocity (CarFx passes it as carry), then DAMPING_MS2 slows them: a cloud that
## hangs at the rear wheels for about half a second, then peels off. Standing still in the world, a 120 km/h drift put
## every puff past the chase camera at once and no smoke showed in a single frame (fx_feel day and sunset 2026-12-08).
## The velocity is set explicitly, not through inherit_velocity_ratio, so it does not hang on how the engine reads the
## motion of an emitter that a script moves.
const CARRY: float = 0.85  ## 0.95 before the fx2 pass: more of the cloud stays on the road behind the car (at 120 km/h a puff leaves 5 m/s slower than the car, 1.7 m/s before)
const DAMPING_MS2: Vector2 = Vector2(3.0, 5.0)
## The plume climbs at RISE_MS and scatters sideways at SPREAD_MS whatever the car's speed: a wide, tall cloud behind the
## car from the chase camera. An up share of the direction (0.35) times a 30 m/s carry shot the puffs up at 10 m/s, out
## of the chase view, and a fixed cone angle narrowed the plume to a line at speed.
const RISE_MS: float = 0.9
const SPREAD_MS: float = 2.5
const QUAD_M: float = 1.4
## Puffs start this far above the contact point. At y = 0 the lower half of every puff sat under the asphalt: the depth test cut it
## along the road line and the smoke showed only over the dark tyre and diffuser, like frosted glass (N-10), not over the road.
const LIFT_M: float = 0.3
const SCALE_MAX: float = 1.42  ## cap 1.99 m: test_smoke_gate keeps puffs see-through and small (mobile overdraw); density comes from count and life
const MAX_PUFF_M: float = QUAD_M * SCALE_MAX  ## widest a puff can get: a drift cloud
const TRAIL_M: float = 20.0  ## culling radius around each emitter, longer than any trail
## shortcut: one emitter per rear wheel, drift and wind capped, upgrade if trails need per-wheel tuning
@export var puff_amount: int = 72  ## at particle_amount_scale 1.0; slip ratio scales it down (56 before the 2026-12-08 chase-view plume)
## Low's 0.4 left 22 puffs per wheel over 2.4 s: no cloud at all in a daylight drift (fx_feel 2026-12-08). Two emitters
## only, so smoke keeps at least this share; the size and alpha caps (test_smoke_gate) still bound the overdraw.
const MIN_AMOUNT_SCALE: float = 0.7
@export var puff_layers: int = 1  ## render layer mask of the puffs; CarFx passes the car body's mask

const BURST_PUFFS: int = 10  ## (6 before the fx2 pass) puffs per wheel on the first frame of a slide
const DAY_EMISSION: float = 0.12
const NIGHT_EMISSION: float = 0.3
const BURST_REARM_FRAMES: int = 30  ## physics frames (~0.5 s) before a wheel may burst again: no spam on flicker

var _emitters: Array[GPUParticles3D] = []
var _mat: StandardMaterial3D
var _pms: Array[ParticleProcessMaterial] = []
var _was_on: PackedByteArray = PackedByteArray([0, 0])
var _burst_frame: PackedInt32Array = PackedInt32Array([-1000000, -1000000])


func _ready() -> void:
	var mat := StandardMaterial3D.new()
	_mat = mat
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = FxUtil.smoke_sprite()
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 1.0
	mat.metallic_specular = 0.0
	## A dim self-light floor so the grey stays readable on the night road; lit shading still gives the form.
	mat.emission_enabled = true
	## Round 2 (2026-12-15): 0.4 of a neutral grey painted every puff beige-white whatever the light around it. A cool, much
	## smaller floor: in shade and at night the puff takes the colour of the light that falls on it, in the sun it stays warm.
	mat.emission = Color(0.5, 0.54, 0.62, 1.0)
	mat.emission_energy_multiplier = DAY_EMISSION
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mat.distance_fade_min_distance = 2.5  ## fully transparent inside this distance (test_smoke_gate: no smoke on the lens)
	mat.distance_fade_max_distance = 3.5  ## fully opaque beyond this distance. Was 6 m: the chase camera sits 5-6 m behind
	## the rear wheels and the trail drifts toward it, so the whole drift cloud was half faded (fx_feel day 2026-12-08)
	mat.proximity_fade_enabled = true  ## puffs melt into the road instead of being cut by it
	mat.proximity_fade_distance = 0.8  # 0.45 left a hard cut where a puff met the road or a car
	var ramp_g := Gradient.new()  ## dense at the wheel, thin and long-lived later
	ramp_g.offsets = PackedFloat32Array([0.0, 0.1, 0.45, 1.0])
	ramp_g.colors = PackedColorArray([
		Color(PUFF_COLOR.r, PUFF_COLOR.g, PUFF_COLOR.b, 0.0),
		Color(PUFF_COLOR.r, PUFF_COLOR.g, PUFF_COLOR.b, PUFF_PEAK_ALPHA),
		Color(PUFF_COLOR.r, PUFF_COLOR.g, PUFF_COLOR.b, PUFF_PEAK_ALPHA * 0.85),  # 0.45: the cloud thinned out within 1 s (0.75 before the fx2 pass)
		Color(PUFF_COLOR.r, PUFF_COLOR.g, PUFF_COLOR.b, 0.0),
	])
	var ramp_tex := GradientTexture1D.new()
	ramp_tex.gradient = ramp_g
	var grow := Curve.new()  ## puffs start small at the tyre and billow out as they fall behind
	grow.add_point(Vector2(0.0, 0.4))
	grow.add_point(Vector2(0.3, 0.8))
	grow.add_point(Vector2(1.0, 1.0))
	var grow_tex := CurveTexture.new()
	grow_tex.curve = grow
	for i: int in 2:
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0.0, 1.0, 0.0)
		pm.spread = 25.0
		pm.initial_velocity_min = 0.3
		pm.initial_velocity_max = 0.8
		pm.gravity = Vector3(0.0, 0.3, 0.0)
		pm.scale_min = 1.0
		pm.scale_max = SCALE_MAX
		pm.scale_curve = grow_tex
		pm.color_ramp = ramp_tex
		pm.angle_min = -180.0  ## every puff starts at its own rotation and keeps turning slowly
		pm.angle_max = 180.0
		pm.angular_velocity_min = -35.0
		pm.angular_velocity_max = 35.0
		pm.damping_min = DAMPING_MS2.x  ## puffs slow down and hang in the air instead of riding on with the car
		pm.damping_max = DAMPING_MS2.y
		pm.turbulence_enabled = true  ## gentle wind noise breaks the plume up
		pm.turbulence_noise_strength = 0.5
		pm.turbulence_noise_scale = 2.0
		pm.turbulence_influence_min = 0.03
		pm.turbulence_influence_max = 0.08
		var e := FxUtil.emitter(puff_amount, FADE_S, pm, mat, Vector2(QUAD_M, QUAD_M))
		e.layers = puff_layers
		## The default culling box is 8 m around the emitter, and puffs trail up to ~13 m behind it: without this they are culled.
		e.visibility_aabb = AABB(Vector3(-TRAIL_M, -TRAIL_M, -TRAIL_M), Vector3(2.0 * TRAIL_M, 2.0 * TRAIL_M, 2.0 * TRAIL_M))
		add_child(e)
		_emitters.append(e)
		_pms.append(pm)
	Settings.changed.connect(_on_settings_changed)
	_apply_settings()


func _exit_tree() -> void:
	if Settings.changed.is_connected(_on_settings_changed):
		Settings.changed.disconnect(_on_settings_changed)


func _on_settings_changed(_section: String) -> void:
	_apply_settings()


func _apply_settings() -> void:
	var scale_f: float = maxf(Settings.get_preset().particle_amount_scale, MIN_AMOUNT_SCALE)
	for e: GPUParticles3D in _emitters:
		e.amount = maxi(1, int(round(puff_amount * scale_f)))


## Night and sunset (the lamps are on): the puff's own light floor is stronger and bluer, so the plume reads on the dark road
## and takes the cold colour of the street and the car's lamps. The same material, one parameter, no new light.
func set_night(on: bool) -> void:
	if _mat != null:
		_mat.emission_energy_multiplier = NIGHT_EMISSION if on else DAY_EMISSION


func set_puff_layers(mask: int) -> void:
	puff_layers = mask
	for e: GPUParticles3D in _emitters:
		e.layers = mask


## Positions the puffs at the wheel contacts (world space) and sets their drift. Called by CarFx.
## slip[i] is the puff amount for wheel i, 0..1; a wheel with 0 emits nothing.
## lateral_dir and lateral_speed push puffs off the slide; wind (world, horizontal) is the car's trail.
## carry is the car's velocity: puffs leave with CARRY of it.
func update_puffs(world_points: PackedVector3Array, slip: PackedFloat32Array, lateral_dir: Vector3, lateral_speed: float, wind: Vector3 = Vector3.ZERO, carry: Vector3 = Vector3.ZERO) -> void:
	var drift: float = clampf(lateral_speed, 0.0, MAX_DRIFT_MS)
	var trail: Vector3 = wind.limit_length(MAX_WIND_MS)
	var vel: Vector3 = carry * CARRY + trail - lateral_dir * drift
	vel.y = 0.0
	vel += Vector3.UP * RISE_MS
	var speed: float = vel.length()
	var dir: Vector3 = vel / speed
	for i: int in mini(_emitters.size(), world_points.size()):
		var e := _emitters[i]
		var on: bool = slip[i] > 0.0
		e.global_position = world_points[i] + Vector3.UP * LIFT_M
		e.emitting = on
		e.amount_ratio = clampf(slip[i], 0.0, 1.0)
		var pm := _pms[i]
		pm.direction = dir.normalized()
		pm.spread = clampf(rad_to_deg(atan2(SPREAD_MS, speed)), 4.0, 25.0)  # the cone narrows as the carry grows: same sideways speed
		pm.initial_velocity_min = speed * 0.9 + 0.2
		pm.initial_velocity_max = speed + 0.5
		# On the first frame of a slide, puff at once: the continuous emitter needs a moment to fill.
		var frame: int = Engine.get_physics_frames()
		if on and _was_on[i] == 0 and frame - _burst_frame[i] >= BURST_REARM_FRAMES:
			_burst_frame[i] = frame
			for k: int in BURST_PUFFS:
				e.emit_particle(Transform3D(Basis.IDENTITY, world_points[i] + Vector3.UP * LIFT_M), dir.normalized() * (speed * 0.9 + 0.3),
					Color.WHITE, Color.WHITE, GPUParticles3D.EMIT_FLAG_POSITION | GPUParticles3D.EMIT_FLAG_VELOCITY)
		_was_on[i] = 1 if on else 0


func stop() -> void:
	for e: GPUParticles3D in _emitters:
		e.emitting = false

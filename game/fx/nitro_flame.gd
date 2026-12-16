class_name NitroFlame
extends Node3D
## Two short blue-white jets at the exhaust tips (shaders/nitro_flame.gdshader: white core, soft blue envelope, faint shock
## diamonds, an orange root at ignition), a pale cool wash on the road and (player only) one small OmniLight for the
## tarmac. Unshaded, so the scene does not light them. Drive with set_active(), set_strength() and pop(); is_emitting()
## reports the active state. One camera-facing strip per pipe, not particles: a particle puff read as white smoke at speed
## (see FX_AND_SHADERS.md). Until 2026-12-14 the jet was three nested 12-sided cones: their facets and rims showed as two
## folded paper spikes, white and violet, in every nitro frame.

const FLAME_SHADER: String = "res://shaders/nitro_flame.gdshader"
const LEN_MIN: float = 0.65  ## metres at ignition (0.6 before the 2026-12-08 feel pass: too small to read on a phone)
const LEN_MAX: float = 1.05  ## metres at full strength; the last third is nearly clear. 1.5 until the evening of 2026-12-14: at 200 km/h the lens and the near camera made one big white beam of it
const HALF_WIDTH_M: float = 0.17  ## of the strip; the visible envelope is about 20 cm wide, the white core 6 cm
const MOUTH_M: float = 0.15  ## half size of the round glow at the pipe (shader default)
const SEGMENTS: int = 6  ## along the strip: its side vector turns a little from the pipe to the tip
const PROFILE_SIZE: Vector2i = Vector2i(32, 64)
const POP_TIME: float = 0.3  ## ignition surge, was 0.15: the burst has to register
const POP_LEN_MUL: float = 1.35
const POP_GLOW_MUL: float = 1.4
const POP_LIGHT_MUL: float = 1.8
const POP_POOL_MUL: float = 3.5  ## the road flash: the pool flares at ignition and settles over POP_TIME
## Seen from the chase camera (5.5 m) the 1.05 m jet is two small dots: length and width grow with the camera's distance to the
## pipes, 1.0 at 3.5 m or nearer (the near and driver views stay as the owner cut them on 2026-12-14), at most CAM_MUL_MAX.
## 5.5 / 3.5 = 1.57, clamped to 1.15: full burn 1.05 -> 1.21 m long, 0.17 -> 0.20 m half width. Small on purpose until a frame
## was looked at: 1.5 m was one big white beam to the owner on 2026-12-14.
const CAM_REF_M: float = 3.5
const CAM_MUL_MAX: float = 1.15
const FULL_BURN_GLOW_MUL: float = 1.05  ## the jet is this much brighter at full strength than at ignition strength
const FLARE_MOUTH_MUL: float = 1.5  ## the round glow at the pipe mouth grows this much at ignition and settles over POP_TIME
const FLICKER_HZ: float = 23.0
const FLICKER_LEN: float = 0.05  ## length jitter from the sine; the rest of the flicker is in the shader
const PARAM_EPS: float = 0.02  ## smaller changes of a material parameter are not written (each write re-uploads the material)

@export var light_energy: float = 0.5  ## 1.0 and 4 m until the night of 2026-12-14: light and pool together were a broad white beam on the road
@export var light_range: float = 3.0
## Rivals build no light (CarFx): a moving OmniLight changes the pipeline class of every mesh it passes (HITCHES.md).
@export var with_light: bool = true
static var diag_rival_light: bool = false  ## devtools A/B: rivals keep their nitro light
## Blue wash on the road behind the tips while nitro burns: the lamp-pool shader (unshaded, additive, no light), so a
## rival's nitro reads from the chase camera without the OmniLight's pipeline cost. One quad per car.
const POOL_SHADER: String = "res://shaders/glow_pool.gdshader"
const POOL_RADIUS_M: float = 1.2  ## wet road
## Dry road (day, sunset): a big saturated blue patch read as paint on the tarmac (Lane A feel pass, sunset, 2026-12-08).
## On a dry road the pool is small and faint; full only when wet. Colour: warm orange until 2026-12-14, but two blue-white
## jets over an orange blob did not belong together and the light turned the car's own tail into a glowing lamp. Pale and
## cool now: nearly white, so it reads as light on the tarmac and not as blue paint (and never violet, owner 2026-12-07).
const POOL_RADIUS_DRY_M: float = 0.75
const DRY_POOL_MUL: float = 0.23
const DRY_LIGHT_MUL: float = 0.2  ## 0.35 turned the whole road behind the car white at sunset, where the exposure is high (2026-12-14)
const LIGHT_COLOUR: Color = Color(0.72, 0.85, 1.0)
const POOL_ROAD_Y: float = -0.44  ## road level in car space (Underglow.ROAD_Y_LOCAL)
const POOL_BACK_M: float = 0.7  ## centre behind the tips
const POOL_TINT: Color = Color(0.66, 0.82, 1.0)
@export var pool_glow: float = 0.29  ## half of 0.58 since the night of 2026-12-14; times flame_glow: the faint wash on the road keeps the strength it had at 0.35 and a flame of 1.0
@export var flame_glow: float = 0.38  ## HDR brightness of the jet; the core peaks near 2 times this (1.0 burned the whole jet to white)
## Daylight (no headlights): additive blue on a sunlit road vanished (fx_feel day 2026-12-08, the flames read as two
## blue dots). By day the jet burns this much brighter; at night the HDR glow carries it.
const DAY_GLOW_MUL: float = 1.6
var daylight: bool = false
var wet_road: bool = false  ## set with set_wet_road (CarFx: night roads are wet)

var _holders: Array[Node3D] = []
var _jets: Array[MeshInstance3D] = []
var _flame_mat: ShaderMaterial  ## shared by both jets
var _written: Dictionary[StringName, float] = {}  ## last value written per parameter of the flame and pool materials
var _light: OmniLight3D
var _light_on: bool = true  ## false: the light would hit the car body too (set_mesh_layers)
var _pool: MeshInstance3D
var _pool_mat: ShaderMaterial
var _strength: float = 0.0
var _pop_timer: float = 0.0
var _active: bool = false
var _time: float = 0.0


func _ready() -> void:
	_flame_mat = ShaderMaterial.new()
	_flame_mat.shader = load(FLAME_SHADER) as Shader
	_flame_mat.set_shader_parameter("profile", flame_profile())
	_flame_mat.set_shader_parameter("half_width_m", HALF_WIDTH_M)
	for i: int in 2:
		var holder := Node3D.new()
		# Cone axis is +Y and the tip is at +Y; rotating 90 degrees about X turns the tip to the car's rear (+Z).
		holder.rotation = Vector3(PI * 0.5, 0.0, 0.0)
		add_child(holder)
		_holders.append(holder)
		var jet := MeshInstance3D.new()
		jet.mesh = _jet_mesh(float(i))
		jet.material_override = _flame_mat
		jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(jet)
		_jets.append(jet)
	if with_light:
		_light = OmniLight3D.new()
		_light.light_color = LIGHT_COLOUR
		_light.light_energy = 0.0
		_light.omni_range = light_range
		_light.shadow_enabled = false
		add_child(_light)
	_pool_mat = ShaderMaterial.new()
	_pool_mat.shader = load(POOL_SHADER) as Shader
	_pool_mat.set_shader_parameter("tint", POOL_TINT)
	_pool_mat.set_shader_parameter("radius_m", POOL_RADIUS_M)
	var plane := PlaneMesh.new()
	plane.size = Vector2(POOL_RADIUS_M * 2.0, POOL_RADIUS_M * 2.0)
	_pool = MeshInstance3D.new()
	_pool.name = "NitroPool"
	_pool.mesh = plane
	_pool.material_override = _pool_mat
	_pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pool.position = Vector3(0.0, POOL_ROAD_Y, POOL_BACK_M)
	add_child(_pool)
	set_wet_road(wet_road)
	set_active(false)


## Car-local points of the exhaust tips. The flames start there and point back (+Z).
func set_exhaust_points(points: PackedVector3Array) -> void:
	var mid: Vector3 = Vector3.ZERO
	for i: int in mini(points.size(), _holders.size()):
		_holders[i].position = points[i]
		mid += points[i]
	if points.size() > 0:
		mid /= float(points.size())
		if _light != null:
			_light.position = mid + Vector3(0.0, 0.0, 0.5)
		_pool.position = Vector3(mid.x, POOL_ROAD_Y, mid.z + POOL_BACK_M)


func set_active(on: bool) -> void:
	_active = on
	for h: Node3D in _holders:
		h.visible = on
	if _light != null:
		_light.visible = on and _light_on
	_pool.visible = on
	if on:
		set_process(true)
	else:
		_pop_timer = 0.0
		if _light != null:
			_light.light_energy = 0.0
		set_process(false)


## Wet road: the full pool and light. Dry: a small, faint warm pool.
func set_wet_road(on: bool) -> void:
	wet_road = on
	if _pool == null:
		return
	var r: float = POOL_RADIUS_M if on else POOL_RADIUS_DRY_M
	_pool_mat.set_shader_parameter("radius_m", r)
	(_pool.mesh as PlaneMesh).size = Vector2(r * 2.0, r * 2.0)


## Render layers for the flame meshes (CarFx passes the car body's layers). The nitro light leaves those layers out: it is
## there for the tarmac, and at arm's length it burned the car's own tail, badge and plate to a glowing orange lamp.
func set_mesh_layers(mask: int) -> void:
	for mi: MeshInstance3D in _jets:
		mi.layers = mask
	_pool.layers = mask
	if _light == null:
		return
	_light_on = mask & 1 == 0  # Low keeps the body on the world's own layer: the light cannot tell them apart, the pool does the job alone
	if _light_on:
		_light.light_cull_mask = ((1 << 20) - 1) & ~(mask | CarLod.MIRROR_LAYER_BIT)
	else:
		_light.visible = false


func is_emitting() -> bool:
	return _active


## Flame length and brightness, 0..1. Grows with car speed while nitro is on.
func set_strength(v: float) -> void:
	_strength = clampf(v, 0.0, 1.0)


## Ignition surge: a short longer, brighter flame and a light flash.
func pop() -> void:
	_pop_timer = POP_TIME
	set_process(true)


func _process(delta: float) -> void:
	_time += delta
	var popping: bool = _pop_timer > 0.0
	if popping:
		_pop_timer = maxf(_pop_timer - delta, 0.0)
	if not _active and not popping:
		set_process(false)
		return
	var jitter: float = sin(_time * TAU * FLICKER_HZ) * FLICKER_LEN
	var cam_mul: float = _camera_mul()
	var length: float = lerpf(LEN_MIN, LEN_MAX, _strength) * (POP_LEN_MUL if popping else 1.0) * (1.0 + jitter) * cam_mul
	for jet: MeshInstance3D in _jets:
		jet.scale = Vector3(1.0, length, 1.0)
	var surge: float = _pop_timer / POP_TIME
	var glow: float = flame_glow * lerpf(1.0, POP_GLOW_MUL, surge) * lerpf(1.0, FULL_BURN_GLOW_MUL, _strength)
	_write(_flame_mat, &"half_width_m", HALF_WIDTH_M * cam_mul)
	_write(_flame_mat, &"mouth_m", MOUTH_M * lerpf(1.0, FLARE_MOUTH_MUL, surge) * cam_mul)
	_write(_flame_mat, &"glow", glow * (DAY_GLOW_MUL if daylight else 1.0))
	_write(_flame_mat, &"ignite", surge)
	var road: float = 1.0 if wet_road else DRY_POOL_MUL
	# not DAY_GLOW_MUL: by day that blew the pool up into a bright patch
	_write(_pool_mat, &"strength", pool_glow * maxf(_strength, 0.35) * glow * lerpf(1.0, POP_POOL_MUL, surge) * road)
	if _light != null:
		_light.light_energy = light_energy * _strength * (POP_LIGHT_MUL if popping else 1.0) * (1.0 if wet_road else DRY_LIGHT_MUL) if _active else 0.0


## 1..CAM_MUL_MAX by the distance from the viewport camera to the pipes; 1 with no camera.
func _camera_mul() -> float:
	var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null or _holders.is_empty():
		return 1.0
	return clampf(cam.global_position.distance_to(_holders[0].global_position) / CAM_REF_M, 1.0, CAM_MUL_MAX)


func _write(mat: ShaderMaterial, param: StringName, value: float) -> void:
	if _written.has(param) and absf(_written[param] - value) < PARAM_EPS and (value == 0.0) == (_written[param] == 0.0):
		return
	_written[param] = value
	mat.set_shader_parameter(param, value)


## The strip along +Y (root at y = 0, tip at y = 1) and the round glow at the pipe mouth. The shader turns both to the
## camera; the x here only gives the mesh a box. seed: the two jets of a car do not flicker in step.
func _jet_mesh(seed_value: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: int in SEGMENTS:
		var t0: float = float(k) / SEGMENTS
		var t1: float = float(k + 1) / SEGMENTS
		for c: Vector2 in [Vector2(-1.0, t0), Vector2(1.0, t0), Vector2(1.0, t1), Vector2(-1.0, t0), Vector2(1.0, t1), Vector2(-1.0, t1)]:
			_put(st, c, c.y, Vector2(0.0, seed_value))
	for c: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(1.0, 1.0), Vector2(-1.0, -1.0), Vector2(1.0, 1.0), Vector2(-1.0, 1.0)]:
		_put(st, c, 0.0, Vector2(1.0, seed_value))
	var m: ArrayMesh = st.commit()
	m.custom_aabb = AABB(Vector3(-0.3, -0.3, -0.3), Vector3(0.6, 1.6, 0.6))
	return m


func _put(st: SurfaceTool, uv: Vector2, along: float, kind: Vector2) -> void:
	st.set_uv(uv)
	st.set_uv2(kind)
	st.add_vertex(Vector3(uv.x * HALF_WIDTH_M, along, 0.0))


static var _profile: ImageTexture = null


## Cross section of the jet, shared by every car: U across, V from the pipe to the tip, R the white core, G the blue
## envelope. Half floats, so the long soft fades do not band. Every border texel is 0.
static func flame_profile() -> ImageTexture:
	if _profile == null:
		var img: Image = Image.create(PROFILE_SIZE.x, PROFILE_SIZE.y, false, Image.FORMAT_RGH)
		for y: int in PROFILE_SIZE.y:
			var t: float = float(y) / (PROFILE_SIZE.y - 1)
			for x: int in PROFILE_SIZE.x:
				var u: float = absf(2.0 * float(x) / (PROFILE_SIZE.x - 1) - 1.0)
				var core_r: float = lerpf(0.26, 0.10, t)
				var core: float = exp(-pow(u / core_r, 2.0)) * smoothstep(0.0, 0.04, t) * (1.0 - smoothstep(0.15, 0.85, t))
				var env_r: float = lerpf(0.34, 0.56, smoothstep(0.0, 0.35, t)) * lerpf(1.0, 0.6, smoothstep(0.45, 1.0, t))
				var env: float = exp(-pow(u / env_r, 2.0)) * smoothstep(0.0, 0.06, t) * pow(1.0 - t, 1.5)
				var edge: float = 1.0 - smoothstep(0.7, 1.0, u)
				img.set_pixel(x, y, Color(core * edge, env * edge, 0.0))
		_profile = ImageTexture.create_from_image(img)
	return _profile

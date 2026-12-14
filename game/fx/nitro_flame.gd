class_name NitroFlame
extends Node3D
## Two tight additive flames at the exhaust tips: a bright core cone (white-hot base, electric blue, magenta
## tip) with a wider halo, an ignition surge, a blue road pool and (player only) one small OmniLight. Unshaded, so the scene does not light
## them. Drive with set_active(), set_strength() and pop(); is_emitting() reports the active state.
## The flames are meshes, not particles: a particle puff read as white smoke at speed (see FX_AND_SHADERS.md).

const LEN_MIN: float = 0.9  ## metres at ignition (0.6 before the 2026-12-08 feel pass: too small to read on a phone)
const LEN_MAX: float = 1.5  ## metres at full strength (was 1.0)
const CORE_RADIUS: float = 0.06  ## base radius: 0.12 m wide
const HALO_RADIUS: float = 0.16
const HALO_ROOT: float = 0.4  ## the halo starts at pipe width and swells: a 32 cm root hid the number plate over centre pipes
const HALO_LEN: float = 0.8  ## the halo is shorter than the core
const RINGS: int = 4
## (radius share, alpha share) of the nested cones; the alpha shares add up to 1 on the axis, so the centre keeps its brightness
const SOFT_LAYERS: Array[Vector2] = [Vector2(1.0, 0.3), Vector2(0.7, 0.3), Vector2(0.4, 0.4)]
const ROOT_ALPHA: float = 0.2  ## the flame starts faint at the pipe: a full-bright base ring read as a flat disc (red team MISSED-4)
const ROOT_FADE_T: float = 0.15
const SIDES: int = 12
const POP_TIME: float = 0.3  ## ignition surge, was 0.15: the burst has to register
const POP_LEN_MUL: float = 1.35
const POP_GLOW_MUL: float = 1.4
const POP_LIGHT_MUL: float = 2.5
const POP_POOL_MUL: float = 3.5  ## the road flash: the pool flares at ignition and settles over POP_TIME
const FLICKER_HZ: float = 23.0
const FLICKER_LEN: float = 0.07  ## length jitter from the sine
const FLICKER_NOISE: float = 0.05  ## random jitter per frame
const WHITE: Color = Color(1.0, 1.0, 1.0)
const BLUE: Color = Color(0.04, 0.32, 1.0)  ## saturated: with HDR glow a paler blue tonemapped to white
const MAGENTA: Color = Color(1.0, 0.1, 0.9)
const HEAT: Color = Color(1.0, 0.45, 0.12)  ## heat glow at the halo root: hot metal at the pipe before the blue

@export var light_energy: float = 3.0
@export var light_range: float = 4.0
## Rivals build no light (CarFx): a moving OmniLight changes the pipeline class of every mesh it passes (HITCHES.md).
@export var with_light: bool = true
static var diag_rival_light: bool = false  ## devtools A/B: rivals keep their nitro light
## Blue wash on the road behind the tips while nitro burns: the lamp-pool shader (unshaded, additive, no light), so a
## rival's nitro reads from the chase camera without the OmniLight's pipeline cost. One quad per car.
const POOL_SHADER: String = "res://shaders/glow_pool.gdshader"
const POOL_RADIUS_M: float = 1.6  ## wet road
## Dry road (day, sunset): a big saturated blue patch read as paint on the tarmac (Lane A feel pass, sunset, 2026-12-08).
## The pool and light are warm orange like the flame's heat root, and on a dry road small and faint; full only when wet.
const POOL_RADIUS_DRY_M: float = 0.9
const DRY_POOL_MUL: float = 0.25
const DRY_LIGHT_MUL: float = 0.4
const LIGHT_COLOUR: Color = Color(1.0, 0.6, 0.3)  ## was blue (0.3, 0.55, 1.0)
const POOL_ROAD_Y: float = -0.44  ## road level in car space (Underglow.ROAD_Y_LOCAL)
const POOL_BACK_M: float = 0.9  ## centre behind the tips
const POOL_TINT: Color = Color(1.0, 0.5, 0.18)  ## was blue (0.25, 0.45, 1.0)
@export var pool_glow: float = 0.66
@export var core_glow: float = 0.9  ## HDR brightness of the core; above 1.0 it blooms (3.5 washed the whole flame to white, 1.7 still did)
@export var halo_glow: float = 0.5
## Daylight (no headlights): additive blue on a sunlit road vanished (fx_feel day 2026-12-08, the flames read as two
## blue dots). By day the core and halo burn this much brighter; at night the HDR glow carries them as before.
const DAY_GLOW_MUL: float = 1.75  ## Preserve colour where the two additive cones overlap.
var daylight: bool = false
var wet_road: bool = false  ## set with set_wet_road (CarFx: night roads are wet)

var _holders: Array[Node3D] = []
var _cores: Array[MeshInstance3D] = []
var _halos: Array[MeshInstance3D] = []
var _core_mat: StandardMaterial3D
var _halo_mat: StandardMaterial3D
var _light: OmniLight3D
var _pool: MeshInstance3D
var _pool_mat: ShaderMaterial
var _strength: float = 0.0
var _pop_timer: float = 0.0
var _active: bool = false
var _time: float = 0.0


func _ready() -> void:
	_core_mat = _flame_material()
	_halo_mat = _flame_material()
	var core_mesh: ArrayMesh = _cone_mesh(CORE_RADIUS, true)
	var halo_mesh: ArrayMesh = _cone_mesh(HALO_RADIUS, false)
	for i: int in 2:
		var holder := Node3D.new()
		# Cone axis is +Y and the tip is at +Y; rotating 90 degrees about X turns the tip to the car's rear (+Z).
		holder.rotation = Vector3(PI * 0.5, 0.0, 0.0)
		add_child(holder)
		_holders.append(holder)
		var halo := _flame_mesh(halo_mesh, _halo_mat)
		holder.add_child(halo)
		_halos.append(halo)
		var core := _flame_mesh(core_mesh, _core_mat)
		holder.add_child(core)
		_cores.append(core)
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
		_light.visible = on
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


## Render layers for the flame meshes (CarFx passes the car body's layers).
func set_mesh_layers(mask: int) -> void:
	for mi: MeshInstance3D in _cores:
		mi.layers = mask
	for mi: MeshInstance3D in _halos:
		mi.layers = mask
	_pool.layers = mask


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
	var jitter: float = sin(_time * TAU * FLICKER_HZ) * FLICKER_LEN + randf_range(-FLICKER_NOISE, FLICKER_NOISE)
	var length: float = lerpf(LEN_MIN, LEN_MAX, _strength) * (POP_LEN_MUL if popping else 1.0) * (1.0 + jitter)
	var width: float = 1.0 + 0.5 * jitter
	for i: int in _cores.size():
		_cores[i].scale = Vector3(width, length, width)
		_halos[i].scale = Vector3(width, length * HALO_LEN, width)
	var glow: float = (POP_GLOW_MUL if popping else 1.0) * (1.0 + jitter) * (DAY_GLOW_MUL if daylight else 1.0)
	_core_mat.albedo_color = Color(core_glow, core_glow, core_glow) * glow
	_halo_mat.albedo_color = Color(halo_glow, halo_glow, halo_glow) * glow
	var flash: float = lerpf(1.0, POP_POOL_MUL, _pop_timer / POP_TIME) if popping else 1.0
	var road: float = 1.0 if wet_road else DRY_POOL_MUL
	# not DAY_GLOW_MUL: by day that blew the pool up into a bright patch
	_pool_mat.set_shader_parameter("strength", pool_glow * maxf(_strength, 0.35) * (glow / (DAY_GLOW_MUL if daylight else 1.0)) * flash * road)
	if _light != null:
		_light.light_energy = light_energy * _strength * (POP_LIGHT_MUL if popping else 1.0) * (1.0 if wet_road else DRY_LIGHT_MUL) if _active else 0.0


func _flame_mesh(mesh: ArrayMesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Unshaded, additive, two-sided, no depth write: the flame is never lit or sorted against the car.
func _flame_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	return m


## Open cone along +Y, base radius `radius` at y = 0, tip at y = 1. Colour and alpha are per vertex. Three nested cones
## in one surface: the outer one is faint, so the silhouette steps up to full brightness instead of ending in one hard edge.
func _cone_mesh(radius: float, core: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer: Vector2 in SOFT_LAYERS:
		for s: int in SIDES:
			var a0: float = TAU * float(s) / float(SIDES)
			var a1: float = TAU * float(s + 1) / float(SIDES)
			for r: int in RINGS:
				var t0: float = float(r) / float(RINGS)
				var t1: float = float(r + 1) / float(RINGS)
				_put(st, radius * layer.x, t0, a0, core, layer.y)
				_put(st, radius * layer.x, t0, a1, core, layer.y)
				_put(st, radius * layer.x, t1, a1, core, layer.y)
				_put(st, radius * layer.x, t0, a0, core, layer.y)
				_put(st, radius * layer.x, t1, a1, core, layer.y)
				_put(st, radius * layer.x, t1, a0, core, layer.y)
	return st.commit()


func _put(st: SurfaceTool, radius: float, t: float, angle: float, core: bool, alpha_mul: float) -> void:
	var rr: float = radius * (1.0 - t) * (HALO_ROOT if t == 0.0 and not core else 1.0)
	var c: Color = _ramp(t, core)
	c.a *= alpha_mul * (ROOT_ALPHA + (1.0 - ROOT_ALPHA) * smoothstep(0.0, ROOT_FADE_T, t))
	st.set_color(c)
	st.add_vertex(Vector3(cos(angle) * rr, t, sin(angle) * rr))


## Along the flame (t = 0 at the exhaust, 1 at the tip): core is white-hot, then electric blue, then magenta.
func _ramp(t: float, core: bool) -> Color:
	var rgb: Color = WHITE.lerp(BLUE, smoothstep(0.0, 0.09, t)) if core else HEAT.lerp(BLUE, smoothstep(0.0, 0.3, t))  # white-hot core root, orange heat on the halo root
	rgb = rgb.lerp(MAGENTA, smoothstep(0.35, 0.9, t))
	var a: float = pow(1.0 - t, 0.9) if core else 0.6 * pow(1.0 - t, 1.5)
	return Color(rgb.r, rgb.g, rgb.b, a)

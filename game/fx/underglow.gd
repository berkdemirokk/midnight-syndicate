class_name Underglow
extends Node3D
## Coloured light pool under a car: an additive quad on the road (glow_pool.gdshader) and, when player_light is on
## (the player's car only), one short-range OmniLight that tints the body and the tarmac beside it.
## Shown at night and sunset only: pass the race's TimeOfDay id to apply_time_of_day().

const SHADER_PATH: String = "res://shaders/glow_pool.gdshader"
const DEFAULT_COLOR: Color = Color(0.62, 0.22, 0.95)  ## violet-magenta, the 5beffe7b car identity. The road wash came from the light (kept at 0.15), not the pool
const SUNSET_COLOR: Color = Color(0.56, 0.4, 0.78)  ## muted violet of the final pass: the saturated pool washed the city sunset purple
const RADIUS_M: float = 2.4  ## was 2.7: the night pool spread a purple sheet across the lane (Bogaz night 2026-12-07)
const ROAD_Y_LOCAL: float = -0.44  ## the car origin is 0.47 m above the road (CAR_RESET_HEIGHT_M); the pool sits 3 cm above it
const LIGHT_RANGE_M: float = 2.0  ## was 3.0 (4.5 before): at 3 m it reached up through the Strike's engine-cover louvres (violet slats, 2026-12-08)
const LIGHT_Y_LOCAL: float = -0.38  ## 9 cm over the road (was -0.2): it grazes the sills and the tarmac, not the deck above
const LIGHT_FALLOFF: float = 2.0  ## steeper than the default 1: full at the sills, near zero at the deck 1.6 m up and back
const LIGHT_ENERGY: float = 0.15  ## was 1.2: A/B city sunset (final pass) showed the purple road wash is this light plus the pool
## Night only: the 5beffe7b (2026-11-29) pool and light, the neon pool on the wet road (golden pairs 2026-12-03).
## Sunset keeps the muted colour, pool 0.35 and light 0.15 of the final pass.
## Owner rejected the full night pool on 2026-12-07 ("Hayır, düzelt"): violet and pink smears on the wet road in
## front of the car read as fake. Night now keeps the faint sunset accent, so the road reflects the street's own lights.
## At 0.35 a magenta pool still showed under the rival beside the player (mmtest3 2026-12-07): night pool 0.15.
const NIGHT_STRENGTH: float = 0.15
const NIGHT_LIGHT: float = 0.15
const SUNSET_STRENGTH: float = 0.35
const SHOW_TODS: PackedStringArray = ["night", "sunset"]

@export var color: Color = DEFAULT_COLOR:
	set(v):
		color = v
		_apply_color()
@export_range(0.0, 2.0, 0.01) var strength: float = 1.0:  ## 0.35 (0e4b854e) hid the pool; 1.0 is a tight pool under the sills, 5beffe7b had 1.3 plus a 1.2 light
	set(v):
		strength = v
		if _mat != null:
			_mat.set_shader_parameter("strength", strength)
@export var player_light: bool = false:
	set(v):
		player_light = v
		_apply_visibility()

var _pool: MeshInstance3D = null
var _mat: ShaderMaterial = null
var _light: OmniLight3D = null
var _tod_on: bool = true


func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = load(SHADER_PATH) as Shader
	var plane := PlaneMesh.new()
	plane.size = Vector2(RADIUS_M * 2.0, RADIUS_M * 2.0)
	_pool = MeshInstance3D.new()
	_pool.name = "Pool"
	_pool.mesh = plane
	_pool.material_override = _mat
	_pool.position = Vector3(0.0, ROAD_Y_LOCAL, 0.0)
	_pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_pool)
	_light = OmniLight3D.new()
	_light.name = "Light"
	_light.position = Vector3(0.0, LIGHT_Y_LOCAL, 0.0)
	_light.omni_range = LIGHT_RANGE_M
	_light.omni_attenuation = LIGHT_FALLOFF
	_light.light_energy = LIGHT_ENERGY
	_light.shadow_enabled = false
	_light.light_cull_mask = ((1 << 20) - 1) & ~WheelSpray.SPRAY_LAYER  ## the spray is not lit by this light
	add_child(_light)
	_mat.set_shader_parameter("strength", strength)
	_mat.set_shader_parameter("radius_m", RADIUS_M)
	_apply_color()
	_apply_visibility()


## Night and sunset only. Other ids (day) hide the pool and the light.
func apply_time_of_day(tod_id: String) -> void:
	_tod_on = SHOW_TODS.has(tod_id)
	var night: bool = tod_id == "night"
	strength = (NIGHT_STRENGTH if player_light else NIGHT_STRENGTH * 0.4) if night else SUNSET_STRENGTH  # rivals: a bright pool under the black sill showed the MSAA steps of the body edge
	if color == DEFAULT_COLOR or color == SUNSET_COLOR:  # the player's violet only; rivals keep their grid-slot colour
		color = DEFAULT_COLOR if night else SUNSET_COLOR
	if _light != null:
		_light.light_energy = NIGHT_LIGHT if night else LIGHT_ENERGY
	_apply_visibility()


func is_showing() -> bool:
	return _pool != null and _pool.visible


func _apply_color() -> void:
	if _mat == null:
		return
	_mat.set_shader_parameter("tint", color)
	_light.light_color = color


func _apply_visibility() -> void:
	if _pool == null:
		return
	_pool.visible = _tod_on
	_light.visible = _tod_on and player_light

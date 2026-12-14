class_name RoadFlecks
extends MultiMeshInstance3D
## Grit, dry leaves and small puffs of dust that hang over the asphalt and rush past the chase camera at speed (2026-12-14: 80 and
## 170 km/h looked the same). World-space: the shader wraps COUNT small cards round the player's car, so they stand still
## and the car drives through them; each is stretched by what the eye smears in SHUTTER_S, which is why they are dust
## and not speed lines. Player only, one draw, no light, no texture, nothing built per frame.

const COUNT: int = 220
const WAKE: int = 40  ## and this many puffs of dust in the wake of the rear tyres: dust by day, grey spray off the damp road at sunset and night
const BOX_M: float = 26.0  ## side of the square of road around the car they live in
const FROM_KMH: float = 92.0
const FULL_KMH: float = 168.0  ## (190 in the afternoon of 2026-12-14) most of a race is driven at 130 to 180
const SHUTTER_S: float = 0.007  ## (0.004 before) 33 cm at 170 km/h
const NITRO_GAIN: float = 1.5  ## denser and longer while the player's nitro burns
const DAY: Color = Color(0.74, 0.67, 0.56)
const NIGHT: Color = Color(0.36, 0.35, 0.34)  ## sunset and night. Unshaded, so the colour carries the dark itself
const WAKE_DAY: Color = Color(0.7, 0.66, 0.6)
const WAKE_NIGHT: Color = Color(0.54, 0.55, 0.57)
const WRITE_STEP: float = 0.02  ## the material is written only when the amount moved this much
const SHADER: String = "res://shaders/road_flecks.gdshader"

var car: ArcadeCar = null
var daylight: bool = true
var _mat: ShaderMaterial = ShaderMaterial.new()
var _written: float = -1.0


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	mm.instance_count = COUNT + WAKE
	for i: int in COUNT + WAKE:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
	multimesh = mm
	_mat.shader = load(SHADER) as Shader
	_mat.set_shader_parameter("box_m", BOX_M)
	_mat.set_shader_parameter("wake_from", COUNT)
	_mat.set_shader_parameter("tint", DAY if daylight else NIGHT)
	_mat.set_shader_parameter("wake_tint", WAKE_DAY if daylight else WAKE_NIGHT)
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-BOX_M * 0.5, -3.0, -BOX_M * 0.5), Vector3(BOX_M, 6.0, BOX_M))  # the shader moves the cards
	visible = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		visible = false  # the wake runs on shader TIME, which a pause does not stop; _process shows it again


func _process(_delta: float) -> void:
	if car == null or not is_instance_valid(car):
		return
	var a: float = 0.0 if Settings.reduced_motion == "off" or Settings.camera_style == "steady" else amount_for(car.speed_kmh)
	visible = a > 0.0
	if visible and car.nitro_active:
		a *= NITRO_GAIN
	if visible and absf(a - _written) > WRITE_STEP:
		_written = a
		_mat.set_shader_parameter("amount", a)
		_mat.set_shader_parameter("smear_m", car.speed_kmh / 3.6 * SHUTTER_S * maxf(a, 1.0))


## 0..1: none at town speed, all of them at FULL_KMH.
static func amount_for(kmh: float) -> float:
	return smoothstep(FROM_KMH, FULL_KMH, kmh)

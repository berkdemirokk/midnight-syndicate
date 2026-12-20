class_name Headlights
extends Node3D
## Two forward SpotLight3D with a soft cone and short range. No shadows by default.
## lamp_pools (rivals): no lights at all, one additive glow_pool quad on the road ahead of the car instead.

const POOL_SHADER_PATH: String = "res://shaders/glow_pool.gdshader"
const POOL_AHEAD_M: float = 3.0  ## pool centre in front of the car origin (-Z)
const POOL_RADIUS_M: float = 2.6
const POOL_ROAD_Y_M: float = -0.44  ## same road level as Underglow (the car origin is 0.47 m above the road)
const POOL_STRENGTH: float = 0.4
const POOL_COLOR: Color = Color(1.0, 0.95, 0.82)
## The player's beam on the road at night: the spot alone lit no visible patch ahead of the car (L-N4). One soft quad, the
## rivals' shader, long and faint, so it never reads as the white disc of the old beam. [centre ahead m, half width m, length : width, strength, depth pull m]
## Drawn 2.2 m toward the eye (about 0.3 m over the road ahead): the crown of the road cut the quad with a hard diagonal edge.
const BEAM: Array[float] = [11.5, 4.2, 1.55, 0.16, 2.2]
## Final production (2026-12-14): on the damp Bogaz road the merged spot at 80 over a 40 degree cone lit a huge white disc
## in the low chase view. A track may now carry its own beam in its hour row (TimeOfDay.TRACK_HOURS "headlights": energy as
## a share of the stock beam, range_m, cone_deg, edge = spot_angle_attenuation, color). A track without an entry (the Bogaz beam left the Maslak road black, so
## Maslak has its own now), the garage and the tests keep the stock beam below.

@export var lamp_pools: bool = false
@export var energy: float = 40.0
@export var range_m: float = 22.0
@export var cone_deg: float = 32.0
@export var cast_shadows: bool = false
@export var lamp_points: PackedVector3Array = PackedVector3Array([Vector3(-0.55, 0.45, -2.1), Vector3(0.55, 0.45, -2.1)])
## One centred spot instead of two (docs/design/HITCHES.md): the Mobile renderer builds a pipeline per spot count (0, 1, 2)
## on every mesh the beam touches, so one spot drops the "2 spots" classes. Same total energy, a wider cone covers both lanes.
@export var merged: bool = true
static var diag_two_spots: bool = false  ## devtools A/B: the old two-spot rig
const MERGED_POINT: Vector3 = Vector3(0.0, 0.45, -2.1)
## Glare at the lamp itself by hour (the LampGlow head halo's gain, CarVisual reads lens_gain): against a street the low sun
## still lights, a lamp glares far less than in the dark. An hour without an entry (night, no race) is 1.
const LENS_GAIN: Dictionary = {"sunset": 0.45}
const MERGED_CONE_MUL: float = 1.25

var _lights: Array[SpotLight3D] = []
var _pool: MeshInstance3D = null
var _hour: String = ""  ## the race's hour, "" outside a race
var mesh_layers: int = 1  ## render layers of the pool quad; CarFx passes the car body's layers (car fill light rule)
var lens_gain: float = 1.0  ## LENS_GAIN of this race's hour, set in _ready


func _ready() -> void:
	var look: Dictionary = _track_look()
	var gain: float = float(look.get("energy", 1.0))
	var colour: Color = look.get("color", POOL_COLOR)
	if lamp_pools:
		_build_pool(gain, colour)
		set_on(false)
		return
	var one: bool = merged and not diag_two_spots
	var points: PackedVector3Array = PackedVector3Array([MERGED_POINT]) if one else lamp_points
	for p: Vector3 in points:
		var s := SpotLight3D.new()
		s.light_color = colour
		s.light_energy = energy * float(lamp_points.size()) / float(points.size()) * gain
		s.spot_range = float(look.get("range_m", range_m))
		s.spot_angle = float(look.get("cone_deg", cone_deg)) * (MERGED_CONE_MUL if one else 1.0)
		if look.has("edge"):
			s.spot_angle_attenuation = float(look["edge"])
		s.spot_attenuation = 1.6
		s.shadow_enabled = cast_shadows
		s.position = p
		s.rotation_degrees = Vector3(-8.0, 0.0, 0.0)  # faces -Z, the car forward, tilted down onto the road
		add_child(s)
		_lights.append(s)
	if _hour == "night":
		_build_pool(gain, colour)
		_pool.name = "BeamPool"
		_pool.position.z = -BEAM[0]
		_pool.scale = Vector3(BEAM[1], 1.0, BEAM[1] * BEAM[2]) / Vector3(POOL_RADIUS_M, 1.0, POOL_RADIUS_M)
		(_pool.material_override as ShaderMaterial).set_shader_parameter("strength", BEAM[3] * float(look.get("pool", 1.0)))  # a track may ask for a stronger road pool (Bogaz: the dark quay road)
		(_pool.material_override as ShaderMaterial).set_shader_parameter("depth_pull_m", BEAM[4])
	set_on(false)


func set_on(on: bool) -> void:
	for s: SpotLight3D in _lights:
		s.visible = on
	if _pool != null:
		_pool.visible = on


## The beam this track asks for at this hour, {} = the stock beam: outside a race (tests, the garage) and on every track
## without a "headlights" entry. The race holds the plain hour preset (RaceScene.tod), so the row is read by track path.
func _track_look() -> Dictionary:
	var n: Node = get_parent()
	while n != null:
		var t: Variant = n.get("tod")
		var cfg: Variant = n.get("config_used")
		if t is TimeOfDay and cfg is Object:
			_hour = (t as TimeOfDay).id
			lens_gain = float(LENS_GAIN.get((t as TimeOfDay).id, 1.0))
			return TimeOfDay.track_headlights(String((cfg as Object).get("track_scene")), (t as TimeOfDay).id)
		n = n.get_parent()
	return {}


func _build_pool(gain: float = 1.0, colour: Color = POOL_COLOR) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load(POOL_SHADER_PATH) as Shader
	mat.set_shader_parameter("tint", colour)
	mat.set_shader_parameter("strength", POOL_STRENGTH * gain)
	mat.set_shader_parameter("radius_m", POOL_RADIUS_M)
	var plane := PlaneMesh.new()
	plane.size = Vector2(POOL_RADIUS_M * 2.0, POOL_RADIUS_M * 2.0)
	_pool = MeshInstance3D.new()
	_pool.name = "LampPool"
	_pool.mesh = plane
	_pool.material_override = mat
	_pool.position = Vector3(0.0, POOL_ROAD_Y_M, -POOL_AHEAD_M)
	if lamp_pools:
		_pool.scale = Vector3(0.75, 1.0, 1.2)  # narrow the rival beam across lanes and stretch it along the road
	_pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pool.layers = mesh_layers
	add_child(_pool)

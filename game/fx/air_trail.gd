class_name AirTrail
extends MeshInstance3D
## Nitro air streaks (owner, 2026-12-08: a strong, readable burst, no screen effects): two thin ribbons of torn air
## that peel off the car's rear corners and hang in the world behind it while the nitro burns, fading over FADE_S once
## it stops. World-space points sampled every SAMPLE_S; one ImmediateMesh, one draw; built per frame only while showing.

const SAMPLES: int = 12
const SAMPLE_S: float = 0.025  ## 12 x 25 ms: 0.3 s of history, drawn up to MAX_LEN_M
const WIDTH_M: float = 0.06  ## half width at the car; soft: alpha is 0 at both long edges
const FADE_S: float = 0.35
const COLOUR: Color = Color(0.86, 0.93, 1.0)
const ALPHA: float = 0.32  ## 0.25 until the fx2 pass (a brighter short streak, 0.6 was far too much): 0.6 read as two grey planks painted on the road (red team CAR-07)
const ROOT_RAMP: float = 0.2  ## share of the length over which alpha rises from 0 at the car
const MIN_SPEED_MS: float = 8.0
## an 18 m ribbon ran past the chase camera and filled the lower frame with white slabs (fx_feel day 2026-12-08):
## the streak stops this far behind its corner, and fades out within NEAR_FADE_M of the lens
const MAX_LEN_M: float = 3.0
const NEAR_FADE_M: Vector2 = Vector2(1.5, 4.0)

var car: ArcadeCar = null
var corners: PackedVector3Array = PackedVector3Array()  ## car-space emit points, set by CarFx
var _hist: Array[PackedVector3Array] = []
var _clock: float = 0.0
var _active: bool = false
var _fade: float = 0.0  ## 1 while active, falls to 0 after
var _im: ImmediateMesh
var _mat: StandardMaterial3D


func _ready() -> void:
	_im = ImmediateMesh.new()
	mesh = _im
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# mixed, not additive: an additive ribbon vanished against the day sky and a sunlit road (fx_feel 2026-12-08)
	_mat.vertex_color_use_as_albedo = true
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	_mat.distance_fade_min_distance = NEAR_FADE_M.x
	_mat.distance_fade_max_distance = NEAR_FADE_M.y
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true  # the points are world space
	global_transform = Transform3D.IDENTITY
	extra_cull_margin = 40.0  # the mesh is rebuilt in world space each frame; its AABB lags a frame
	visible = false
	set_process(false)


func set_active(on: bool) -> void:
	if on and not _active:
		_hist.clear()
		_clock = 0.0
	_active = on
	if on:
		_fade = 1.0
		visible = true
		set_process(true)


func is_showing() -> bool:
	return visible


func _process(delta: float) -> void:
	if car == null or not is_instance_valid(car) or corners.is_empty():
		return
	if not _active:
		_fade = maxf(_fade - delta / FADE_S, 0.0)
		if _fade <= 0.0:
			visible = false
			_im.clear_surfaces()
			set_process(false)
			return
	_clock += delta
	if _active and _clock >= SAMPLE_S:
		_clock = 0.0
		var xf: Transform3D = car.global_transform
		var pts := PackedVector3Array()
		for c: Vector3 in corners:
			pts.append(xf * c)
		_hist.push_front(pts)
		if _hist.size() > SAMPLES:
			_hist.pop_back()
	_build(car.linear_velocity.length() >= MIN_SPEED_MS)


func _build(moving: bool) -> void:
	_im.clear_surfaces()
	if _hist.size() < 2 or not moving and _active:
		return
	var cam: Camera3D = get_viewport().get_camera_3d()
	var eye: Vector3 = cam.global_position if cam != null else Vector3.ZERO
	var open: bool = false  # the surface opens at the first quad: a car held still while moving (stuck recovery) has only zero-length segments, and an empty surface is an engine error
	for s: int in corners.size():
		var run: float = 0.0
		for k: int in _hist.size() - 1:
			var a: Vector3 = _hist[k][s]
			var b: Vector3 = _hist[k + 1][s]
			var seg: float = a.distance_to(b)
			if seg < 0.001:
				continue
			if run + seg > MAX_LEN_M:
				b = a.lerp(b, (MAX_LEN_M - run) / seg)
				seg = MAX_LEN_M - run
			var side: Vector3 = (b - a).cross(eye - a).normalized()
			var t0: float = run / MAX_LEN_M
			run += seg
			var t1: float = run / MAX_LEN_M
			var w0: float = WIDTH_M * (1.0 - t0 * 0.6)
			var w1: float = WIDTH_M * (1.0 - t1 * 0.6)
			var c0 := Color(COLOUR.r, COLOUR.g, COLOUR.b, ALPHA * _fade * _profile(t0))
			var c1 := Color(COLOUR.r, COLOUR.g, COLOUR.b, ALPHA * _fade * _profile(t1))
			if not open:
				_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
				open = true
			# two quads per segment: alpha 0 on both long edges, c0/c1 on the centre line
			var e0 := Color(c0.r, c0.g, c0.b, 0.0)
			var e1 := Color(c1.r, c1.g, c1.b, 0.0)
			_quad(a - side * w0, a, b, b - side * w1, e0, c0, c1, e1)
			_quad(a, a + side * w0, b + side * w1, b, c0, e0, e1, c1)
			if run >= MAX_LEN_M - 0.001:
				break
	if open:
		_im.surface_end()


## 0 at the car, up to 1 at ROOT_RAMP of the length, back to 0 at the end
static func _profile(t: float) -> float:
	return smoothstep(0.0, ROOT_RAMP, t) * (1.0 - t)


func _quad(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, c0: Color, c1: Color, c2: Color, c3: Color) -> void:
	for v: Array in [[p0, c0], [p1, c1], [p2, c2], [p0, c0], [p2, c2], [p3, c3]]:
		_im.surface_set_color(v[1])
		_im.surface_add_vertex(v[0])

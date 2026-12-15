class_name Cockpit
extends Node
## What the driver's-seat view needs from the car it sits in (ChaseCamera view "driver"): the dark window tint goes, and the
## steering wheel, a loose part inside the merged cabin meshes, gets its own node and turns with the front wheels.
## race_scene attaches one to the player's car. Outside that view the car draws exactly the meshes it always had.

const NODE_NAME: String = "Cockpit"
const WHEEL_REACH_M: float = 0.275  ## loose parts lying wholly within this of CarSpec.steer_wheel turn with it: rim, spokes, hub
const RIM_MIN_M: float = 0.28  ## a part at least this wide is the rim: it gives the centre and the tilt
const PARTS: PackedStringArray = ["interior", "trim", "exhaust"]  ## cabin meshes that can hold a wheel (the classics have it in trim and chrome)
const WHEEL_LOCK_RAD: float = 2.4  ## steering-wheel angle at full steering input, either way (about 137 degrees): the hands lead, the front wheels follow at the car's own pace (a quarter second behind)
const WHEEL_CURVE: float = 0.6  ## below 1: the gentle corrections of a fast bend still turn the wheel visibly (0.1 of the input is a quarter of the lock)
const WHEEL_FOLLOW_HZ: float = 60.0  ## 95 % of a step inside 50 ms (three frames at 60 fps)
const SCREEN_DARK: Color = Color(0.02, 0.03, 0.05)  ## dash screens are modelled as blank white cards on some cars: switched-off glass instead
const GAUGE_SIZE: Vector2 = Vector2(0.19, 0.07)  ## the live display above the wheel rim: a 14-segment rev bar with a shift light, and the gear small under it (the speed is the HUD's)
const GAUGE_SEEN_RAD: float = 0.3  ## (0.18 before 2026-12-15: a sliver nobody could read) the display is this wide in the view (radians), about a fifth of the phone's width
const GAUGE_RISE_RAD: float = 0.012  ## the display's lower edge stands this far (view angle) over the rim's top
const REV_SEGMENTS: int = 14
const REV_BAR_M: Vector2 = Vector2(0.176, 0.026)  ## the segment row, in display units (it was a 4.5 mm line)
const GAUGE_OFF_M: float = 0.015  ## its distance from the dash behind it
const GAUGE_HZ: float = 15.0
const GAUGE_INK: Color = Color(0.86, 0.95, 1.0)
const GAUGE_GEAR: Color = Color(0.72, 1.0, 0.2)
const GAUGE_RED: Color = Color(1.0, 0.22, 0.16)
const GAUGE_BEZEL_M: float = 0.011  ## the frame round the display
const DARK_PARTS: PackedStringArray = ["interior", "trim"]  ## cabin meshes drawn as dark trim while the driver view is on
const TRIM_DARKEN: Color = Color(0.3, 0.3, 0.32)  ## multiplies the cabin's own colours: charcoal, not the grey-blue of the lit upholstery
const TRIM_EDGE_LIGHT: float = 0.5  ## soft street light along the edges of the trim
const TRIM_FLOOR: Color = Color(0.1, 0.104, 0.118)  ## emission floor of the dark trim: black plastic (the bonnet vent, the dash) still has a grey in it, not a hole
const CARBON_FLOOR: Color = Color(0.13, 0.135, 0.15)  ## the carbon of the bonnet vent: a flat 4/255 black block at TRIM_FLOOR, a dark weave with a sheen at this
const TRIM_ROUGH: float = 0.5  ## satin, so the street light and the sky slide across the flat black parts
const WHEEL_FLOOR: Color = Color(0.11, 0.115, 0.13)  ## the steering wheel is lifted well above the dash round it: the rim reads as a rim
const WHEEL_LIGHT: float = 0.9  ## its rim light, on the upper edge
const FRAME_SHADER: String = """
shader_type spatial;
render_mode unshaded;
uniform vec2 half_size;
void fragment() {
	// Rounded case with a brushed outer lip and a shadowed recess around the glass.
	vec2 p = (UV - 0.5) * 2.0 * half_size;
	vec2 q = abs(p) - half_size + 0.010;
	float edge = 0.010 - length(max(q, vec2(0.0))) - min(max(q.x, q.y), 0.0);
	if (edge < 0.0) { discard; }
	float light = 1.0 - UV.y;
	float lip = smoothstep(0.0, 0.001, edge) * (1.0 - smoothstep(0.001, 0.003, edge));
	float level = 0.024 + 0.045 * light + lip * (0.12 + 0.22 * light);
	ALBEDO = vec3(0.84, 0.9, 1.0) * level * (1.0 - 0.75 * smoothstep(0.007, 0.010, edge));
}
"""
const REV_SHADER: String = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
// A row of rev segments (blue, amber, red) that fill with the engine and a shift lamp at the end that blinks at the limit.
uniform float rpm = 0.0;
uniform float segments = 14.0;
void fragment() {
	float bar_end = 0.865;
	vec3 col;
	float lit;
	if (UV.y < 0.06 || UV.y > 0.94) {
		discard;
	}
	if (UV.x < bar_end) {
		float u = UV.x / bar_end * segments;
		float f = fract(u);
		if (f < 0.1 || f > 0.9) {
			discard;
		}
		float k = (floor(u) + 0.5) / segments;
		col = k < 0.6 ? vec3(0.3, 0.76, 1.0) : (k < 0.8 ? vec3(1.0, 0.7, 0.1) : vec3(1.0, 0.2, 0.12));
		lit = floor(u) < floor(rpm * segments + 0.5) ? 1.0 : 0.0;
	} else if (UV.x > 0.9) {
		col = vec3(1.0, 0.25, 0.1);
		lit = rpm > 0.93 && fract(TIME * 8.0) < 0.5 ? 1.0 : 0.0;
	} else {
		discard;
	}
	ALBEDO = col * (lit > 0.5 ? 1.0 : 0.09);
}
"""
const INSIDE_SHADER: String = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
// Body shell faces that look into the cabin (pillars, door inners and tops, headliner edge) drawn as dark trim; every other fragment is dropped.
uniform mat4 to_car;
uniform vec3 centre;
uniform vec3 limit;  // x: lowest y, y: most forward z, z: half width (car space)
uniform sampler2D grain : hint_default_white, repeat_enable, filter_linear_mipmap;
varying vec3 pc;
varying vec3 nc;
void vertex() {
	pc = (to_car * vec4(VERTEX, 1.0)).xyz;
	nc = normalize((to_car * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 ng = normalize(cross(dFdx(pc), dFdy(pc)));  // the face's own normal (the vertex normals are smoothed round the pillars), turned toward the driver
	if (dot(ng, centre - pc) < 0.0) {
		ng = -ng;
	}
	bool zone = pc.y > limit.x && pc.z > limit.y && abs(pc.x) < limit.z;
	bool wall = nc.y < 0.55 && dot(nc, normalize(centre - pc)) > 0.3;  // looks across the cabin
	bool under = ng.y < -0.25;  // seen from below: only the inside of the shell can be
	bool sill = pc.y < centre.y - 0.02 && pc.z > centre.z - 0.55 && ng.y >= 0.8;  // the door tops, level with the dash
	bool inside = zone && (wall || under || sill);
	if (!inside) {
		discard;
	}
	float g = texture(grain, pc.xz * 6.0 + pc.yy * 3.0).r;
	ALBEDO = vec3(0.075, 0.078, 0.085) * (0.75 + 0.5 * g);
	EMISSION = vec3(0.07, 0.072, 0.082);
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	RIM = 0.12;
	RIM_TINT = 0.4;
	ALPHA = 1.0;
}
"""

var _car: ArcadeCar = null
var _to_lod: Transform3D = Transform3D.IDENTITY  ## car space -> LOD0 space with the body at rest
var _lod0: Node3D = null
var _glass: MeshInstance3D = null
var _pivot: Node3D = null  ## the turning wheel, in LOD0 space; null when the cabin has no wheel of its own
var _axis: Vector3 = Vector3.BACK  ## out of the wheel toward the driver, LOD0 space
var _centre: Vector3 = Vector3.ZERO
var _swap: Array[Dictionary] = []  ## {mi, whole, rest}: the cabin mesh as imported and the one without the wheel
var _dark: Array[Dictionary] = []  ## {mi, surface, was, dark}: cabin surfaces and the dark trim they wear in the driver view
var _inside_mi: MeshInstance3D = null
var _inside: ShaderMaterial = null
var _gauge: Node3D = null
var _gear: Label3D = null
var _rev_mat: ShaderMaterial = null
var _gear_shown: int = -1
var _gauge_t: float = 0.0
var _turn: float = 0.0
var _on: bool = false


## Call once, after the car is in the tree (the car's own materials are set by then).
static func attach(car: ArcadeCar) -> Cockpit:
	var c := Cockpit.new()
	c.name = NODE_NAME
	car.add_child(c)
	c._build(car)
	return c


static func of(car: Node) -> Cockpit:
	return car.get_node_or_null(NODE_NAME) as Cockpit if is_instance_valid(car) else null


func is_active() -> bool:
	return _on


## The car as its body is drawn now: the car's transform plus the lean and dive of the sprung body.
func body_xf(car_xf: Transform3D) -> Transform3D:
	return _lod0.get_global_transform_interpolated() * _to_lod if is_instance_valid(_lod0) else car_xf


func has_wheel() -> bool:
	return _pivot != null


## Driver's-seat view on or off.
func set_active(on: bool) -> void:
	if on == _on:
		return
	_on = on
	if is_instance_valid(_glass):
		_glass.visible = not on
	for s: Dictionary in _swap:
		(s["mi"] as MeshInstance3D).mesh = s["rest"] if on else s["whole"]
	if _pivot != null:
		_pivot.visible = on
	if _gauge != null:
		_gauge.visible = on
	for d: Dictionary in _dark:
		(d["mi"] as MeshInstance3D).set_surface_override_material(d["surface"], d["dark"] if on else d["was"])
	if is_instance_valid(_inside_mi):
		_inside_mi.material_overlay = _inside if on else null
	set_process(on)


func _build(car: ArcadeCar) -> void:
	_car = car
	process_mode = Node.PROCESS_MODE_ALWAYS  # a replay or photo camera that takes over during a pause must not film a car without windows
	set_process(false)
	for n: Node in car.find_children("LOD0", "Node3D", true, false):
		_lod0 = n as Node3D
		break
	if _lod0 == null:
		return
	_to_lod = _lod0.global_transform.affine_inverse() * car.global_transform
	_glass = _lod0.find_child("glass", true, false) as MeshInstance3D
	if car.spec != null and car.spec.driver_eye != Vector3.ZERO:
		_build_dark_trim(ChaseCamera.driver_eye(car.spec))
	if car.spec == null or car.spec.steer_wheel == Vector3.ZERO:
		return
	var at: Vector3 = _to_lod * car.spec.steer_wheel
	var found: Array[Dictionary] = []
	for part: String in PARTS:
		var mi: MeshInstance3D = _lod0.find_child(part, true, false) as MeshInstance3D
		if mi == null or not (mi.mesh is ArrayMesh):
			continue
		var cut: Dictionary = split_near(mi.mesh as ArrayMesh, mi.transform.affine_inverse() * at, WHEEL_REACH_M, part == "interior")
		if not cut.is_empty():
			cut["mi"] = mi
			found.append(cut)
		if part == "interior" and not cut.is_empty() and (cut["rim"] as AABB).size.x >= RIM_MIN_M:
			break  # the wheel is here: no need to search the big trim mesh
	var rim: Dictionary = {}
	for cut: Dictionary in found:
		if (cut["rim"] as AABB).size.x >= RIM_MIN_M and (rim.is_empty() or (cut["rim"] as AABB).size.x > (rim["rim"] as AABB).size.x):
			rim = cut
	if rim.is_empty():
		return
	var rim_mi: MeshInstance3D = rim["mi"] as MeshInstance3D
	_centre = rim_mi.transform * (rim["rim"] as AABB).get_center()
	_axis = (rim_mi.transform.basis * (rim["normal"] as Vector3)).normalized()
	if _axis.dot(_to_lod.basis.z) < 0.0:  # the driver sits behind the wheel, toward +Z of the car
		_axis = -_axis
	_pivot = Node3D.new()
	_pivot.name = "SteerWheel"
	_pivot.visible = false
	_lod0.add_child(_pivot)
	for cut: Dictionary in found:
		var src: MeshInstance3D = cut["mi"] as MeshInstance3D
		_swap.append({"mi": src, "whole": src.mesh, "rest": cut["rest"]})
		var part := MeshInstance3D.new()
		part.mesh = cut["near"]
		part.transform = src.transform
		part.layers = src.layers
		part.lod_bias = src.lod_bias
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s: int in src.mesh.get_surface_count():
			part.set_surface_override_material(s, src.get_active_material(s))
			for d: Dictionary in _dark.duplicate():  # the wheel wears the dark trim of the cabin it was cut from, lifted so it reads against the dash
				if d["mi"] == src and d["surface"] == s:
					var lit: StandardMaterial3D = (d["dark"] as StandardMaterial3D).duplicate() as StandardMaterial3D
					lit.emission = WHEEL_FLOOR
					lit.rim = WHEEL_LIGHT
					lit.rim_tint = 0.1
					_dark.append({"mi": part, "surface": s, "was": src.get_active_material(s), "dark": lit})
		_pivot.add_child(part)
	_pose(0.0)
	if rim_mi.name == &"interior":  # the classics (wheel in trim and chrome) keep their round dials
		_build_gauge(_wheel_reach())


## The cabin as a dark car interior at night: the upholstery and trim surfaces are darkened copies, the inside faces of the
## body shell (a pillar is paint seen from behind) get a charcoal overlay. Both only while the driver view is on.
func _build_dark_trim(eye: Vector3) -> void:
	for part: String in DARK_PARTS:
		var mi: MeshInstance3D = _lod0.find_child(part, true, false) as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for i: int in mi.mesh.get_surface_count():
			var src: StandardMaterial3D = mi.get_active_material(i) as StandardMaterial3D
			if src == null or src.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				continue
			var m: StandardMaterial3D = src.duplicate() as StandardMaterial3D
			m.albedo_color = m.albedo_color * TRIM_DARKEN
			m.rim_enabled = true
			m.rim = TRIM_EDGE_LIGHT
			m.rim_tint = 0.3
			m.roughness = TRIM_ROUGH
			m.emission_enabled = true
			m.emission = Color(0.18, 0.185, 0.21) if part == "trim" else TRIM_FLOOR
			if src.resource_name.contains("Carbon"):
				m.emission = CARBON_FLOOR
				m.roughness = 0.3
			_dark.append({"mi": mi, "surface": i, "was": mi.get_surface_override_material(i), "dark": m})
	var body: MeshInstance3D = _lod0.find_child("body", true, false) as MeshInstance3D
	if body == null:
		return
	_inside_mi = body
	_inside = ShaderMaterial.new()
	_inside.shader = Shader.new()
	_inside.shader.code = INSIDE_SHADER
	_inside.set_shader_parameter("to_car", Projection(_to_lod.affine_inverse() * (_lod0.global_transform.affine_inverse() * body.global_transform)))
	_inside.set_shader_parameter("centre", Vector3(0.0, eye.y, eye.z))
	_inside.set_shader_parameter("limit", Vector3(eye.y - 0.3, eye.z - 1.9, 1.05))
	_inside.set_shader_parameter("grain", load("res://assets/vehicles/shared/car_grain_normal.png"))


## The furthest any vertex of the turning wheel is from its axis: how high a rim, spoke or hub can reach at any steering angle.
func _wheel_reach() -> float:
	var far_sq: float = 0.0
	for node: Node in _pivot.get_children():
		var mi := node as MeshInstance3D
		if mi == null:
			continue
		for s: int in mi.mesh.get_surface_count():
			var arrays: Array = mi.mesh.surface_get_arrays(s)
			var pts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]  # the cut keeps every vertex of the cabin mesh: only the indexed ones are the wheel's
			for t: int in range(0, idx.size(), 3):
				if idx[t] == idx[t + 1] and idx[t + 1] == idx[t + 2]:  # _add()'s [0,0,0] placeholder of an empty surface, not geometry
					continue
				for i: int in [idx[t], idx[t + 1], idx[t + 2]]:
					var v: Vector3 = mi.transform * pts[i] - _centre
					far_sq = maxf(far_sq, (v - _axis * v.dot(_axis)).length_squared())
	return sqrt(far_sq)


## A live display on the dash behind the wheel: over the rim's top (the wheel never covers it) and under the cowl line, as high
## as the dash lets it stand without the display hanging in the windscreen.
func _build_gauge(rim_r: float) -> void:
	var eye: Vector3 = _to_lod * ChaseCamera.driver_eye(_car.spec)
	var up: Vector3 = _axis.cross(Vector3.RIGHT if _axis.z > 0.0 else Vector3.LEFT)
	var faces: PackedVector3Array = _faces_ahead(minf(eye.x, _centre.x) - 0.02, maxf(eye.x, _centre.x) + 0.02)
	var to_wheel: Vector3 = (_centre - eye).normalized()
	var half_view: float = 0.5 * GAUGE_SEEN_RAD * GAUGE_SIZE.y / GAUGE_SIZE.x
	var want: float = (_centre + up * rim_r - eye).normalized().angle_to(to_wheel) + half_view + GAUGE_RISE_RAD  ## view angle over the wheel centre where the display's middle stands
	var dir := Vector3.ZERO
	var reach: float = 0.0  ## the dash behind the display, along the highest look that still meets it
	var top_a: float = 0.0
	var h: float = rim_r
	while h < rim_r + 0.5:
		var over: Vector3 = _centre + up * h
		var look: Vector3 = (over - eye).normalized()
		var far: float = eye.distance_to(over) + 0.45
		var d: float = _first_hit(faces, eye, look, far)
		var a: float = look.angle_to(to_wheel)
		if d < far:
			reach = d
			top_a = a
		if reach > 0.0 and (a >= want or (d >= far and a - top_a > half_view)):  # high enough, or already floating half its height over the dash
			dir = look
			break
		h += 0.006
	if dir == Vector3.ZERO or reach <= 0.0:
		return
	for edge: float in [-0.55, 0.55]:  # a sloping dash comes nearer toward the lower edge: clear it there too
		reach = minf(reach, _first_hit(faces, eye, dir.rotated(Vector3.RIGHT, edge * GAUGE_SIZE.y / reach), reach))
	_gauge = Node3D.new()
	_gauge.name = "Gauge"
	_gauge.visible = false
	_lod0.add_child(_gauge)
	# Leave a little projection clearance for the spokes at full lock.
	var at: Vector3 = eye + dir * (reach - GAUGE_OFF_M) + Vector3.UP * (reach * 0.006)
	var seen: float = (reach - GAUGE_OFF_M) * GAUGE_SEEN_RAD  # one picture size on every car: a display nearer the eye is a smaller one
	_gauge.transform = Transform3D(Basis.looking_at(dir, Vector3.UP).scaled(Vector3.ONE * clampf(seen / (GAUGE_SIZE.x + 2.0 * GAUGE_BEZEL_M), 0.5, 1.8)), at)
	var mount := MeshInstance3D.new()
	mount.name = "DashMount"
	var block := BoxMesh.new()
	block.size = Vector3(0.092, 0.065, 0.09)
	mount.rotation.x = -0.14
	mount.mesh = block
	mount.lod_bias = (_swap[0]["mi"] as MeshInstance3D).lod_bias
	mount.position = Vector3(0.0, -0.078, -0.026)
	mount.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = Color(0.18, 0.19, 0.21)
	rubber.roughness = TRIM_ROUGH
	rubber.emission_enabled = true
	rubber.emission = TRIM_FLOOR
	mount.material_override = rubber
	_gauge.add_child(mount)
	var size := GAUGE_SIZE + Vector2.ONE * (2.0 * GAUGE_BEZEL_M)
	var bezel := _quad(size, Color.WHITE)
	var frame := ShaderMaterial.new()
	frame.shader = Shader.new()
	frame.shader.code = FRAME_SHADER
	frame.set_shader_parameter("half_size", size * 0.5)
	bezel.material_override = frame
	bezel.position.z = -0.002
	_gauge.add_child(bezel)
	_gauge.add_child(_quad(GAUGE_SIZE, Color(0.004, 0.012, 0.02)))
	var rev := _quad(REV_BAR_M, Color.WHITE)  # one quad: the segments are drawn by its shader
	_rev_mat = ShaderMaterial.new()
	_rev_mat.shader = Shader.new()
	_rev_mat.shader.code = REV_SHADER
	_rev_mat.set_shader_parameter("segments", float(REV_SEGMENTS))
	rev.material_override = _rev_mat
	rev.position = Vector3(0.0, GAUGE_SIZE.y * 0.5 - REV_BAR_M.y * 0.5 - 0.009, 0.002)
	_gauge.add_child(rev)
	_gear = _digits(0.022, HORIZONTAL_ALIGNMENT_CENTER)
	_gear.position = Vector3(0.0, -GAUGE_SIZE.y * 0.5 + 0.017, 0.002)
	_gear.modulate = GAUGE_GEAR
	_read_gauge()


func _quad(size: Vector2, colour: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = colour
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.lod_bias = (_swap[0]["mi"] as MeshInstance3D).lod_bias
	return mi


func _digits(height_m: float, align: HorizontalAlignment) -> Label3D:
	var l := Label3D.new()
	l.font = MSTheme.font("digits")
	l.font_size = 64
	l.outline_size = 0
	l.pixel_size = height_m / 46.0  # cap height of the default font at 64 px
	l.horizontal_alignment = align
	l.modulate = GAUGE_INK
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gauge.add_child(l)
	return l


func _read_gauge() -> void:
	if _car.gear != _gear_shown:
		_gear_shown = _car.gear
		_gear.text = str(_gear_shown)
	_gear.modulate = GAUGE_RED if _car.rpm_norm > 0.9 else GAUGE_GEAR
	_rev_mat.set_shader_parameter("rpm", clampf(_car.rpm_norm, 0.0, 1.0))


## Faces of the cabin (without the wheel) that cross a thin upright slice, LOD0 space.
func _faces_ahead(x0: float, x1: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for part: String in PARTS:
		var mi: MeshInstance3D = _lod0.find_child(part, true, false) as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var mesh: Mesh = mi.mesh
		for s: Dictionary in _swap:
			if s["mi"] == mi:
				mesh = s["rest"]
		var f: PackedVector3Array = mi.transform * mesh.get_faces()
		for i: int in range(0, f.size(), 3):
			if minf(f[i].x, minf(f[i + 1].x, f[i + 2].x)) < x1 and maxf(f[i].x, maxf(f[i + 1].x, f[i + 2].x)) > x0:
				out.append_array([f[i], f[i + 1], f[i + 2]])
	return out


## Distance along dir to the nearest of the faces, or `far` when none is nearer.
static func _first_hit(faces: PackedVector3Array, from: Vector3, dir: Vector3, far: float) -> float:
	var best: float = far
	for i: int in range(0, faces.size(), 3):
		var hit: Variant = Geometry3D.ray_intersects_triangle(from, dir, faces[i], faces[i + 1], faces[i + 2])
		if hit != null:
			best = minf(best, from.distance_to(hit as Vector3))
	return best


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d() as ChaseCamera
	if cam == null or not cam.in_driver_seat():
		set_active(false)
		return
	if not is_instance_valid(_car) or _pivot == null:
		return
	# Positive steer is a right turn: clockwise for the driver, a negative turn about the axis that points at him.
	var hands: float = clampf(_car.input.steer, -1.0, 1.0)
	var goal: float = -signf(hands) * pow(absf(hands), WHEEL_CURVE) * WHEEL_LOCK_RAD
	_turn = lerpf(_turn, goal, 1.0 - exp(-WHEEL_FOLLOW_HZ * delta))
	_pose(_turn)
	_gauge_t += delta
	if _gauge != null and _gauge_t >= 1.0 / GAUGE_HZ:
		_gauge_t = 0.0
		_read_gauge()


func _pose(angle: float) -> void:
	var b := Basis(_axis, angle)
	_pivot.transform = Transform3D(b, _centre - b * _centre)


## Cuts the loose parts of a mesh that lie wholly within reach of a point (mesh space). {} when there are none, else
## {near, rest: ArrayMesh with the same surfaces, rim: box of the widest part, normal: the direction it is thinnest in}.
## dark_screens: bright colourless faces and blue-glow cards (blank displays) come back switched off.
static func split_near(mesh: ArrayMesh, at: Vector3, reach: float, dark_screens: bool = false) -> Dictionary:
	if not mesh.get_aabb().grow(reach).has_point(at):
		return {}
	var near := ArrayMesh.new()
	var rest := ArrayMesh.new()
	var rim := AABB()
	var rim_pts := PackedVector3Array()
	for s: int in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(s)
		var pts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		if dark_screens and arrays[Mesh.ARRAY_COLOR] != null:
			var ink: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			for i: int in ink.size():
				if (ink[i].v > 0.45 and ink[i].s < 0.03) or (ink[i].b > 0.09 and ink[i].b > ink[i].r * 2.0 and ink[i].b > ink[i].g * 1.4):  # a blank white card, or a screen modelled as a blue glow
					ink[i] = SCREEN_DARK
			arrays[Mesh.ARRAY_COLOR] = ink
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		if index.is_empty():
			index = PackedInt32Array(range(pts.size()))
		# Same place, same point: hard edges split the vertices of one part.
		var ids: Dictionary = {}
		var parent := PackedInt32Array()
		var far := PackedByteArray()  # 1: the part this point belongs to reaches outside
		var of := PackedInt32Array()  # vertex -> point, -1 outside the reach
		of.resize(pts.size())
		for i: int in pts.size():
			of[i] = -1
			if pts[i].distance_squared_to(at) <= reach * reach:
				var key := Vector3i((pts[i] * 5000.0).round())
				if not ids.has(key):
					ids[key] = parent.size()
					parent.append(parent.size())
					far.append(0)
				of[i] = ids[key]
		var t: int = 0
		while t < index.size():
			var a: int = of[index[t]]
			var b: int = of[index[t + 1]]
			var c: int = of[index[t + 2]]
			t += 3
			if a < 0 or b < 0 or c < 0:
				for p: int in [a, b, c]:
					if p >= 0:
						far[p] = 1
				continue
			parent[_root(parent, b)] = _root(parent, a)
			parent[_root(parent, c)] = _root(parent, a)
		for p: int in parent.size():
			if far[p] == 1:
				far[_root(parent, p)] = 1
		var in_near := PackedInt32Array()
		var in_rest := PackedInt32Array()
		var boxes: Dictionary = {}
		t = 0
		while t < index.size():
			var r: int = of[index[t]]
			if r >= 0:
				r = _root(parent, r)
			var out: bool = r < 0 or far[r] == 1
			for q: int in 3:
				(in_rest if out else in_near).append(index[t + q])
				if not out:
					boxes[r] = (boxes[r] as AABB).expand(pts[index[t + q]]) if boxes.has(r) else AABB(pts[index[t + q]], Vector3.ZERO)
			t += 3
		for r: int in boxes:
			if (boxes[r] as AABB).size.x > rim.size.x:
				rim = boxes[r]
				rim_pts.clear()
				for i: int in pts.size():
					if of[i] >= 0 and _root(parent, of[i]) == r:
						rim_pts.append(pts[i])
		_add(near, arrays, in_near, mesh.surface_get_material(s))
		_add(rest, arrays, in_rest, mesh.surface_get_material(s))
	if rim.size == Vector3.ZERO:
		return {}
	return {"near": near, "rest": rest, "rim": rim, "normal": _thin_axis(rim_pts)}


static func _root(parent: PackedInt32Array, i: int) -> int:
	while parent[i] != i:
		i = parent[i]
	return i


## One surface per source surface, so the surface materials keep their numbers (an empty one gets a point triangle).
static func _add(out: ArrayMesh, arrays: Array, index: PackedInt32Array, material: Material) -> void:
	var a: Array = arrays.duplicate()
	a[Mesh.ARRAY_INDEX] = index if not index.is_empty() else PackedInt32Array([0, 0, 0])
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	out.surface_set_material(out.get_surface_count() - 1, material)


## A steering wheel is symmetric left to right, so its tilt is a line in the (y, z) plane: the normal to that line.
static func _thin_axis(pts: PackedVector3Array) -> Vector3:
	var m := Vector3.ZERO
	for p: Vector3 in pts:
		m += p
	m /= maxf(pts.size(), 1.0)
	var yy: float = 0.0
	var zz: float = 0.0
	var yz: float = 0.0
	for p: Vector3 in pts:
		yy += (p.y - m.y) * (p.y - m.y)
		zz += (p.z - m.z) * (p.z - m.z)
		yz += (p.y - m.y) * (p.z - m.z)
	var t: float = 0.5 * atan2(2.0 * yz, yy - zz)
	return Vector3(0.0, -sin(t), cos(t))

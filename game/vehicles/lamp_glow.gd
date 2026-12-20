class_name LampGlow
extends MeshInstance3D
## Night lamps of one car in one draw (lamp_glow.gdshader): a hot lens halo at each head lamp, a red halo at each tail
## lamp, and for the player the two head lamp beams in the air. Built from the model's lights_front / lights_rear
## meshes, so each car's halos sit on its own lamps. CarVisual creates it and drives the gains.

const SHADER_PATH: String = "res://vehicles/lamp_glow.gdshader"
const FRONT_COLOUR: Color = Color(1.0, 0.93, 0.80)
const REAR_COLOUR: Color = Color(1.0, 0.03, 0.015)  ## deep red: at 0.10 green the halo over a lit lamp tonemapped to orange
const BEAM_COLOUR: Color = Color(0.20, 0.19, 0.16)  ## dim: a beam in clean night air, not fog
const BEAM_LENGTH_M: float = 11.0
const BEAM_R0_M: float = 0.10
const BEAM_R1_M: float = 1.9
const BEAM_DROP_DEG: float = 4.0
const BEAM_SEGMENTS: int = 14
const SIDE_MIN_M: float = 0.15  ## lamp vertices this close to the centre line count for neither side
## Rear: a light bar across the whole width is one mesh with the lamps, so a plain average sat on bare bodywork (red team
## MISSED-2, 0.52 m from the middle, lamps at 0.70-0.82 m). Only points beyond this share of the outermost one count.
const OUTER_SHARE: float = 0.8

var _mat: ShaderMaterial
var _fwd: Vector3 = Vector3.FORWARD
var _gains: Vector3 = Vector3(-1.0, -1.0, -1.0)  ## last set_gains (front, rear, beam); -1 = never written


## Lamp centres per side in car space. The rear row also anchors the wet-road reflections.
static func lamp_centres(mi: MeshInstance3D, to_car: Transform3D, front: bool) -> PackedVector3Array:
	var out := PackedVector3Array()
	if mi == null or mi.mesh == null:
		return out
	var faces: PackedVector3Array = to_car * mi.mesh.get_faces()
	for side: float in [-1.0, 1.0]:
		if front:
			# An LED strip across the nose can sit 44 cm ahead of the lens at the
			# wing. Keep all three coordinates on one real lamp vertex. Cassira
			# also shares this mesh with lights behind the cabin.
			var samples := PackedVector3Array()
			var total := Vector3.ZERO
			for p: Vector3 in faces:
				if p.x * side >= SIDE_MIN_M and p.z < 0.0:
					samples.append(p)
					total += p
			if not samples.is_empty():
				var mean := total / float(samples.size())
				var anchor := samples[0]
				var best := anchor.distance_squared_to(mean)
				for p: Vector3 in samples:
					var dist := p.distance_squared_to(mean)
					if dist < best:
						anchor = p
						best = dist
				out.append(anchor)
			continue
		var sum := Vector3.ZERO
		var n: int = 0
		var reach: float = 0.0
		for p: Vector3 in faces:
			reach = maxf(reach, p.x * side)
		var edge: float = -INF
		for q: Vector3 in faces:
			if q.x * side < maxf(SIDE_MIN_M, reach * OUTER_SHARE):
				continue
			sum += q
			n += 1
			edge = maxf(edge, q.z)
		if n > 0:
			var c: Vector3 = sum / float(n)
			out.append(Vector3(c.x, c.y, edge))
	return out


## heads, tails: lamp centres in this node's space. beams: the player's beams in the air. forward: the car's forward
## (car -Z) in this node's space; a model may sit turned 180 degrees under its car.
func build(heads: PackedVector3Array, tails: PackedVector3Array, beams: bool, forward: Vector3 = Vector3.FORWARD) -> void:
	_fwd = forward.normalized()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector3 in heads:
		_quad(st, p, _fwd, FRONT_COLOUR, 0.0)
	for p: Vector3 in tails:
		_quad(st, p, -_fwd, REAR_COLOUR, 1.0)
	if beams:
		for p: Vector3 in heads:
			_cone(st, p)
	mesh = st.commit()
	_mat = ShaderMaterial.new()
	_gains = Vector3(-1.0, -1.0, -1.0)
	_mat.shader = load(SHADER_PATH) as Shader
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# the halos are drawn off their vertices (camera-facing), so the box must cover the beams and the halo size
	custom_aabb = AABB(Vector3(-3.0, -2.0, -BEAM_LENGTH_M - 4.0), Vector3(6.0, 5.0, 2.0 * BEAM_LENGTH_M + 8.0))  # either way round
	set_gains(0.0, 0.0, 0.0)


func set_gains(front: float, rear: float, beam: float) -> void:
	if _mat == null:
		return
	var g: Vector3 = Vector3(front, rear, beam)
	if g == _gains:  # called every frame per car: an unchanged write still re-uploads the material
		return
	_gains = g
	_mat.set_shader_parameter("front_gain", front)
	_mat.set_shader_parameter("rear_gain", rear)
	_mat.set_shader_parameter("beam_gain", beam)
	visible = front > 0.0 or rear > 0.0 or beam > 0.0


func _quad(st: SurfaceTool, centre: Vector3, facing: Vector3, colour: Color, kind: float) -> void:
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		st.set_color(colour)
		st.set_normal(facing)
		st.set_uv(Vector2(kind, 0.0))
		st.set_uv2(c)
		st.add_vertex(centre)


func _cone(st: SurfaceTool, apex: Vector3) -> void:
	var side: Vector3 = _fwd.cross(Vector3.UP).normalized()
	var dir: Vector3 = _fwd.rotated(side, -deg_to_rad(BEAM_DROP_DEG))
	var up: Vector3 = side.cross(dir).normalized()
	for i: int in BEAM_SEGMENTS:
		var a0: float = TAU * float(i) / BEAM_SEGMENTS
		var a1: float = TAU * float(i + 1) / BEAM_SEGMENTS
		var r0 := [side * cos(a0) + up * sin(a0), side * cos(a1) + up * sin(a1)]
		var near0: Vector3 = apex + (r0[0] as Vector3) * BEAM_R0_M
		var near1: Vector3 = apex + (r0[1] as Vector3) * BEAM_R0_M
		var far0: Vector3 = apex + dir * BEAM_LENGTH_M + (r0[0] as Vector3) * BEAM_R1_M
		var far1: Vector3 = apex + dir * BEAM_LENGTH_M + (r0[1] as Vector3) * BEAM_R1_M
		for v: Array in [[near0, r0[0], 0.0], [far0, r0[0], 1.0], [far1, r0[1], 1.0],
				[near0, r0[0], 0.0], [far1, r0[1], 1.0], [near1, r0[1], 0.0]]:
			st.set_color(BEAM_COLOUR)
			st.set_normal(v[1] as Vector3)
			st.set_uv(Vector2(2.0, float(v[2])))
			st.set_uv2(Vector2.ZERO)
			st.add_vertex(v[0] as Vector3)

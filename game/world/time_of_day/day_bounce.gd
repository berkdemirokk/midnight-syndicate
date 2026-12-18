class_name DayBounce
extends Node3D
## Day-only fake occlusion and bounce, no bake. Dark gradient strips on the ground at the foot of every first-row
## frontage that faces the road, and along both kerbs, plus one warm shadowless fill light. The Mobile renderer has no
## ambient occlusion or GI, so without this the shaded walls read as an even sky blue. Two MultiMesh draw calls and one
## light, all built once. Night and sunset never build it (TimeOfDay.apply_shadow_casters calls build for DAY only).

const SHADER: Shader = preload("res://shaders/day_ground_shade.gdshader")
const FRONT_W: float = 1.4  ## m: width of the strip at a frontage
const KERB_W: float = 1.0  ## m: width of the strip along a kerb
const KERB_STEP: float = 4.0  ## m between kerb strips
const SAMPLE_M: float = 8.0  ## m between track samples used for the nearest-road lookup
const FRONT_MAX_M: float = 24.0  ## a frontage farther than this from the road gets no strip
const PIECE_M: float = 4.0  ## a frontage strip is laid in pieces of about this length
const LIFT: float = 0.03  ## m above the ground (the road at a kerb, the house's foot at a frontage), against z-fighting
const FILL_COLOUR: Color = Color(1.0, 0.86, 0.68)  ## sunlit stone
const FILL_ENERGY: float = 0.5
const FRONT_STRENGTH: float = 0.7
const KERB_STRENGTH: float = 0.3

var fronts: Array = []  ## frontage strips [start, outward, along, length], for tests (a headless MultiMesh hands no transforms back)


## Builds the node under root (CityBuilder's Geometry node, a child of the track). sun_dir is the direction toward the sun.
static func build(root: Node, track: Track, sun_dir: Vector3) -> DayBounce:
	var node := DayBounce.new()
	node.name = "DayBounce"
	root.add_child(node)
	var samples: PackedVector3Array = _samples(track)
	if samples.size() < 2:
		return node
	var first: Node = root.get_node_or_null("FirstRow")
	if first != null:
		node._frontages(first, samples, track)
	node._kerbs(track)
	node._fill(sun_dir)
	return node


## Pure: a strip at a frontage belongs where the road lies in the outward direction (dot > 0.3).
static func faces_road(outward: Vector3, to_road: Vector3) -> bool:
	if to_road.length_squared() < 0.0001:
		return false
	return outward.dot(to_road.normalized()) > 0.3


## Pure: gradient alpha of a strip at u (0 at the wall or kerb, 1 at the outer edge).
static func shade_alpha(u: float, strength: float) -> float:
	return strength * pow(1.0 - clampf(u, 0.0, 1.0), 2.0)


static func _samples(track: Track) -> PackedVector3Array:
	var out: PackedVector3Array = PackedVector3Array()
	var n: int = int(track.length / SAMPLE_M)
	for i: int in range(n + 1):
		out.append(track.get_point_at(float(i) * SAMPLE_M))
	return out


## Unit quad on the ground, UV.x across the strip (0 at the wall), UV.y along it.
static func _quad() -> ArrayMesh:
	var v: PackedVector3Array = PackedVector3Array([Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(1, 0, 1)])
	var uv: PackedVector2Array = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)])
	var idx: PackedInt32Array = PackedInt32Array([0, 2, 1, 1, 2, 3])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## One MultiMesh (one draw call) of strips: origin at the wall or kerb, x axis = outward * width, z axis = along * length.
func _strips(list: Array, width: float, strength: float, name_: String) -> void:
	if list.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _quad()
	mm.instance_count = list.size()
	for i: int in range(list.size()):
		var s: Array = list[i]  # [origin, outward, along, length]
		var outward: Vector3 = s[1]
		var along: Vector3 = s[2]
		var b := Basis(outward * width, Vector3.UP, along * float(s[3]))
		mm.set_instance_transform(i, Transform3D(b, s[0]))
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("strength", strength)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = name_
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


## Shade at the foot of every first-row wall that faces the road, on the house's own ground. A piece that would reach the
## road drops out: laid along the world box of a house on a bend, the strips crossed the asphalt as dark wedges.
func _frontages(first: Node, samples: PackedVector3Array, track: Track) -> void:
	var list: Array = []
	var spans: Dictionary = {}  # sample -> kerb lines: get_kerb_span walks the whole centre line
	for b: Node in first.get_children():
		for e: Array in _edges(b as Node3D):
			var along: Vector3 = e[1]
			var outward: Vector3 = e[2]
			var n: int = maxi(1, ceili(float(e[3]) / PIECE_M))
			var step: float = float(e[3]) / float(n)
			for i: int in n:
				var from: Vector3 = (e[0] as Vector3) + along * (step * float(i))
				var mid: Vector3 = from + along * (step * 0.5)
				var k: int = _nearest(samples, mid)
				var to_road := Vector3(samples[k].x - mid.x, 0.0, samples[k].z - mid.z)
				if to_road.length() > FRONT_MAX_M or not faces_road(outward, to_road):
					continue
				if not spans.has(k):
					spans[k] = track.get_kerb_span(float(k) * SAMPLE_M)
				var span: Vector2 = spans[k]
				var clear: bool = true
				for u: float in [0.0, 0.5, 1.0]:  # on_road() with the sample already found
					var lat: float = track.get_lateral_offset(from + along * (step * u) + outward * FRONT_W, float(k) * SAMPLE_M)
					clear = clear and (lat <= span.x or lat >= span.y)
				if clear:
					list.append([from + Vector3.UP * LIFT, outward, along, step])
	fronts = list
	_strips(list, FRONT_W, FRONT_STRENGTH, "FrontShade")


## True when p lies between the kerb lines of the stretch of road nearest to it.
static func on_road(track: Track, samples: PackedVector3Array, p: Vector3) -> bool:
	var hint: float = float(_nearest(samples, p)) * SAMPLE_M
	var s: float = track.get_progress(p, hint)
	var span: Vector2 = track.get_kerb_span(s)
	var lat: float = track.get_lateral_offset(p, hint)
	return lat > span.x and lat < span.y


func _kerbs(track: Track) -> void:
	var list: Array = []
	var off: float = track.width * 0.5
	var n: int = int(track.length / KERB_STEP)
	for i: int in range(n):
		var s: float = float(i) * KERB_STEP
		var p: Vector3 = track.get_point_at(s)
		var t: Vector3 = track.get_tangent_at(s)
		t.y = 0.0
		if t.length_squared() < 0.0001:
			continue
		t = t.normalized()
		var side: Vector3 = Vector3(-t.z, 0, t.x)
		for k: float in [-1.0, 1.0]:
			var outward: Vector3 = side * k
			var origin: Vector3 = p + outward * off
			origin.y = p.y + LIFT
			list.append([origin, outward, t, KERB_STEP + 0.5])
	_strips(list, KERB_W, KERB_STRENGTH, "KerbShade")


## Warm shadowless fill from the side opposite the sun, low, so shaded walls get warm bounce instead of flat blue.
func _fill(sun_dir: Vector3) -> void:
	var sw: Vector3 = sun_dir
	var dir: Vector3 = Vector3(sw.x, -0.35, sw.z).normalized()  # travels toward the sun side: lands on the faces turned away from it
	var fill := DirectionalLight3D.new()
	fill.name = "DayFill"
	fill.light_color = FILL_COLOUR
	fill.light_energy = FILL_ENERGY
	fill.shadow_enabled = false
	fill.basis = Basis.looking_at(dir, Vector3.UP)
	add_child(fill)


## Index of the sample nearest p on the map.
static func _nearest(samples: PackedVector3Array, p: Vector3) -> int:
	var best: int = 0
	var best_d: float = INF
	for i: int in samples.size():
		var d: float = Vector2(samples[i].x - p.x, samples[i].z - p.z).length_squared()
		if d < best_d:
			best_d = d
			best = i
	return best


## The four walls of a house at its foot, in the house's own axes: [start, along, outward, length] in world space.
static func _edges(b: Node3D) -> Array:
	var box := AABB()
	if b == null:
		return []
	var inv: Transform3D = b.global_transform.affine_inverse()
	for m: Node in b.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = m as MeshInstance3D
		if mi.mesh != null:
			var part: AABB = inv * mi.global_transform * mi.get_aabb()
			box = part if box.size == Vector3.ZERO else box.merge(part)
	if box.size.x <= 0.0 or box.size.z <= 0.0:
		return []
	var xf: Transform3D = b.global_transform
	var foot: Array[Vector3] = [xf * Vector3(box.position.x, 0.0, box.position.z), xf * Vector3(box.end.x, 0.0, box.position.z),
		xf * Vector3(box.end.x, 0.0, box.end.z), xf * Vector3(box.position.x, 0.0, box.end.z)]
	var centre: Vector3 = (foot[0] + foot[2]) * 0.5
	var out: Array = []
	for i: int in 4:
		var along: Vector3 = foot[(i + 1) % 4] - foot[i]
		var length_m: float = along.length()
		along /= length_m
		var outward: Vector3 = along.cross(Vector3.UP).normalized()
		if outward.dot(foot[i] - centre) < 0.0:
			outward = -outward
		out.append([foot[i], along, outward, length_m])
	return out

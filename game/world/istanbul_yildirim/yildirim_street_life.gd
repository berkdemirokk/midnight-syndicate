class_name YildirimStreetLife
extends Node3D
## Yildirim only: people on the pavement in front of the shops (the bakkal, the barber, the pide salonu) so the first
## career district reads as a lived-in neighbourhood and not an empty set. Photo cards (the Taksim crowd's shader and
## atlas, as the dressing's people), in groups of one to three by a shop sign, between the facade and the kerb. One
## MultiMesh per chunk; Low draws them nearer. Until 2026-12-14 they were faceless low-poly figures.
## Child of the track (CityBuilder): it places on its first physics frame, after the track built its colliders.

const LAYOUT_KEY: String = "layout_path"
const CARD_SHADER: Shader = preload("res://world/istanbul_taksim/taksim_crowd.gdshader")
const CARD_ATLAS: Texture2D = preload("res://assets/world/istanbul_taksim/crowd/taksim_crowd_atlas.png")
const WORLD_MASK: int = 1  ## buildings, road and sidewalk colliders
const GROUP_STEP_M: float = 24.0  ## at most one group per 24 m of lap (signs are closer than that)
const FROM_FACADE_M: Array[float] = [1.1, 1.6, 2.1]  ## out from the sign towards the kerb
const BODY_M: float = 0.32
const CHUNK_M: float = 120.0
const RANGE_M: float = 140.0
const RANGE_LOW_M: float = 70.0
const PLANTER: String = "res://assets/world/kits/props/prop_planter_shrub.glb"  ## kit prop, one beside the door of every second group
const PLANTER_RANGE_M: float = 60.0
## Laundry lines across the street between facing facades, as in the apartment streets of Bayrampasa: one every
## LINE_STEP_M where both facades stand within LINE_SPAN_M, 6.5-10.5 m up (well above any car), a few garments on each;
## on some spans a second line one storey higher (concept 07: the street is criss-crossed, not one line per block).
## Districts-art pass 2026-12-10: every 55 m at 7-12 m read as nothing in the Low night frames (one line in view, dark
## cloth, culled 90 m from its chunk's centre); now denser, a storey lower, lit by the windows after dark.
const LINE_STEP_M: float = 26.0
const LINE_SPAN_M: Array[float] = [11.0, 26.0]
const LINE_H_M: Array[float] = [6.5, 10.5]
const LINE_STACK_CHANCE: float = 0.45  ## a second line STACK_M above
const LINE_STACK_M: float = 2.9
const LINE_RANGE_M: float = 170.0
const LINE_RANGE_LOW_M: float = 100.0  ## from the 120 m chunk's centre (140 put Low car-beside at 234k prims, lead review PR 28)
## window and lamp light on the cloth after dark (emission = cloth colour x this): the lines hang between lamp pools
const LINE_GLOW: Dictionary = {"day": 0.0, "sunset": 0.12, "night": 0.3}
const LINE_SHADER_CODE: String = """shader_type spatial;
render_mode cull_disabled;
uniform float glow = 0.0;
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.95;
	EMISSION = COLOR.rgb * glow;
}
"""
## sRGB design colours, converted to the linear vertex colour where the garments are built (round 5, R4-CIT-02 / V4-LIG-03: read as linear, 0.92 was
## a near-white card in the sun and under the lamps; the pale ones are 0.78 / 0.7 now).
const CLOTH_COLOURS: Array[Color] = [Color(0.78, 0.77, 0.74), Color(0.7, 0.72, 0.78), Color(0.2, 0.32, 0.55), Color(0.62, 0.16, 0.14),
	Color(0.86, 0.68, 0.22), Color(0.3, 0.45, 0.32), Color(0.55, 0.52, 0.48), Color(0.78, 0.52, 0.58), Color(0.15, 0.15, 0.17)]

var placements: Array[Dictionary] = []
var planters: Array[Transform3D] = []
var lines: Array[Dictionary] = []  ## {"a": Vector3, "b": Vector3, "chunk": int}
var _done: bool = false
var _rng := RandomNumberGenerator.new()


func _physics_process(_delta: float) -> void:
	if CityBuilder.build_pending(self):  # a spread build is still adding the colliders this reads
		return
	if _done:
		return
	_done = true
	set_physics_process(false)
	await _go()
	CityBuilder.helper_end(self)  # the grid waits for this (CityBuilder.helpers_idle)


func _go() -> void:
	var track: Track = get_parent() as Track
	if track == null or track.length <= 0.0:
		return
	_place(track)
	await CityBuilder.helper_pause_physics(self)  # a spread load gives the frame back here, a plain one stays in one piece
	_build(track)


func _place(track: Track) -> void:
	var lay: Variant = JSON.parse_string(FileAccess.get_file_as_string(String(track.get(LAYOUT_KEY))))
	if not lay is Dictionary:
		return
	var to_line: float = track.length / float((lay as Dictionary)["lap_length"])
	_rng.seed = 20261207
	var last_s: float = -1000.0
	var signs: Array = ((lay as Dictionary)["instances"] as Array).filter(
		func(d: Dictionary) -> bool: return String(d["asset"]).begins_with("sign_box_") or String(d["asset"]).begins_with("sign_blade_"))
	signs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["s_offset_m"]) < float(b["s_offset_m"]))
	for d: Dictionary in signs:
		var s: float = float(d["s_offset_m"]) * to_line
		if s - last_s < GROUP_STEP_M * _rng.randf_range(0.8, 1.3):
			continue
		var sp: Array = d["position"]
		var sign_at := Vector3(float(sp[0]), float(sp[1]), float(sp[2]))
		var road: Vector3 = track.get_point_at(fposmod(s, track.length))
		var out: Vector3 = road - sign_at
		out.y = 0.0
		if out.length() < 2.5:
			continue
		out = out.normalized()
		var along: Vector3 = Vector3.UP.cross(out)
		var n: int = [1, 2, 2, 3][_rng.randi_range(0, 3)]
		var placed: int = 0
		var centre: Vector3 = sign_at + along * _rng.randf_range(-1.5, 1.5)
		for i: int in n:
			var base: Vector3 = centre + along * (float(i) - float(n - 1) * 0.5) * 0.8
			for f: float in FROM_FACADE_M:
				var p: Vector3 = base + out * (f + _rng.randf_range(-0.15, 0.15))
				var gy: float = _ground(p, road.y)
				if is_nan(gy):
					continue
				p.y = gy
				if not _clear(p):
					continue
				# a pair talks (faces each other), a single looks at the street or along it
				var face: Vector3 = (centre - p).normalized() if n > 1 and (centre - p).length() > 0.2 else out.rotated(Vector3.UP, _rng.randf_range(-1.2, 1.2))
				face.y = 0.0
				placements.append({"pos": p, "face": face.normalized(), "s": s, "chunk": int(fposmod(s, track.length) / CHUNK_M),
					"scale": _rng.randf_range(0.94, 1.06)})
				placed += 1
				break
		if placed > 0:
			last_s = s
			if _rng.randf() < 0.5:
				var pp: Vector3 = sign_at + out * 0.55 + along * (2.2 if _rng.randf() < 0.5 else -2.2)
				var gy2: float = _ground(pp, road.y)
				if not is_nan(gy2):
					pp.y = gy2
					planters.append(Transform3D(Basis.looking_at(-along, Vector3.UP), pp))
	_place_lines(track)


func _place_lines(track: Track) -> void:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var s: float = 20.0
	while s < track.length:
		var c: Vector3 = track.get_point_at(s)
		var t: Vector3 = track.get_tangent_at(s)
		t.y = 0.0
		var right: Vector3 = t.normalized().cross(Vector3.UP)
		var h: float = _rng.randf_range(LINE_H_M[0], LINE_H_M[1])
		var o: Vector3 = c + Vector3.UP * h
		var hits: Array[Vector3] = []
		for side: float in [1.0, -1.0]:
			var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + right * side * LINE_SPAN_M[1], WORLD_MASK))
			if not hit.is_empty():
				hits.append((hit["position"] as Vector3) - right * side * 0.15)
		if hits.size() == 2 and hits[0].distance_to(hits[1]) >= LINE_SPAN_M[0]:
			var skew: Vector3 = t.normalized() * _rng.randf_range(-2.0, 2.0)  # strung a little across, not square to the street
			lines.append({"a": hits[0] + skew, "b": hits[1] - skew, "chunk": int(s / CHUNK_M)})
			if _rng.randf() < LINE_STACK_CHANCE and Settings.get_preset_id() != "low":  # Low: one line a span (prim budget)
				var up: Vector3 = Vector3.UP * LINE_STACK_M
				var o2: Vector3 = o + up
				var hits2: Array[Vector3] = []
				for side2: float in [1.0, -1.0]:
					var hit2: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(o2, o2 + right * side2 * LINE_SPAN_M[1], WORLD_MASK))
					if not hit2.is_empty():
						hits2.append((hit2["position"] as Vector3) - right * side2 * 0.15)
				if hits2.size() == 2 and hits2[0].distance_to(hits2[1]) >= LINE_SPAN_M[0]:
					lines.append({"a": hits2[0] - skew * 0.5, "b": hits2[1] + skew * 0.5, "chunk": int(s / CHUNK_M)})
			s += LINE_STEP_M * _rng.randf_range(0.7, 1.3)
		else:
			s += 12.0


## Ground height under pos on the street's grade with nothing over it (no balcony or arcade), else NAN.
func _ground(pos: Vector3, ref_y: float) -> float:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 4.0, pos + Vector3.DOWN * 3.0, WORLD_MASK))
	if hit.is_empty():
		return NAN
	var y: float = (hit["position"] as Vector3).y
	return y if absf(y - ref_y) < 1.2 else NAN


## True when no facade, pole or bollard is within BODY_M of the figure at knee and chest height.
func _clear(pos: Vector3) -> bool:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var body := SphereShape3D.new()
	body.radius = BODY_M
	for h: float in [0.6, 1.4]:
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = body
		q.transform = Transform3D(Basis(), pos + Vector3.UP * h)
		q.collision_mask = WORLD_MASK
		if not space.intersect_shape(q, 1).is_empty():
			return false
	return true


func _build(track: Track) -> void:
	var look: Array = YildirimDressing.CROWD_TOD.get(String(track.get("time_of_day")), YildirimDressing.CROWD_TOD["night"])  # as the people at the terraces
	var mat := ShaderMaterial.new()
	mat.shader = CARD_SHADER
	mat.set_shader_parameter("atlas", CARD_ATLAS)
	mat.set_shader_parameter("tone", look[0])
	mat.set_shader_parameter("fill", float(look[1]))
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = mat
	var chunks: Dictionary = {}  # chunk -> [transforms, card data]
	var inv: Transform3D = global_transform.affine_inverse()
	for p: Dictionary in placements:
		var chunk: int = int(p["chunk"])
		if not chunks.has(chunk):
			chunks[chunk] = [[], []]
		var b: Basis = Basis.looking_at(-(p["face"] as Vector3), Vector3.UP)  # the card's front is +Z
		(chunks[chunk][0] as Array).append(inv * Transform3D(b, p["pos"]))
		(chunks[chunk][1] as Array).append(Color(0.0, float(p["scale"]), _rng.randf(), 0.0))
	for chunk: int in chunks:
		_add("people_%d" % chunk, quad, chunks[chunk][0], 0.0, RANGE_LOW_M if Settings.get_preset_id() == "low" else RANGE_M, chunks[chunk][1])
	_clear_seated.call_deferred(track)
	GalataDistrict._lower_barriers(track)  # the 0.55 m wall along the pavement drawn at kerb height, as in Galata
	if not planters.is_empty() and ResourceLoader.exists(PLANTER):
		var pm: Mesh = _mesh_keep(PLANTER)
		var by_chunk: Dictionary = {}
		for xf: Transform3D in planters:
			var ck: int = int(fposmod(track.get_progress(xf.origin), track.length) / CHUNK_M)
			if not by_chunk.has(ck):
				by_chunk[ck] = []
			(by_chunk[ck] as Array).append(inv * xf)
		for ck: int in by_chunk:
			_add("planters_%d" % ck, pm, by_chunk[ck], 0.0, PLANTER_RANGE_M)
	_build_lines(inv, LINE_RANGE_LOW_M if Settings.get_preset_id() == "low" else LINE_RANGE_M, float(LINE_GLOW.get(String(track.get("time_of_day")), 0.3)))


## One mesh per chunk: the cord (a thin ribbon that sags) and the garments pegged to it (cloth quads, both faces).
func _build_lines(inv: Transform3D, range_m: float, glow: float = 0.0) -> void:
	var by_chunk: Dictionary = {}
	for l: Dictionary in lines:
		if not by_chunk.has(l["chunk"]):
			by_chunk[l["chunk"]] = []
		(by_chunk[l["chunk"]] as Array).append(l)
	var sh := Shader.new()
	sh.code = LINE_SHADER_CODE
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("glow", glow)
	for ck: int in by_chunk:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for l: Dictionary in by_chunk[ck]:
			var a: Vector3 = inv * (l["a"] as Vector3)
			var b: Vector3 = inv * (l["b"] as Vector3)
			var span: float = a.distance_to(b)
			var sag: float = span * 0.045
			var pt := func(u: float) -> Vector3: return a.lerp(b, u) - Vector3.UP * sag * 4.0 * u * (1.0 - u)
			var dir: Vector3 = (b - a).normalized()
			var n: int = 12
			for i: int in n:
				_quad(st, pt.call(float(i) / n), pt.call(float(i + 1) / n), Vector3.DOWN * 0.025, Color(0.08, 0.08, 0.08))
			var u: float = _rng.randf_range(0.08, 0.16)
			while u < 0.9:
				var w: float = _rng.randf_range(0.35, 0.85)
				var hgt: float = _rng.randf_range(0.45, 0.95)
				var col: Color = CLOTH_COLOURS[_rng.randi_range(0, CLOTH_COLOURS.size() - 1)].srgb_to_linear()
				var top: Vector3 = pt.call(u)
				var top2: Vector3 = pt.call(minf(u + w / span, 0.95))
				_quad(st, top, top2, Vector3.DOWN * hgt + dir.cross(Vector3.UP) * _rng.randf_range(-0.12, 0.12), col)
				if _rng.randf() < 0.35:  # a shirt: sleeves wider than the body for the top fifth
					var mid: Vector3 = (top + top2) * 0.5
					_quad(st, mid - dir * w * 0.85, mid + dir * w * 0.85, Vector3.DOWN * hgt * 0.22, col)
				u += (w + _rng.randf_range(0.15, 0.6)) / span
		st.generate_normals()
		var mesh: ArrayMesh = st.commit()
		mesh.surface_set_material(0, mat)
		var mi := MeshInstance3D.new()
		mi.name = "laundry_%d" % ck
		mi.mesh = mesh
		mi.visibility_range_end = range_m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


static func _quad(st: SurfaceTool, p0: Vector3, p1: Vector3, down: Vector3, col: Color) -> void:
	st.set_color(col)
	for v: Vector3 in [p0, p1, p1 + down, p0, p1 + down, p0 + down]:
		st.add_vertex(v)


static func _mesh_keep(path: String) -> Mesh:
	var inst: Node = (load(path) as PackedScene).instantiate()
	var mi: MeshInstance3D = inst.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var mesh: Mesh = mi.mesh
	inst.free()
	return mesh


## The dressing's seated cafe guests are four faceless low-poly figures, the nearest thing to the road on the start
## straight, the same one two and three times at a table row. There are no photographs of seated people, so the tables stay
## free; the standing photo people beside them keep the terrace alive.
static func _clear_seated(track: Node) -> void:
	for n: Node in track.find_children("*seated_*", "MultiMeshInstance3D", true, false):
		(n as MultiMeshInstance3D).visible = false


func _add(node_name: String, mesh: Mesh, xf: Array, begin_m: float, end_m: float, data: Array = []) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = not data.is_empty()
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i: int in xf.size():
		mm.set_instance_transform(i, xf[i])
		if mm.use_custom_data:
			mm.set_instance_custom_data(i, data[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.visibility_range_begin = begin_m
	mmi.visibility_range_end = end_m
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.layers = (mmi.layers & ~1) | (1 << 4)  # not drawn by the wet-road mirror pass (layer 1), as the event dressing
	add_child(mmi)

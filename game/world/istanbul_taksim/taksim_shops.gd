extends Node3D
## Two hero shop fronts by the tram (concept 03: a deep warm cafe under a burgundy awning, a bookshop window beside it),
## set on first-row facades the Dressing node found: a shallow storefront case 0.15 m proud of the wall (lacquered
## frame, stall riser, mullions, fascia with a gilt name), a deep lit room behind the glass (taksim_shop.gdshader,
## interior mapping on one quad), and a canvas awning lit from below after dark. Names are invented, no
## brands. About 4 draws per shop, visibility range RANGE_M; no shadows, no collision (the case stays on the sidewalk).

const SHOP_SHADER: Shader = preload("res://world/istanbul_taksim/taksim_shop.gdshader")
const SIGN_FONT: Font = preload("res://assets/branding/fonts/Manrope-Bold.ttf")
const RANGE_M: float = 110.0
const PROUD_M: float = 0.15  ## the case's glass line in front of the wall
const RISER_M: float = 0.45
const FASCIA_M: float = 0.6
const FR: float = 0.12  ## frame post width
## kind, track offset, side (0 left, 1 right), width, window height, room depth, sign, frame colour, fascia colour,
## letter colour, mullions
const SHOPS: Array = [
	{"kind": 0, "s": 664.0, "side": 0, "w": 4.6, "h": 2.5, "depth": 6.0, "sign": "BAKIR CEZVE  KAHVECİSİ",
		"frame": Color(0.02, 0.045, 0.035), "fascia": Color(0.015, 0.015, 0.016), "letters": Color(1.0, 0.78, 0.42), "mullions": 1, "awning": Color(0.2, 0.025, 0.035)},
	{"kind": 1, "s": 680.0, "side": 1, "w": 3.8, "h": 2.5, "depth": 4.5, "sign": "ESKİ SAYFA  SAHAF",
		"frame": Color(0.11, 0.045, 0.025), "fascia": Color(0.02, 0.07, 0.045), "letters": Color(0.95, 0.88, 0.7), "mullions": 2, "awning": Color(0.02, 0.09, 0.055)},
]

## Cafe terraces (lead 2026-12-08, concept 03): bistro tables and chairs on the pavement, set back from the road edge so
## the racing corridor and the crowd's front band stay clear. side 0 left, 1 right; the crowd keeps out of
## [s - len/2, s + len/2] x [half + TERRACE_IN_M, half + TERRACE_OUT_M] (taksim_crowd.gd _clear).
const TERRACES: Array = [{"s": 668.0, "side": 0, "len": 7.0}, {"s": 300.0, "side": 0, "len": 8.0}]
const TERRACE_IN_M: float = 1.2  ## nearest the terrace reaches to the road edge
const TERRACE_OUT_M: float = 3.4
const TABLE_STEP_M: float = 1.75
const TERRACE_RANGE_M: float = 70.0

var shops: int = 0  ## for tests and the capture log
var tables: int = 0  ## terrace tables, for tests
var _night: float = 1.0


func _ready() -> void:
	CityBuilder.after_built(self, _build)


func _build() -> void:
	var track: Track = get_parent() as Track
	var dressing: Node = get_parent().get_node_or_null("Dressing")
	if track == null or track.length <= 0.0 or dressing == null:
		return
	var tod: String = String(track.get("time_of_day")) if track.get("time_of_day") != null else "night"
	_night = {"day": 0.0, "sunset": 0.12}.get(tod, 1.0)
	for spec: Dictionary in SHOPS:
		var f: Array = dressing.call("_front_near", int(spec["side"]), float(spec["s"]), 10.0)
		if f.is_empty():
			continue
		var out: Vector3 = f[3]
		var along: Vector3 = Vector3.UP.cross(out).normalized()  # left to right for someone facing the shop
		var w: float = float(spec["w"])
		var origin: Vector3 = (f[2] as Vector3) + out * PROUD_M - along * w * 0.5
		_shop(spec, Transform3D(Basis(along, Vector3.UP, out), origin))
		shops += 1
	_terraces(track)
	print("[TAKSIM_SHOPS] shops=%d tables=%d tod=%s" % [shops, tables, tod])


func _shop(spec: Dictionary, xf: Transform3D) -> void:
	var w: float = float(spec["w"])
	var h: float = float(spec["h"])
	var top: float = RISER_M + h
	var root := Node3D.new()
	root.name = "Shop%d" % shops
	root.transform = xf
	add_child(root)
	# room behind the glass
	var room := MeshInstance3D.new()
	room.name = "Room"
	var q := QuadMesh.new()
	q.size = Vector2(w - 2.0 * FR, h)
	q.center_offset = Vector3((w - 2.0 * FR) * 0.5, h * 0.5, 0.0)  # local 0..size, as the shader reads it
	room.mesh = q
	var rm := ShaderMaterial.new()
	rm.shader = SHOP_SHADER
	rm.set_shader_parameter("kind", int(spec["kind"]))
	rm.set_shader_parameter("size_m", Vector2(w - 2.0 * FR, h))
	rm.set_shader_parameter("depth_m", float(spec["depth"]))
	rm.set_shader_parameter("night", _night)
	rm.set_shader_parameter("light_col", Color(1.0, 0.72, 0.45) if int(spec["kind"]) == 0 else Color(1.0, 0.74, 0.46))
	room.material_override = rm
	room.position = Vector3(FR, RISER_M, 0.0)
	_finish(room)
	root.add_child(room)
	# lacquered case: posts, riser, head, mullions, fascia board with a moulded lip
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(st, Vector3(0.0, 0.0, -PROUD_M), Vector3(FR, top + FASCIA_M, 0.06))
	_box(st, Vector3(w - FR, 0.0, -PROUD_M), Vector3(w, top + FASCIA_M, 0.06))
	_box(st, Vector3(FR, 0.0, -PROUD_M), Vector3(w - FR, RISER_M, 0.04))
	_box(st, Vector3(FR, RISER_M - 0.05, -0.02), Vector3(w - FR, RISER_M, 0.08))  # sill
	_box(st, Vector3(FR, top, -PROUD_M), Vector3(w - FR, top + 0.08, 0.05))
	var n: int = int(spec["mullions"])
	for i: int in n:
		var x: float = FR + (w - 2.0 * FR) * float(i + 1) / float(n + 1)
		_box(st, Vector3(x - 0.035, RISER_M, -0.01), Vector3(x + 0.035, top, 0.03))
	_box(st, Vector3(FR * 0.5, top + FASCIA_M, -PROUD_M), Vector3(w - FR * 0.5, top + FASCIA_M + 0.08, 0.1))  # lip
	var frame := MeshInstance3D.new()
	frame.name = "Frame"
	frame.mesh = st.commit()
	var fm := StandardMaterial3D.new()
	fm.albedo_color = spec["frame"]
	fm.roughness = 0.3
	frame.material_override = fm
	_finish(frame)
	root.add_child(frame)
	var fascia := MeshInstance3D.new()
	fascia.name = "Fascia"
	var fb := BoxMesh.new()
	fb.size = Vector3(w - 2.0 * FR, FASCIA_M - 0.08, 0.16)
	fascia.mesh = fb
	fascia.position = Vector3(w * 0.5, top + 0.08 + (FASCIA_M - 0.08) * 0.5, -0.04)
	var fam := StandardMaterial3D.new()
	fam.albedo_color = spec["fascia"]
	fam.roughness = 0.35
	fascia.material_override = fam
	_finish(fascia)
	root.add_child(fascia)
	var sign := Label3D.new()
	sign.name = "Sign"
	sign.text = String(spec["sign"])
	sign.font = SIGN_FONT
	sign.font_size = 96
	sign.pixel_size = 0.0028
	sign.outline_size = 0
	sign.modulate = spec["letters"]
	sign.shaded = _night < 0.5  # gilt letters lit by the fascia lamp after dark
	sign.double_sided = false
	sign.position = Vector3(w * 0.5, top + 0.08 + (FASCIA_M - 0.08) * 0.5, 0.045)
	sign.width = (w - 2.0 * FR - 0.2) / sign.pixel_size
	sign.autowrap_mode = TextServer.AUTOWRAP_OFF
	sign.visibility_range_end = RANGE_M
	sign.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(sign)
	if int(spec["kind"]) == 0:
		root.add_child(_neon(w, top))
		# Low wet night: the red tube streaks on the setts by the tram line (RoadLightFeed, set up before this build)
		var feed: Node = get_parent().get_parent().get_node_or_null("RoadLightFeed") if _night >= 1.0 and get_parent().get_parent() != null else null
		if feed != null and feed.has_method("add_source"):
			feed.call("add_source", xf * Vector3(w * 0.5, top + 0.1, 0.1), 0.5, Color(1.0, 0.08, 0.05), 12.0, 1.5)
	# both carry an awning: it also covers the kit's own shorter awning, which would cut across the glass
	root.add_child(_awning(w, top, spec["awning"]))


## Bistro terraces: one row of round marble-top tables on cast-iron pedestals, a chair either side of each along the
## pavement, one MultiMesh per part for both terraces (4 draws, no shadows, near range only).
func _terraces(track: Track) -> void:
	for ti: int in TERRACES.size():  # one set per terrace: visibility range culls by the AABB centre
		_terrace(track, TERRACES[ti], ti)


func _terrace(track: Track, tr: Dictionary, ti: int) -> void:
	var half: float = track.width * 0.5
	var parts: Dictionary = {"Top": [], "Foot": [], "Seat": [], "Back": []}
	var rng := RandomNumberGenerator.new()
	rng.seed = 7203 + ti
	var side: float = -1.0 if int(tr["side"]) == 0 else 1.0
	var n: int = int(floor(float(tr["len"]) / TABLE_STEP_M))
	for i: int in n:
		var s: float = float(tr["s"]) - float(n - 1) * TABLE_STEP_M * 0.5 + float(i) * TABLE_STEP_M
		var c: Vector3 = track.get_point_at(s)
		var t: Vector3 = track.get_tangent_at(s)
		t = Vector3(t.x, 0.0, t.z).normalized()
		var right := Vector3(-t.z, 0.0, t.x)
		var lat: float = half + (TERRACE_IN_M + TERRACE_OUT_M) * 0.5 + rng.randf_range(-0.15, 0.15)
		var foot: Vector3 = c + right * side * lat + Vector3.UP * 0.2  # CityBuilder pavement lift
		var b := Basis(Vector3.UP, rng.randf_range(-0.2, 0.2))
		parts["Top"].append(Transform3D(b, foot + Vector3.UP * 0.74))
		parts["Foot"].append(Transform3D(b, foot + Vector3.UP * 0.37))
		for k: float in [-1.0, 1.0]:  # chairs face the table from either side along the pavement
			var cb := Basis(Vector3.UP, atan2(t.x * k, t.z * k) + rng.randf_range(-0.35, 0.35))
			var cp: Vector3 = foot - t * k * rng.randf_range(0.48, 0.58)
			parts["Seat"].append(Transform3D(cb, cp + Vector3.UP * 0.45))
			parts["Back"].append(Transform3D(cb, cp + cb * Vector3(0.0, 0.67, -0.2)))
		tables += 1
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.03, 0.03, 0.03)
	iron.metallic = 0.3
	iron.roughness = 0.45
	var marble := StandardMaterial3D.new()
	marble.albedo_color = Color(0.78, 0.76, 0.72)
	marble.roughness = 0.25
	var cane := StandardMaterial3D.new()  # woven bistro chair seat and back
	cane.albedo_color = Color(0.36, 0.22, 0.12)
	cane.roughness = 0.8
	var top := CylinderMesh.new()
	top.top_radius = 0.33
	top.bottom_radius = 0.33
	top.height = 0.035
	top.radial_segments = 14
	top.rings = 1
	var post := CylinderMesh.new()
	post.top_radius = 0.035
	post.bottom_radius = 0.2
	post.height = 0.74
	post.radial_segments = 8
	post.rings = 1
	var seat := BoxMesh.new()
	seat.size = Vector3(0.42, 0.05, 0.42)
	var back := BoxMesh.new()
	back.size = Vector3(0.42, 0.4, 0.04)
	var spec: Dictionary = {"Top": [top, marble], "Foot": [post, iron], "Seat": [seat, cane], "Back": [back, cane]}
	for name: String in parts:
		var list: Array = parts[name]
		if list.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = spec[name][0]
		mm.instance_count = list.size()
		var lo := Vector3.INF
		var hi := -Vector3.INF
		for i: int in list.size():
			mm.set_instance_transform(i, list[i])
			lo = lo.min((list[i] as Transform3D).origin)
			hi = hi.max((list[i] as Transform3D).origin)
		mm.custom_aabb = AABB(lo - Vector3.ONE, hi - lo + Vector3.ONE * 2.0)
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Terrace%d%s" % [ti, name]
		mmi.multimesh = mm
		mmi.material_override = spec[name][1]
		_finish(mmi)
		mmi.visibility_range_end = TERRACE_RANGE_M
		add_child(mmi)
	# chair legs: the seat box reads as a solid stool at range; four thin iron legs per chair in one more draw
	var legs: Array = []
	for xf: Transform3D in parts["Seat"]:
		for lx: float in [-0.17, 0.17]:
			for lz: float in [-0.17, 0.17]:
				legs.append(Transform3D(xf.basis, xf * Vector3(lx, -0.225, lz)))
	var leg := CylinderMesh.new()
	leg.top_radius = 0.012
	leg.bottom_radius = 0.012
	leg.height = 0.45
	leg.radial_segments = 4
	leg.rings = 1
	var lmm := MultiMesh.new()
	lmm.transform_format = MultiMesh.TRANSFORM_3D
	lmm.mesh = leg
	lmm.instance_count = legs.size()
	for i: int in legs.size():
		lmm.set_instance_transform(i, legs[i])
	var lmi := MultiMeshInstance3D.new()
	lmi.name = "Terrace%dLegs" % ti
	lmi.multimesh = lmm
	lmi.material_override = iron
	_finish(lmi)
	lmi.visibility_range_end = TERRACE_RANGE_M
	add_child(lmi)


## Fixed canvas awning under the fascia: 1.7 m out, 0.6 m drop, a valance and closed cheeks; one mesh, lit from below.
func _awning(w: float, top: float, colour: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z0: float = 0.02
	var z1: float = 1.7
	var y0: float = top - 0.02
	var y1: float = top - 0.62
	var x0: float = FR * 0.5
	var x1: float = w - FR * 0.5
	var a := Vector3(x0, y0, z0)
	var b := Vector3(x1, y0, z0)
	var c := Vector3(x1, y1, z1)
	var d := Vector3(x0, y1, z1)
	_quad(st, a, b, c, d)
	_quad(st, d, c, b, a)
	_box(st, Vector3(x0, y1 - 0.24, z1 - 0.02), Vector3(x1, y1, z1))  # valance
	for x: float in [x0, x1]:
		var p0 := Vector3(x, y0, z0)
		var p1 := Vector3(x, y1, z1)
		var p2 := Vector3(x, y1, z0)
		for tri: Array in [[p0, p1, p2], [p0, p2, p1]]:
			var nrm: Vector3 = ((tri[1] as Vector3) - tri[0]).cross((tri[2] as Vector3) - tri[0]).normalized()
			st.set_normal(nrm)
			for v: Vector3 in [tri[0], tri[2], tri[1]]:  # Godot front faces wind clockwise
				st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.name = "Awning"
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = 0.85
	if _night > 0.0:
		m.emission_enabled = true
		m.emission = colour * (0.6 / maxf(colour.r, maxf(colour.g, colour.b)))  # the canvas colour at full depth: the shop light warms it from below
		m.emission_energy_multiplier = 0.35 * _night
	mi.material_override = m
	_finish(mi)
	return mi


## Cafe: a red neon tube along the fascia's foot and down both posts (the warm-red streak on the wet setts by the
## tram line). One thin mesh, emission only after dark.
func _neon(w: float, top: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r: float = 0.022
	_box(st, Vector3(FR, top + 0.1 - r, 0.08), Vector3(w - FR, top + 0.1 + r, 0.08 + 2.0 * r))
	for x: float in [FR + 0.06, w - FR - 0.06]:
		_box(st, Vector3(x - r, RISER_M + 0.2, 0.08), Vector3(x + r, top + 0.1, 0.08 + 2.0 * r))
	var mi := MeshInstance3D.new()
	mi.name = "Neon"
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.5, 0.05, 0.04)
	m.emission_enabled = _night > 0.0
	m.emission = Color(1.0, 0.1, 0.06)
	m.emission_energy_multiplier = 5.0 * _night
	mi.material_override = m
	_finish(mi)
	return mi


func _finish(gi: GeometryInstance3D) -> void:
	gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi.visibility_range_end = RANGE_M


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	st.set_normal((b - a).cross(d - a).normalized())
	for v: Vector3 in [a, c, b, a, d, c]:  # Godot front faces wind clockwise
		st.add_vertex(v)


## Axis-aligned box from lo to hi, outward faces (counter-clockwise seen from outside).
func _box(st: SurfaceTool, lo: Vector3, hi: Vector3) -> void:
	var p := [Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(lo.x, hi.y, lo.z),
		Vector3(lo.x, lo.y, hi.z), Vector3(hi.x, lo.y, hi.z), Vector3(hi.x, hi.y, hi.z), Vector3(lo.x, hi.y, hi.z)]
	for f: Array in [[4, 5, 6, 7], [1, 0, 3, 2], [5, 1, 2, 6], [0, 4, 7, 3], [7, 6, 2, 3], [0, 1, 5, 4]]:
		_quad(st, p[f[0]], p[f[1]], p[f[2]], p[f[3]])

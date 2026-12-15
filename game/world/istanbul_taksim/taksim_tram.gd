extends Node3D
## Taksim nostalgic tram on the Cumhuriyet / Istiklal straight (build_tram.py), like concept 03: one car standing on
## centre rails in the middle of the street, at mid-straight (s 470: 340 m after the start line, 330 m before the
## braking zone of the hairpin, the straight's curvature there is below 1/1500 m). The 10.5 m road leaves 4.05 m
## beside the body on each side; the traffic lanes (3.25 m out) clear it by 1.15 m. The rails run the whole straight.
## Rivals and the autopilot steer round it: OBSTACLE_POINTS marker nodes along its length join AIDriver's
## STATIC_OBSTACLE_GROUP (sensed like a standing traffic car). The body collides on the props layer (8), which race cars
## hit and the kerb guard's rays ignore. LOD0 (lit interior) to LOD0_END_M, LOD1 beyond; headlamp, markers,
## destination board and interior glow after dark. Built on the track's ready signal, before the drivers' setup.

const OBSTACLE: Script = preload("res://world/istanbul_taksim/taksim_obstacle.gd")
const LOD0: String = "res://assets/world/istanbul_taksim/tram/taksim_tram_lod0.glb"
const LOD1: String = "res://assets/world/istanbul_taksim/tram/taksim_tram_lod1.glb"
const TRAM_S: float = 650.0  ## track offset of the car centre (between the 20 m road-surface ray samples of test_istanbul_taksim); past the lap-1 pack (s 470 made the field brake at ~10 s)
const TRAM_LAT: float = 0.0  ## centre rails
const OBSTACLE_POINTS: Array = [-6.0, -3.0, 0.0, 3.0, 6.0]  ## m along the car: AIDriver senses points, the car is 13 m long
const SIDEWALK_LIFT_M: float = 0.0  ## the rails lie in the road
const RAIL_S0: float = 40.0  ## the rails run from here...
const RAIL_S1: float = 840.0  ## ...to here (the end of the straight)
const RAIL_GAUGE_HALF: float = 0.7175
const RAIL_W: float = 0.075
const RAIL_STEP_M: float = 4.0
const GROOVE_W: float = 0.04  ## dark flangeway on the gauge side of each head
const BAND_W: float = 0.024  ## polished running band down the middle of the head
const BAND_GLOW: Array = [0.0, 0.0, 0.25]  ## band sheen per time of day [day, sunset, night]
const RAIL_LIFT_M: float = 0.012  ## above the road surface (no z-fight with the wet road)
const WIRE_H_M: float = 5.5  ## contact wire over the road centre (the LOD0/LOD1 bow collector reaches it)
const WIRE_STAGGER_M: float = 0.2  ## the wire zig-zags this far either side of the track centre, span to span
const WIRE_W: float = 0.03  ## drawn thickness (crossed ribbons): thinner shimmers to nothing past 20 m
const SPAN_M: float = 30.0  ## a span wire across the street every this far, hung from facade rosettes
const SPAN_ANCHOR_H_M: float = 7.0  ## rosette height on the facades
const SPAN_RISE_M: float = 0.45  ## span wire over the contact wire at the hanger
const BOARD_FONT: Font = preload("res://assets/branding/fonts/Manrope-Bold.ttf")
const ROUTE_TEXT: String = "3   TAKSİM – TÜNEL"  ## place names and our own route number only: no operator mark
const BOARD_X_M: float = 6.311  ## tram local: the destination board face (build_tram.py HL + 0.11)
const BOARD_Z_M: float = 2.95  ## tram local height of the board centre
const LOD0_END_M: Dictionary = {"high": 60.0, "medium": 60.0, "low": 45.0}
const LOD1_END_M: float = 700.0
const PROPS_LAYER: int = 8
const HEAD_LIGHT_ENERGY: float = 9.0
const ROAD_MASK: int = 1  ## world layer: the road's StaticBody3D (the tram's own body is on the props layer)
const ROAD_CROWN_M: float = 0.07  ## road surface over the centre line at the gauge where no ray hits
## per material: albedo, roughness, metallic, emission colour, emission per time of day [day, sunset, night]
const LOOK: Dictionary = {
	## districts-art pass 2026-12-10: the Low night frames read the body maroon-black between the lamp pools; a brighter
	## enamel red and a faint self-light (lamp spill on gloss) keep the hero red at night, the interior glows stronger
	"M_Tram_Red": [Color(0.62, 0.05, 0.04), 0.4, 0.0, Color(0.55, 0.05, 0.03), [0.0, 0.08, 0.16]],
	"M_Tram_RedShade": [Color(0.28, 0.025, 0.02), 0.5, 0.0, Color(0, 0, 0), [0.0, 0.0, 0.0]],
	"M_Tram_Cream": [Color(0.86, 0.8, 0.66), 0.4, 0.0, Color(0, 0, 0), [0.0, 0.0, 0.0]],
	"M_Tram_Dark": [Color(0.09, 0.09, 0.1), 0.6, 0.2, Color(0, 0, 0), [0.0, 0.0, 0.0]],
	"M_Iron_Black": [Color(0.06, 0.06, 0.07), 0.5, 0.6, Color(0, 0, 0), [0.0, 0.0, 0.0]],
	"M_Brass": [Color(0.75, 0.56, 0.25), 0.3, 0.9, Color(0, 0, 0), [0.0, 0.0, 0.0]],
	"M_Tram_Glass": [Color(0.07, 0.1, 0.11, 0.14), 0.04, 0.0, Color(0, 0, 0), [0.0, 0.0, 0.0]],
	"M_Tram_Lamp": [Color(1.0, 0.8, 0.55), 0.5, 0.0, Color(1.0, 0.72, 0.42), [0.4, 1.4, 1.9]],  ## 3.2 at night blew the destination board out under its lettering (round 4)
	"M_Tram_Head": [Color(1.0, 0.96, 0.88), 0.2, 0.0, Color(1.0, 0.93, 0.8), [1.0, 5.0, 8.0]],
	"M_Tram_Tail": [Color(0.9, 0.08, 0.04), 0.3, 0.0, Color(1.0, 0.08, 0.03), [0.6, 2.0, 3.0]],
	"M_Tram_Wood": [Color(0.36, 0.24, 0.15), 0.55, 0.0, Color(0, 0, 0), [0.0, 0.0, 0.0]],
	## concept 03: the car glows warm inside after dark, ~2700 K (sRGB 255/169/87); seats catch some of it, the
	## passengers stay unlit so they read as silhouettes against the walls and ceiling
	"M_Tram_Interior": [Color(0.85, 0.77, 0.6), 0.7, 0.0, Color(1.0, 0.66, 0.34), [0.0, 1.3, 2.6]],
	"M_Tram_Seat": [Color(0.32, 0.1, 0.07), 0.6, 0.0, Color(1.0, 0.55, 0.3), [0.0, 0.3, 0.55]],
	"M_Tram_People": [Color(0.05, 0.045, 0.045), 0.9, 0.0, Color(0, 0, 0), [0.0, 0.0, 0.0]],
	"M_Rail": [Color(0.55, 0.55, 0.56), 0.3, 0.9, Color(0, 0, 0), [0.0, 0.0, 0.0]],
}

var tram_xf: Transform3D  ## for tests
var rail_length_m: float = 0.0
var lods: int = 0
var catenary_spans: int = 0
var route_boards: int = 0


func _ready() -> void:
	var p: Node = get_parent()
	if p is CityBuilder and (p as CityBuilder).spread_build and not (p as CityBuilder).is_built:
		CityBuilder.after_built(self, _build)
	elif p != null and not p.is_node_ready():
		p.ready.connect(_build, CONNECT_ONE_SHOT)
	else:
		call_deferred("_build")


func _build() -> void:
	var track: Track = get_parent() as Track
	if track == null or track.length <= 0.0:
		return
	var preset: String = Settings.get_preset_id()
	var tod: String = String(track.get("time_of_day")) if track.get("time_of_day") != null else "night"
	var ti: int = {"day": 0, "sunset": 1}.get(tod, 2)
	var c: Vector3 = track.get_point_at(TRAM_S)
	var t: Vector3 = track.get_tangent_at(TRAM_S)
	t = Vector3(t.x, 0.0, t.z).normalized()
	var right := Vector3(-t.z, 0.0, t.x)
	tram_xf = Transform3D(Basis(t, Vector3.UP, right), c + right * TRAM_LAT + Vector3.UP * (SIDEWALK_LIFT_M + ROAD_CROWN_M + RAIL_LIFT_M))
	_add_lod(LOD0, "TramLOD0", 0.0, float(LOD0_END_M.get(preset, 65.0)), ti, false)
	_add_lod(LOD1, "TramLOD1", float(LOD0_END_M.get(preset, 65.0)), LOD1_END_M, ti, true)
	if ti == 2:
		_add_head_light()
	var body := StaticBody3D.new()
	body.name = "TramBody"
	body.collision_layer = PROPS_LAYER
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(13.0, 3.2, 2.4)
	cs.shape = box
	cs.position = Vector3(0.0, 1.9, 0.0)
	body.add_child(cs)
	body.transform = tram_xf
	add_child(body)
	for a: float in OBSTACLE_POINTS:
		var o: Node3D = OBSTACLE.new()
		o.name = "AIObstacle%d" % int(a)
		o.s = fposmod(TRAM_S + a, track.length)
		o.position = tram_xf.origin + tram_xf.basis.x * a
		o.add_to_group(AIDriver.STATIC_OBSTACLE_GROUP)
		add_child(o)
	await get_tree().physics_frame  # the road colliders are in the space from here on
	_build_rails(track, ti)
	_build_catenary(track)
	_add_route_boards(float(LOD0_END_M.get(preset, 65.0)), ti)
	print("[TAKSIM_TRAM] lods=%d rails_m=%.0f s=%.0f lat=%.1f preset=%s tod=%s" % [lods, rail_length_m, TRAM_S, TRAM_LAT, preset, tod])


## Taksim's hero light after dark (lead, NFS/Asphalt study): the tram front facing the oncoming field throws a warm
## tungsten beam down the rails, no shadow. One spot light, night only.
func _add_head_light() -> void:
	var sp := SpotLight3D.new()
	sp.name = "TramHeadLight"
	sp.light_color = Color(1.0, 0.86, 0.66)
	sp.light_energy = HEAD_LIGHT_ENERGY
	sp.spot_range = 38.0
	sp.spot_angle = 26.0
	sp.spot_attenuation = 0.8
	sp.shadow_enabled = false
	add_child(sp)
	var lamp: Vector3 = tram_xf * Vector3(-6.35, 1.32, 0.0)  # the -X end's headlamp (faces the start of the straight)
	sp.global_position = lamp
	sp.look_at(tram_xf * Vector3(-30.0, -1.2, 0.0), Vector3.UP)


func _add_lod(path: String, nm: String, begin: float, end: float, ti: int, far: bool) -> void:
	var scene: PackedScene = load(path) as PackedScene
	if scene == null:
		return
	var root: Node = scene.instantiate()
	var found: Array = root.find_children("*", "MeshInstance3D", true, false)
	if found.is_empty():
		root.free()
		return
	var src: MeshInstance3D = found[0]
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = src.mesh
	mi.transform = tram_xf * src.transform
	for i: int in mi.mesh.get_surface_count():
		var sm: Material = mi.mesh.surface_get_material(i)
		mi.set_surface_override_material(i, _material(sm.resource_name if sm != null else "", ti, far))
	mi.visibility_range_begin = begin
	mi.visibility_range_end = end
	mi.visibility_range_begin_margin = 6.0 if begin > 0.0 else 0.0
	mi.visibility_range_end_margin = 6.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	# sun shadow only: at night every shadowed street omni re-drew LOD0 (+128k prims on the High spot frame)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if begin == 0.0 and ti == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	root.free()
	lods += 1


func _material(mat_name: String, ti: int, far: bool = false) -> StandardMaterial3D:
	var look: Array = LOOK.get(mat_name, [Color(0.5, 0.5, 0.5), 0.6, 0.0, Color(0, 0, 0), [0.0, 0.0, 0.0]])
	var m := StandardMaterial3D.new()
	m.resource_name = mat_name
	m.albedo_color = look[0]
	m.roughness = float(look[1])
	m.metallic = float(look[2])
	m.vertex_color_use_as_albedo = mat_name != "M_Tram_Glass"  # baked AO
	var e: float = float((look[4] as Array)[ti])
	if e > 0.0:
		m.emission_enabled = true
		m.emission = look[3]
		m.emission_energy_multiplier = e
	if mat_name == "M_Tram_Red" or mat_name == "M_Tram_RedShade":
		# enamelled sheet: a satin base under a glossy clear coat, so close views get a crisp highlight over soft paint
		m.clearcoat_enabled = true
		m.clearcoat = 0.7
		m.clearcoat_roughness = 0.12
	if mat_name == "M_Tram_Glass":
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.metallic_specular = 0.45  # 0.8 mirrored the street over the lit interior: the windscreen read solid
		if far and ti > 0:
			# LOD1 has no interior: its glass carries the warm interior glow itself, so the windows stay lit past 60 m
			m.albedo_color = Color(0.3, 0.2, 0.1, 0.92)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.66, 0.34)
			m.emission_energy_multiplier = 2.2 if ti == 2 else 1.0
	return m


## Road surface height under p: the crowned road stands ~7 cm over the centre line at the gauge, so rails laid on the
## centre-line height sank under the setts (invisible on Low, where no mirror showed them). Ray on the world layer.
func _road_y(p: Vector3, fallback: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2.0, p - Vector3.UP * 2.0, ROAD_MASK)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
	return float((hit["position"] as Vector3).y) if not hit.is_empty() else fallback + ROAD_CROWN_M


## Two steel rails along the straight at the tram's gauge, readable on Low too (concept 03: two thin bright lines in the
## setts): per rail a dark flangeway groove on the gauge side, a dark worn steel head (pale 0.62 until 2026-12-14: it took
## the blue sky and read as two thick blue pipes), and down its middle a narrow polished
## running band that holds a faint sheen after dark (Low has no road mirror to show the rails' reflection). Vertex
## colour separates groove and head in one surface; the band is the second. One mesh, two draws.
func _build_rails(track: Track, ti: int) -> void:
	var steel := SurfaceTool.new()
	steel.begin(Mesh.PRIMITIVE_TRIANGLES)
	var band := SurfaceTool.new()
	band.begin(Mesh.PRIMITIVE_TRIANGLES)
	for g: float in [-RAIL_GAUGE_HALF, RAIL_GAUGE_HALF]:
		var inward: float = -signf(g)  # towards the track centre: the flangeway side
		# strips across the rail: [lateral from the rail centre, width, lift, colour or null for the band]
		var strips: Array = [
			[inward * (RAIL_W * 0.5 + GROOVE_W * 0.5), GROOVE_W, RAIL_LIFT_M + 0.006, Color(0.02, 0.02, 0.02), steel],
			[0.0, RAIL_W, RAIL_LIFT_M + 0.008, Color(0.12, 0.115, 0.11), steel],
			[0.0, BAND_W, RAIL_LIFT_M + 0.01, Color(1, 1, 1), band],
		]
		for st_def: Array in strips:
			var st: SurfaceTool = st_def[4]
			st.set_normal(Vector3.UP)
			st.set_color(st_def[3])
			var s: float = RAIL_S0
			var prev: Array = []
			while s <= RAIL_S1 + 0.01:
				var c: Vector3 = track.get_point_at(s)
				var t: Vector3 = track.get_tangent_at(s)
				t = Vector3(t.x, 0.0, t.z).normalized()
				var right := Vector3(-t.z, 0.0, t.x)
				var mid: Vector3 = c + right * (TRAM_LAT + g + float(st_def[0]))
				mid.y = _road_y(mid, c.y) + SIDEWALK_LIFT_M + float(st_def[2])
				var a: Vector3 = mid - right * float(st_def[1]) * 0.5
				var b: Vector3 = mid + right * float(st_def[1]) * 0.5
				if not prev.is_empty():
					for v: Vector3 in [prev[0], prev[1], b, prev[0], b, a]:
						st.add_vertex(v)
				prev = [a, b]
				s += RAIL_STEP_M
		rail_length_m += RAIL_S1 - RAIL_S0
	var mesh: ArrayMesh = steel.commit()
	band.commit(mesh)
	var head := StandardMaterial3D.new()
	head.resource_name = "M_Rail"
	head.vertex_color_use_as_albedo = true
	head.metallic_specular = 0.15  # steel that took the sky was a blue pipe by day
	head.roughness = 0.7
	if ti == 1:
		head.albedo_color = Color(1.0, 0.95, 0.86)
	head.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, head)
	var shine := StandardMaterial3D.new()
	shine.resource_name = "M_Rail_Band"
	shine.albedo_color = Color(0.4, 0.39, 0.37)
	shine.metallic_specular = 0.3
	shine.roughness = 0.4
	if ti == 1:  # the cool sunset fill painted the pale band as a blue line: dark worn steel
		shine.albedo_color = Color(0.24, 0.225, 0.2)
		shine.metallic_specular = 0.1
	shine.cull_mode = BaseMaterial3D.CULL_DISABLED
	var glow: float = float(BAND_GLOW[ti])
	if glow > 0.0:
		shine.emission_enabled = true
		shine.emission = Color(0.85, 0.82, 0.78)
		shine.emission_energy_multiplier = glow
	mesh.surface_set_material(1, shine)
	var mi := MeshInstance3D.new()
	mi.name = "Rails"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## The overhead line over the rails: one contact wire zig-zagging between span wires that hang from rosettes on the
## facades every SPAN_M (concept 03 reads the tram line by it). Crossed thin ribbons in one mesh, one draw, no shadow.
func _build_catenary(track: Track) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dressing: Node = get_parent().get_node_or_null("Dressing")
	var half: float = track.width * 0.5
	var prev: Vector3 = Vector3.INF
	var s: float = RAIL_S0
	while s <= RAIL_S1 + 0.01:
		var c: Vector3 = track.get_point_at(s)
		var t: Vector3 = track.get_tangent_at(s)
		t = Vector3(t.x, 0.0, t.z).normalized()
		var right := Vector3(-t.z, 0.0, t.x)
		var u: float = fposmod(s - RAIL_S0, SPAN_M) / SPAN_M  # 0 at a span, 1 at the next
		var k: int = int((s - RAIL_S0) / SPAN_M)
		var stagger: float = WIRE_STAGGER_M * (1.0 - 2.0 * u) * (1.0 if k % 2 == 0 else -1.0)
		var p: Vector3 = c + right * (TRAM_LAT + stagger) + Vector3.UP * (WIRE_H_M - 0.06 * sin(PI * u))
		if prev != Vector3.INF:
			_ribbon(st, prev, p, WIRE_W)
		if u < 0.001 or u > 0.999:
			# span: rosette on each facade, wire down to a hanger over the contact wire
			var hang: Vector3 = p + Vector3.UP * SPAN_RISE_M
			_ribbon(st, hang, p, WIRE_W * 0.8)
			for side: int in 2:
				var sgn: float = -1.0 if side == 0 else 1.0
				var anchor: Vector3 = c + right * sgn * (half + 4.2)
				if dressing != null:
					var f: Array = dressing.call("_front_near", side, s, 8.0)
					if not f.is_empty():
						var fp: Vector3 = f[2]
						if (fp - c).dot(right) * sgn > 0.0:
							anchor = fp
				anchor.y = c.y + SPAN_ANCHOR_H_M
				_ribbon(st, anchor, hang, WIRE_W * 0.8)
				_rosette(st, anchor, (c - anchor) * Vector3(1, 0, 1))
		prev = p
		s += RAIL_STEP_M
	var mesh: ArrayMesh = st.commit()
	var m := StandardMaterial3D.new()
	m.resource_name = "M_Catenary"
	m.albedo_color = Color(0.05, 0.05, 0.055)
	m.metallic = 0.7
	m.roughness = 0.35
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, m)
	var mi := MeshInstance3D.new()
	mi.name = "Catenary"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	catenary_spans = int((RAIL_S1 - RAIL_S0) / SPAN_M) + 1


## Two crossed quads from a to b: reads as a wire from the side and from below.
func _ribbon(st: SurfaceTool, a: Vector3, b: Vector3, w: float) -> void:
	var d: Vector3 = (b - a).normalized()
	var side: Vector3 = d.cross(Vector3.UP)
	if side.length() < 0.01:
		side = Vector3.RIGHT
	side = side.normalized() * w * 0.5
	var up: Vector3 = side.cross(d).normalized() * w * 0.5
	for o: Vector3 in [side, up]:
		st.set_normal((o.cross(d)).normalized())
		for v: Vector3 in [a - o, a + o, b + o, a - o, b + o, b - o]:
			st.add_vertex(v)


## Wall rosette: a small dark plate on the facade where a span wire is anchored.
func _rosette(st: SurfaceTool, at: Vector3, inward: Vector3) -> void:
	var n: Vector3 = inward.normalized()
	var a: Vector3 = n.cross(Vector3.UP).normalized() * 0.14
	var b: Vector3 = Vector3.UP * 0.14
	var c: Vector3 = at + n * 0.06
	st.set_normal(n)
	for v: Vector3 in [c - a - b, c + a - b, c + a + b, c - a - b, c + a + b, c - a + b]:
		st.add_vertex(v)


## Route boards at both ends: dark lettering on the lit destination board, place names and our own route number.
func _add_route_boards(end_m: float, ti: int) -> void:
	for sgn: float in [-1.0, 1.0]:
		var l := Label3D.new()
		l.name = "RouteBoard%d" % int(sgn)
		l.text = ROUTE_TEXT
		l.font = BOARD_FONT
		l.font_size = 64
		l.pixel_size = 0.0018
		l.modulate = Color(0.12, 0.06, 0.03) if ti > 0 else Color(0.08, 0.06, 0.05)
		l.outline_size = 10  # same colour as the letters: a bolder stroke so the place names read at 20 m
		l.outline_modulate = l.modulate
		l.shaded = false
		l.double_sided = false
		l.no_depth_test = false
		l.fixed_size = false
		l.visibility_range_end = end_m
		# face out of the board: local +X end looks along +X
		var out: Vector3 = tram_xf.basis.x.normalized() * sgn
		var pos: Vector3 = tram_xf * Vector3(sgn * (BOARD_X_M + 0.004), BOARD_Z_M, 0.0)
		l.transform = Transform3D(Basis.looking_at(-out, Vector3.UP), pos)
		add_child(l)
		route_boards += 1

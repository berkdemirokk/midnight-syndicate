extends RefCounted
## STREET EMPIRE garage showroom (owner reference board 2026-11-28): a high-rise car gallery at dusk.
## - floor-to-ceiling glass on a 11 m ring with slim dark mullions and a transom; through it the Istanbul night skyline
##   photo (assets/world/far_photo/far_city_night.jpg) on a far ring, so it parallaxes like a real view;
## - one polished concrete wall section carrying the STREET EMPIRE sign and a red light column;
## - a mezzanine (second storey) on both flanks of the sign wall: slab, glass balustrade, handrail, red cove line, steel
##   columns; steel fins and ceiling beams (all steel in one merged mesh), big rectangular ceiling light panels with
##   real spot lights and a wall wash;
## - dark ceiling with large soft light panels (the long highlights on the paint);
## - polished concrete floor (ShowroomSet floor shader with the concrete picture, planar mirror on Medium/High);
## - the turntable: satin top, chrome lip and a glowing racing-red ring on the floor around it.
## Built in code from Mobile-renderer features. Everything is added under `parent`.

const SHOWROOM_SET: Script = preload("res://world/garage_set/showroom_set.gd")
const CITY_PHOTO: String = "res://assets/world/far_photo/far_city_night.jpg"
const CONCRETE: String = "res://assets/textures/cc0/brushed_concrete_03/basecolor.jpg"  ## CC0 Poly Haven, polished floor
const WALL_PANELS: String = "res://assets/textures/cc0/concrete_wall_006/basecolor.jpg"  ## CC0 Poly Haven, sign wall: smooth board-formed concrete (the corrugated panels read as a shutter)
const GLASS_R: float = 11.0
const CITY_R: float = 60.0
const ROOM_H: float = 6.4
const MULLION_STEP_RAD: float = 0.21  ## about 2.3 m apart on the glass ring
const SIGN_ANGLE: float = 0.80  ## direction (atan2 x, z) of the sign wall: straight behind the car in the overview shot
const SIGN_HALF_RAD: float = 0.36
const RED: Color = Color(0.941, 0.267, 0.196)
const PANEL_COLOUR: Color = Color(1.0, 0.97, 0.93)
const WALL_NORMAL: String = "res://assets/textures/cc0/concrete_wall_006/normal.jpg"
const WALL_ROUGH: String = "res://assets/textures/cc0/concrete_wall_006/roughness.jpg"
const DADO: String = "res://assets/textures/cc0/concrete_tile_facade/"  ## CC0 Poly Haven, graphite wall panels under the glass
const MEZZ_Y: float = 3.1  ## underside of the second-floor slab
const MEZZ_R: float = 7.4  ## the slab's free edge; it runs out to the glass
const MEZZ_GAP_RAD: float = 0.40  ## clear of the sign wall on each side
const MEZZ_SPAN_RAD: float = 1.55
const WAINSCOT_H: float = 1.05  ## graphite panel wall under the window band


static func build(parent: Node3D, floor_material: ShaderMaterial, turntable_r: float, plate_y: float) -> void:
	_floor(floor_material)
	_city(parent)
	_glass_frame(parent)
	_wainscot(parent)
	_sign_wall(parent)
	_ceiling(parent)
	_mezzanine(parent)
	_structure(parent)
	_spot_lights(parent)
	_turntable_glow(parent, turntable_r, plate_y)


## Polished concrete: the concrete picture under the showroom gloss.
static func _floor(m: ShaderMaterial) -> void:
	if ResourceLoader.exists(CONCRETE):
		m.set_shader_parameter("concrete_tex", load(CONCRETE))
		m.set_shader_parameter("concrete_on", 1.0)
		m.set_shader_parameter("concrete_tile_m", 3.0)
		m.set_shader_parameter("concrete_gain", 0.13)  # dark polished concrete: a hint of texture, not a sandy car park
	m.set_shader_parameter("roughness_base", 0.34)  # polished concrete, not a mirror: the softboxes smear, the car reads soft in it
	m.set_shader_parameter("rough_var", 0.22)  # trowel and slab variation from the concrete picture: some patches duller than others
	m.set_shader_parameter("reflection_strength", 0.5)
	m.set_shader_parameter("reflection_smear", 0.016)
	m.set_shader_parameter("pool_radius", 5.0)
	m.set_shader_parameter("fade_start", 9.0)
	m.set_shader_parameter("fade_end", GLASS_R + 1.0)
	m.set_shader_parameter("fade_colour", Color(0.03, 0.03, 0.04))


static func _unshaded(col: Color, tex: Texture2D = null) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	m.albedo_texture = tex
	m.disable_fog = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Inward-facing cylinder band: radius r, from y0 to y1, angles a0..a1, u repeats `u_repeat` times over 2 pi.
static func _band(r: float, y0: float, y1: float, a0: float, a1: float, segments: int, u_repeat: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in segments:
		var t0: float = lerpf(a0, a1, float(i) / float(segments))
		var t1: float = lerpf(a0, a1, float(i + 1) / float(segments))
		var p00 := Vector3(sin(t0) * r, y0, cos(t0) * r)
		var p10 := Vector3(sin(t1) * r, y0, cos(t1) * r)
		var p01 := Vector3(sin(t0) * r, y1, cos(t0) * r)
		var p11 := Vector3(sin(t1) * r, y1, cos(t1) * r)
		var u0: float = t0 / TAU * u_repeat
		var u1: float = t1 / TAU * u_repeat
		for v: Array in [[p00, Vector2(u0, 1.0)], [p10, Vector2(u1, 1.0)], [p11, Vector2(u1, 0.0)],
				[p00, Vector2(u0, 1.0)], [p11, Vector2(u1, 0.0)], [p01, Vector2(u0, 0.0)]]:
			st.set_uv(v[1])
			st.add_vertex(v[0])
	return st.commit()


## The skyline photo on a far ring: city lights below eye level, dusk sky above, as from a high floor.
static func _city(parent: Node3D) -> void:
	var tex: Texture2D = load(CITY_PHOTO) as Texture2D if ResourceLoader.exists(CITY_PHOTO) else null
	var mi := MeshInstance3D.new()
	mi.name = "CityView"
	mi.mesh = _band(CITY_R, -17.0, 14.4, 0.0, TAU, 96, 6.0)  # 60 deg per copy at the photo's 2:1: skyline just below eye level
	mi.material_override = _unshaded(Color(0.70, 0.71, 0.74), tex)  # seen through tinted glazing: soft exterior light behind the car, not a poster
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 1
	parent.add_child(mi)


static func _box(parent: Node3D, nm: String, size: Vector3, pos: Vector3, yaw: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Slim dark mullions round the glass ring (skipped behind the sign wall), a transom and a floor sill.
static func _glass_frame(parent: Node3D) -> void:
	var frame := StandardMaterial3D.new()
	frame.albedo_color = Color(0.03, 0.032, 0.036)
	frame.metallic = 0.6
	frame.roughness = 0.35
	var root := Node3D.new()
	root.name = "GlassFrame"
	parent.add_child(root)
	var a: float = 0.0
	var n: int = 0
	while a < TAU - 0.001:
		if absf(wrapf(a - SIGN_ANGLE, -PI, PI)) > SIGN_HALF_RAD + 0.05:
			_box(root, "Mullion%d" % n, Vector3(0.12, ROOM_H, 0.16), Vector3(sin(a) * GLASS_R, ROOM_H * 0.5, cos(a) * GLASS_R), a, frame)
			n += 1
		a += MULLION_STEP_RAD
	var sill := MeshInstance3D.new()
	sill.name = "Sill"
	sill.mesh = _band(GLASS_R - 0.05, 0.0, 0.22, 0.0, TAU, 96, 1.0)
	sill.material_override = frame
	root.add_child(sill)
	var transom := MeshInstance3D.new()
	transom.name = "Transom"
	transom.mesh = _band(GLASS_R - 0.05, ROOM_H - 0.5, ROOM_H, 0.0, TAU, 96, 1.0)
	transom.material_override = frame
	root.add_child(transom)


## Polished concrete wall section with the STREET EMPIRE sign (brand face, red blade) and a red light column.
static func _sign_wall(parent: Node3D) -> void:
	var wall := StandardMaterial3D.new()
	wall.albedo_color = Color(0.42, 0.42, 0.44)  # smooth architectural concrete, lit by the wall wash: not a flat dark slab
	wall.roughness = 0.6
	if ResourceLoader.exists(WALL_PANELS):
		wall.albedo_texture = load(WALL_PANELS) as Texture2D
		wall.uv1_scale = Vector3(1.6, 1.4, 1.0)
	if ResourceLoader.exists(WALL_NORMAL):
		wall.normal_enabled = true
		wall.normal_texture = load(WALL_NORMAL) as Texture2D
		wall.normal_scale = 0.6
	if ResourceLoader.exists(WALL_ROUGH):
		wall.roughness_texture = load(WALL_ROUGH) as Texture2D
	var r: float = GLASS_R - 0.4
	var width: float = 2.0 * r * sin(SIGN_HALF_RAD)
	var c := Vector3(sin(SIGN_ANGLE) * r, ROOM_H * 0.5, cos(SIGN_ANGLE) * r)
	var w: MeshInstance3D = _box(parent, "SignWall", Vector3(width, ROOM_H, 0.4), c, SIGN_ANGLE, wall)
	var inward: Vector3 = -Vector3(sin(SIGN_ANGLE), 0.0, cos(SIGN_ANGLE))
	var face: Vector3 = c + inward * 0.22
	var basis := Basis.looking_at(-inward, Vector3.UP)  # Label3D faces +Z: point +Z into the room
	if not MSTheme.phone:  # the phone HUD carries its own STREET EMPIRE logo top left: a second one on the wall sits under the stats and tabs
		_sign_labels(parent, basis, face)
	# Racing-red reveal at the wall's left edge, floor to ceiling: anodised metal in a shadow gap, lit by the room, not a
	# glowing tube (the unshaded column tone-mapped to orange neon).
	var edge: Vector3 = c + basis.x * (width * 0.5 - 0.15) + inward * 0.22
	var col := _box(parent, "RedColumn", Vector3(0.05, ROOM_H, 0.05), Vector3(edge.x, ROOM_H * 0.5, edge.z), SIGN_ANGLE, _anodised_red())
	col.layers = 1
	w.layers = 1


static func _sign_labels(parent: Node3D, basis: Basis, face: Vector3) -> void:
	var sign := Label3D.new()
	sign.name = "BrandSign"
	sign.text = "STREET EMPIRE"
	sign.font = MSTheme.font("slant")
	sign.font_size = 160
	sign.pixel_size = 0.0030  # smaller: the sign is a feature of the wall, not the picture
	sign.outline_size = 0
	sign.modulate = Color(1.1, 1.1, 1.1)  # a touch over white so the glow lifts it like a backlit sign
	sign.shaded = false
	parent.add_child(sign)
	sign.transform = Transform3D(basis, face + Vector3(0.0, -1.3, 0.0))  # lowered into the gap between the top bar and the roof of the fitted car (at -0.45 it sat behind the view tabs)
	var tag := Label3D.new()
	tag.name = "BrandTagline"
	tag.text = "R U L E   T H E   C I T Y"
	tag.font = MSTheme.font("tracked")
	tag.font_size = 64
	tag.pixel_size = 0.0024
	tag.outline_size = 0
	tag.modulate = MSTheme.TITANIUM
	tag.shaded = false
	parent.add_child(tag)
	tag.transform = Transform3D(basis, face + Vector3(0.0, -1.85, 0.0))


## Dark ceiling and four large soft light panels over the car.
static func _ceiling(parent: Node3D) -> void:
	var ceil := MeshInstance3D.new()
	ceil.name = "Ceiling"
	var pm := PlaneMesh.new()
	pm.size = Vector2(GLASS_R * 2.0, GLASS_R * 2.0)
	pm.flip_faces = true
	ceil.mesh = pm
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color(0.05, 0.05, 0.055)
	cm.roughness = 0.8
	ceil.material_override = cm
	ceil.position.y = ROOM_H
	ceil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ceil)
	for i: int in 4:
		var x: float = -1.7 if i % 2 == 0 else 1.7
		var z: float = -1.6 if i < 2 else 1.6
		var p: MeshInstance3D = SHOWROOM_SET.softbox(Vector3(x, ROOM_H - 0.02, z), Vector2(2.8, 2.6), Vector3.DOWN, PANEL_COLOUR, 2.2)
		p.name = "CeilingPanel%d" % i
		p.layers = SHOWROOM_SET.NO_PROBE_LAYER_BIT  # in the room and the floor mirror; the paint mirrors the garage's soft ceiling strips instead
		parent.add_child(p)
	# large rectangular light panels in a grid down the view axis (behind the car), each in a thin steel frame
	var u := Vector3(sin(SIGN_ANGLE), 0.0, cos(SIGN_ANGLE))  ## along the view
	var side := Vector3(u.z, 0.0, -u.x)
	var steel: SurfaceTool = _steel_tool()
	var glow := SurfaceTool.new()
	glow.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ti: int in 3:
		for li: int in 2:
			var c: Vector3 = u * (2.6 + 3.1 * ti) + side * (-2.8 if li == 0 else 2.8)
			var basis := Basis(Vector3.UP, SIGN_ANGLE)
			_append_box(glow, Vector3(c.x, ROOM_H - 0.04, c.z), Vector3(2.1, 0.04, 2.5), basis)
			_append_box(steel, Vector3(c.x, ROOM_H - 0.07, c.z), Vector3(2.3, 0.08, 2.7), basis)
	_commit(parent, "LightGrid", glow, _unshaded(Color(2.2, 2.15, 2.0)), SHOWROOM_SET.NO_PROBE_LAYER_BIT)  # its hard-edged boxes drew clipped white patches on the hood through the probe
	_commit(parent, "LightGridFrames", steel, _steel_material(), 1)


## Glowing red ring on the floor round the turntable and a chrome lip on its edge.
static func _turntable_glow(parent: Node3D, r: float, plate_y: float) -> void:
	var ring := MeshInstance3D.new()
	ring.name = "TurntableGlow"
	var tor := TorusMesh.new()
	tor.inner_radius = r + 0.10
	tor.outer_radius = r + 0.135
	tor.rings = 128
	tor.ring_segments = 8
	ring.mesh = tor
	ring.material_override = _anodised_red()  # lit metal inlay, not a glowing ring: the brand red without bloom
	ring.scale = Vector3(1.0, 0.35, 1.0)
	ring.position.y = 0.012
	ring.layers = 1
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ring)
	var lip := MeshInstance3D.new()
	lip.name = "TurntableLip"
	var lt := TorusMesh.new()
	lt.inner_radius = r - 0.02
	lt.outer_radius = r + 0.03
	lt.rings = 128
	lt.ring_segments = 8
	lip.mesh = lt
	var chrome := StandardMaterial3D.new()
	chrome.albedo_color = Color(0.75, 0.76, 0.78)
	chrome.metallic = 1.0
	chrome.roughness = 0.12
	lip.material_override = chrome
	lip.scale = Vector3(1.0, 1.2, 1.0)
	lip.position.y = plate_y - 0.01
	lip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(lip)


static func _steel_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.07, 0.075, 0.085)
	m.metallic = 0.75
	m.roughness = 0.38
	return m


static func _steel_tool() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


## Adds a box (centre, size, orientation) to a SurfaceTool: many boxes become one mesh and one draw call.
static func _append_box(st: SurfaceTool, centre: Vector3, size: Vector3, basis: Basis) -> void:
	var bm := BoxMesh.new()
	bm.size = size
	st.append_from(bm, 0, Transform3D(basis, centre))


static func _commit(parent: Node3D, nm: String, st: SurfaceTool, mat: Material, layers: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.layers = layers
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Flat ring segment at height y between radii r0 and r1, angles a0..a1; normal up (or down when `down`).
static func _annulus(r0: float, r1: float, y: float, a0: float, a1: float, segments: int, down: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.DOWN if down else Vector3.UP)
	for i: int in segments:
		var t0: float = lerpf(a0, a1, float(i) / float(segments))
		var t1: float = lerpf(a0, a1, float(i + 1) / float(segments))
		var a := Vector3(sin(t0) * r0, y, cos(t0) * r0)
		var b := Vector3(sin(t1) * r0, y, cos(t1) * r0)
		var c := Vector3(sin(t1) * r1, y, cos(t1) * r1)
		var d := Vector3(sin(t0) * r1, y, cos(t0) * r1)
		for v: Vector3 in [a, c, b, a, d, c]:
			st.set_uv(Vector2(v.x, v.z))
			st.add_vertex(v)
	return st.commit()


static func _mesh(parent: Node3D, nm: String, mesh: Mesh, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 1
	parent.add_child(mi)


## Second storey on both flanks of the sign wall: slab with a red cove line, glass balustrade, handrail, steel columns.
static func _mezzanine(parent: Node3D) -> void:
	var root := Node3D.new()
	root.name = "Mezzanine"
	parent.add_child(root)
	var slab_mat := StandardMaterial3D.new()
	slab_mat.albedo_color = Color(0.2, 0.2, 0.21)
	slab_mat.roughness = 0.5
	slab_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if ResourceLoader.exists(CONCRETE):
		slab_mat.albedo_texture = load(CONCRETE) as Texture2D
		slab_mat.uv1_scale = Vector3(0.3, 0.3, 1.0)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.55, 0.75, 0.9, 0.16)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var steel: StandardMaterial3D = _steel_material()
	steel.cull_mode = BaseMaterial3D.CULL_DISABLED
	var posts: SurfaceTool = _steel_tool()
	for sgn: float in [-1.0, 1.0]:
		var a0: float = SIGN_ANGLE + sgn * MEZZ_GAP_RAD
		var a1: float = SIGN_ANGLE + sgn * (MEZZ_GAP_RAD + MEZZ_SPAN_RAD)
		var lo: float = minf(a0, a1)
		var hi: float = maxf(a0, a1)
		var tag: String = "L" if sgn < 0.0 else "R"
		_mesh(root, "Slab" + tag, _annulus(MEZZ_R, GLASS_R - 0.05, MEZZ_Y + 0.3, lo, hi, 24, false), slab_mat)
		_mesh(root, "Under" + tag, _annulus(MEZZ_R, GLASS_R - 0.05, MEZZ_Y, lo, hi, 24, true), slab_mat)
		_mesh(root, "Edge" + tag, _band(MEZZ_R, MEZZ_Y, MEZZ_Y + 0.3, lo, hi, 24, 1.0), slab_mat)
		_mesh(root, "Cove" + tag, _band(MEZZ_R - 0.02, MEZZ_Y - 0.03, MEZZ_Y + 0.0, lo, hi, 24, 1.0), _unshaded(Color(1.05, 1.0, 0.94)))  # soft white LED line under the slab edge, no red neon
		_mesh(root, "Glass" + tag, _band(MEZZ_R + 0.1, MEZZ_Y + 0.3, MEZZ_Y + 1.4, lo, hi, 24, 1.0), glass)
		_mesh(root, "Rail" + tag, _band(MEZZ_R + 0.1, MEZZ_Y + 1.4, MEZZ_Y + 1.48, lo, hi, 24, 1.0), steel)
		_mesh(root, "Beam" + tag, _band(MEZZ_R - 0.06, MEZZ_Y - 0.28, MEZZ_Y, lo, hi, 24, 1.0), steel)
		var a: float = lo
		while a <= hi + 0.001:  # balustrade posts; no floor columns (the orbit camera sweeps through that radius), the slab is a cantilever on its steel beam
			var p := Vector3(sin(a) * (MEZZ_R + 0.1), MEZZ_Y + 0.85, cos(a) * (MEZZ_R + 0.1))
			_append_box(posts, p, Vector3(0.07, 1.1, 0.07), Basis(Vector3.UP, a))
			a += 0.36
	_commit(root, "Posts", posts, steel, 1)


## Steel fins in front of the sign wall (each with a warm slot light beside it) and cross beams under the ceiling.
static func _structure(parent: Node3D) -> void:
	var steel: SurfaceTool = _steel_tool()
	var glow: SurfaceTool = _steel_tool()
	var r: float = GLASS_R - 0.4
	var inward := Vector3(-sin(SIGN_ANGLE), 0.0, -cos(SIGN_ANGLE))
	var along := Vector3(cos(SIGN_ANGLE), 0.0, -sin(SIGN_ANGLE))
	var c := Vector3(sin(SIGN_ANGLE) * r, 0.0, cos(SIGN_ANGLE) * r)
	var basis := Basis(Vector3.UP, SIGN_ANGLE)
	for off: float in [-2.5, 2.5]:  # clear of the sign lettering (about 1.5 m either side of the centre)
		var base: Vector3 = c + along * off + inward * 0.4
		_append_box(steel, base + Vector3(0.0, ROOM_H * 0.5, 0.0), Vector3(0.1, ROOM_H, 0.3), basis)
		_append_box(glow, base + along * 0.2 + Vector3(0.0, ROOM_H * 0.5, 0.0), Vector3(0.03, ROOM_H - 0.8, 0.04), basis)
	for ti: int in 4:  # cross beams across the ceiling, perpendicular to the view
		var cc := Vector3(sin(SIGN_ANGLE), 0.0, cos(SIGN_ANGLE)) * (1.0 + 3.1 * ti)
		_append_box(steel, Vector3(cc.x, ROOM_H - 0.3, cc.z), Vector3(2.0 * GLASS_R - 2.0, 0.5, 0.22), basis)
	_commit(parent, "WallFins", steel, _steel_material(), 1)
	# dim warm slot, not a white tube: at 1.2 unshaded it clipped to a hard white line behind the car wing (q85 review)
	_commit(parent, "FinGlow", glow, _unshaded(Color(0.40, 0.34, 0.26)), 1 | SHOWROOM_SET.MIRROR_LAYER_BIT)


## Two real spot lights from the ceiling panels onto the car, one wash on the sign wall. Shadowless: the Mobile
## renderer shadow-maps only the directional key.
static func _spot_lights(parent: Node3D) -> void:
	var u := Vector3(sin(SIGN_ANGLE), 0.0, cos(SIGN_ANGLE))
	var side := Vector3(u.z, 0.0, -u.x)
	for sgn: float in [-1.0, 1.0]:
		var sp := SpotLight3D.new()
		sp.name = "PanelSpot%s" % ("L" if sgn < 0.0 else "R")
		sp.light_color = Color(1.0, 0.96, 0.9)
		sp.light_energy = 3.5
		sp.light_specular = 0.0  # diffuse only: its glint ran as a white streak along the hood stripe and over every panel ripple (front view)
		sp.spot_range = 12.0
		sp.spot_angle = 32.0
		sp.shadow_enabled = false
		parent.add_child(sp)
		sp.position = u * 1.5 + side * (2.8 * sgn) + Vector3(0.0, ROOM_H - 0.3, 0.0)
		sp.look_at(Vector3(0.0, 0.5, 0.0), Vector3.UP)
	var wash := SpotLight3D.new()
	wash.name = "WallWash"
	wash.light_color = Color(1.0, 0.9, 0.8)
	wash.light_energy = 5.0
	wash.spot_range = 12.0
	wash.spot_angle = 48.0
	wash.shadow_enabled = false
	parent.add_child(wash)
	wash.position = u * 4.0 + Vector3(0.0, ROOM_H - 0.3, 0.0)
	wash.look_at(u * (GLASS_R - 0.5) + Vector3(0.0, 2.2, 0.0), Vector3.UP)
	var rim := SpotLight3D.new()
	rim.name = "RimBack"
	rim.light_color = Color(0.92, 0.95, 1.0)
	rim.light_energy = 4.0
	rim.light_specular = 0.0  # the edge it draws is its diffuse; the glint was a second hot spot on the roof and deck
	rim.spot_range = 9.0  # rim only: it stops before the floor in front of the car
	rim.spot_angle = 30.0
	rim.shadow_enabled = false
	parent.add_child(rim)
	rim.position = u * 5.2 + Vector3(0.0, 3.0, 0.0)
	rim.look_at(Vector3(0.0, 0.7, 0.0), Vector3.UP)


## Racing red as a material, not a light: satin anodised metal. The one brand accent in the room.
static func _anodised_red() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.62, 0.06, 0.05)
	m.metallic = 0.55
	m.roughness = 0.32
	return m


## Graphite wall panels below the glass, all round the ring (not behind the sign wall): the glass becomes a window band
## over a solid wall with panel reveals, as in a car-maker gallery, and the floor meets a wall instead of a photo.
## One mesh, one draw: band face plus a thin steel cap and a dark shadow reveal every panel.
static func _wainscot(parent: Node3D) -> void:
	var wall := StandardMaterial3D.new()
	wall.albedo_color = Color(0.55, 0.56, 0.6)  # the picture is already graphite
	wall.roughness = 0.6
	if ResourceLoader.exists(DADO + "basecolor.jpg"):
		wall.albedo_texture = load(DADO + "basecolor.jpg") as Texture2D
		wall.normal_enabled = true
		wall.normal_texture = load(DADO + "normal.jpg") as Texture2D
		wall.normal_scale = 0.7
		wall.roughness_texture = load(DADO + "roughness.jpg") as Texture2D
	wall.cull_mode = BaseMaterial3D.CULL_DISABLED
	var a0: float = SIGN_ANGLE + SIGN_HALF_RAD
	var a1: float = SIGN_ANGLE - SIGN_HALF_RAD + TAU
	var st := SurfaceTool.new()
	st.create_from(_band(GLASS_R - 0.12, 0.0, WAINSCOT_H, a0, a1, 80, 26.0), 0)
	st.generate_normals()  # _band has none; the double-sided material flips them for the face the room sees
	st.generate_tangents()
	_mesh(parent, "Wainscot", st.commit(), wall)
	var trim: SurfaceTool = _steel_tool()
	var a: float = a0
	while a < a1:
		var p := Vector3(sin(a) * (GLASS_R - 0.16), WAINSCOT_H * 0.5, cos(a) * (GLASS_R - 0.16))
		_append_box(trim, p, Vector3(0.025, WAINSCOT_H, 0.03), Basis(Vector3.UP, a))
		a += 0.105
	var steel: StandardMaterial3D = _steel_material()
	_commit(parent, "WainscotReveals", trim, steel, 1)
	var cap := MeshInstance3D.new()
	cap.name = "WainscotCap"
	cap.mesh = _annulus(GLASS_R - 0.2, GLASS_R - 0.05, WAINSCOT_H, a0, a1, 80, false)
	cap.material_override = steel
	cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(cap)

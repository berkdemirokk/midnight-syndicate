extends RefCounted
## The garage space: STREET EMPIRE's hidden street-racing hub, an old industrial workshop under Istanbul (art direction
## 2026-12-12). Raw cast concrete and steel, a half-open roll-up shutter onto the night city, a tool bay with a bench, a
## sticker-bombed locker and a roll cart, a tyre rack, a tea corner, a two-post lift with a car on it, hanging work lamps and
## fluorescent tubes. Built once as a handful of merged meshes (one draw per material), in a shell turned so the back wall
## faces the overview camera. The car stands at the origin on the turntable the garage scene builds.

const CITY_PHOTO: String = "res://assets/world/far_photo/garage_skyline_night.jpg"
const SIGN_TEX: String = "res://assets/world/istanbul_dolapdere/dd_service_sign.png"  ## "YOKUSBASI OTO SERVIS" board, the Dolapdere kit's
const DECALS: String = "res://assets/world/istanbul_dolapdere/dd_decals.png"  ## sticker and spray-tag atlas, 4 x 2 cells
const PEGBOARD: String = "res://assets/world/garage/pegboard_holes.png"
const FONT: String = "res://assets/branding/fonts/Anton-Regular.ttf"
const TEX: String = "res://assets/textures/cc0/"  ## CC0 Poly Haven sets: basecolor, normal, roughness
const ROOM_HALF_W: float = 10.5
const ROOM_BACK: float = 10.5  ## the back wall's distance behind the car (-Z)
const ROOM_FRONT: float = 11.0
const ROOM_H: float = 5.3
const ROOM_TURN: float = 3.833 + 0.5  ## faces the shell's back wall away from the overview camera
const BAY_X: float = -1.65  ## roll-up shutter bay on the back wall: centre x, opening width and height
const BAY_W: float = 4.4
const BAY_H: float = 2.7
const SHUTTER_LOW: float = 2.2  ## the lower edge of the half-raised shutter
const SIGN_X: float = 2.6  ## the OTO SERVIS board: over the locker, below the HUD's top row on phone and desktop (round 5 red team)
const SIGN_Y: float = 1.28
const SIGN_W: float = 1.15
const BENCH_X: float = 5.0  ## the workbench on the back wall
const LIFT_AT: Vector3 = Vector3(6.2, 0.0, -7.8)  ## against the right wall, in a side bay out of the back-wall sightline  ## two-post lift: centre on the floor
const LIFT_UP: float = 1.35
const LIFT_CAR: String = "bosfor_sahil"
const AMBER: Color = Color(1.0, 0.97, 0.92)  ## the work lamps' LED white (about 5300 K); garage v2 keeps colour for visible sources only
const WINDOW_LIT: Color = Color(1.0, 0.68, 0.34)  ## lit windows of the street outside
const TUBE: Color = Color(1.0, 0.98, 0.94)

const OIL_BLOBS: Array = [[Vector3(0.3, 0, -1.3), Vector2(0.45, 0.7)], [Vector3(-1.2, 0, -2.5), Vector2(0.8, 0.3)], [Vector3(0.9, 0, 1.9), Vector2(0.5, 0.35)]]  ## the few oil stains near the car (world frame); the floor shader also makes them glossy
const BOARD_GROUP: StringName = &"wall_board"  ## signs, painted boards and lettering: tests keep them clear of the HUD text

static var _lo: bool = false


static func build(parent: Node3D, floor_material: ShaderMaterial, _unused_r: float = 0.0, _unused_y: float = 0.0) -> void:
	_lo = Settings.get_preset_id() == "low"
	_floor(floor_material)
	var shell := Node3D.new()
	shell.name = "ShowroomShell"
	shell.rotation.y = ROOM_TURN
	parent.add_child(shell)
	_walls(shell)
	_wall_relief(shell)
	_columns_and_beams(shell)
	_side_walls(shell)
	_shutter_bay(shell)
	_tool_bay(shell)
	_tyre_and_tea_corner(shell)
	_lift(shell)
	_background_bay(shell)
	_floor_props(shell)
	_floor_marks(shell)
	_ceiling(shell)
	_lights(shell)
	_floor_wear(parent)
	_ceiling_services(shell)


static func _floor(m: ShaderMaterial) -> void:
	var tex: String = TEX + "dirty_concrete/basecolor.jpg"  # Poly Haven CC0, already in ASSET_MANIFEST.json
	if ResourceLoader.exists(tex):
		m.set_shader_parameter("concrete_tex", load(tex))
		m.set_shader_parameter("concrete_normal", load(TEX + "dirty_concrete/normal.jpg"))
		m.set_shader_parameter("concrete_rough", load(TEX + "dirty_concrete/roughness.jpg"))
		m.set_shader_parameter("concrete_on", 1.0)
		m.set_shader_parameter("concrete_tile_m", 2.2)  # 3 m a tile in world space, with a second, larger sample breaking the repeat
		m.set_shader_parameter("concrete_gain", 0.24)  # dark weathered concrete, about 0.2 linear
		m.set_shader_parameter("light_pool_r", 5.5)
		m.set_shader_parameter("light_pool_floor", 0.22)
		m.set_shader_parameter("concrete_tint", Vector3(0.85, 0.9, 1.0))
		m.set_shader_parameter("concrete_normal_strength", 0.45)
	m.set_shader_parameter("roughness_base", 0.55)  # plain matte concrete; glossy only under the car and in the oil patches
	m.set_shader_parameter("rough_var", 0.25)
	m.set_shader_parameter("reflection_strength", 0.55)
	m.set_shader_parameter("gloss_dull", 0.22)
	m.set_shader_parameter("gloss_under", Vector2(1.7, 3.0))
	var patches := PackedVector4Array()
	for b: Array in OIL_BLOBS:
		var bc: Vector3 = b[0]
		var br: Vector2 = b[1]
		patches.append(Vector4(bc.x, bc.z, br.x, br.y))
	while patches.size() < 7:
		patches.append(Vector4())
	m.set_shader_parameter("oil_patch", patches)
	m.set_shader_parameter("reflection_smear", 0.012)
	m.set_shader_parameter("reflection_cap", 0.6)
	m.set_shader_parameter("pool_radius", 7.0)
	m.set_shader_parameter("fade_start", 14.0)
	m.set_shader_parameter("fade_end", 22.0)
	m.set_shader_parameter("fade_colour", Color(0.05, 0.048, 0.05))


# --- helpers -------------------------------------------------------------------------------------------------------

static func _quad(parent: Node3D, nm: String, size: Vector2, pos: Vector3, normal: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	mi.material_override = mat
	var up: Vector3 = Vector3.UP if absf(normal.y) < 0.99 else Vector3.FORWARD
	mi.transform = Transform3D(Basis.looking_at(-normal, up), pos)  # a quad's front is +Z
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _tool() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _box(st: SurfaceTool, centre: Vector3, size: Vector3, basis: Basis = Basis()) -> void:
	var bm := BoxMesh.new()
	bm.size = size
	st.append_from(bm, 0, Transform3D(basis, centre))


static func _cyl(st: SurfaceTool, centre: Vector3, r: float, h: float, basis: Basis = Basis(), r_top: float = -1.0, seg: int = 14) -> void:
	var cm := CylinderMesh.new()
	cm.bottom_radius = r
	cm.top_radius = r if r_top < 0.0 else r_top
	cm.height = h
	cm.radial_segments = seg
	cm.rings = 1
	st.append_from(cm, 0, Transform3D(basis, centre))


static func _torus(st: SurfaceTool, centre: Vector3, r_in: float, r_out: float, basis: Basis = Basis(), seg: int = 24) -> void:
	var tm := TorusMesh.new()
	tm.inner_radius = r_in
	tm.outer_radius = r_out
	tm.rings = seg
	tm.ring_segments = 8
	st.append_from(tm, 0, Transform3D(basis, centre))


static func _ball(st: SurfaceTool, centre: Vector3, r: float) -> void:
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 12
	sm.rings = 6
	st.append_from(sm, 0, Transform3D(Basis(), centre))


static func _commit(parent: Node3D, nm: String, st: SurfaceTool, mat: Material, layers: int = 1) -> MeshInstance3D:
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.layers = layers
	mi.name = nm
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## One quad with an explicit normal and UVs given per corner (a, b, c, d in order round it); the material draws both sides.
static func _face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, uv: Rect2 = Rect2(0, 0, 1, 1)) -> void:
	var uvs: Array[Vector2] = [uv.position, Vector2(uv.end.x, uv.position.y), uv.end, Vector2(uv.position.x, uv.end.y)]
	var pts: Array[Vector3] = [a, b, c, d]
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_normal(normal)
		st.set_uv(uvs[i])
		st.add_vertex(pts[i])


static func _plain(col: Color, rough: float = 0.6, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _steel(col: Color = Color(0.16, 0.17, 0.185)) -> StandardMaterial3D:
	return _plain(col, 0.5, 0.7)


## Ceiling parts keep the group "ceiling_fx" (tests measure them against the top bar); they never change with the HUD.
static func _fade(col: Color, energy: float) -> StandardMaterial3D:
	return _glow(col, energy) if energy > 1.0 else _steel(col)


static func _fx(mi: MeshInstance3D) -> void:
	mi.add_to_group(&"ceiling_fx")


static func _glow(col: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col * 0.2
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	return m


## A CC0 PBR set mapped in world metres (triplanar), so merged meshes of any size tile at one scale.
static func _pbr(dir: String, tint: Color, per_m: float, normal_scale: float = 0.6, rough: float = 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.roughness = rough
	m.uv1_triplanar = true
	m.uv1_world_triplanar = false
	m.uv1_scale = Vector3(per_m, per_m, per_m)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if ResourceLoader.exists(TEX + dir + "basecolor.jpg"):
		m.albedo_texture = load(TEX + dir + "basecolor.jpg") as Texture2D
	if ResourceLoader.exists(TEX + dir + "normal.jpg"):
		m.normal_enabled = true
		m.normal_texture = load(TEX + dir + "normal.jpg") as Texture2D
		m.normal_scale = normal_scale
	if ResourceLoader.exists(TEX + dir + "roughness.jpg"):
		m.roughness_texture = load(TEX + dir + "roughness.jpg") as Texture2D
	return m


static func _aim(l: Light3D, pos: Vector3, target: Vector3) -> void:
	l.transform = Transform3D(Basis.looking_at(target - pos, Vector3.UP), pos)


static func _tex(path: String) -> Texture2D:
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


## Yellow and black hazard stripes, drawn once into a small texture.
static func _hazard() -> StandardMaterial3D:
	# clean 45 degree stripes (period 64 px = 1 m with the triplanar scale below), worn: a grimy speckle, scuffed edges and
	# a few scratches; mipmapped and filtered so the stripes stay stripes at a distance
	var n: int = 128
	var img := Image.create(n, n, true, Image.FORMAT_RGB8)
	for y: int in n:
		for x: int in n:
			var yel: bool = ((x + y) % 64) < 32
			var h: float = fmod(sin(float(x) * 12.9898 + float(y) * 78.233) * 43758.5453, 1.0)
			h = absf(h)
			var wear: float = 0.88 + 0.12 * h
			var edge: float = float(((x + y) % 32))
			if edge < 2.0 or edge > 30.0:
				wear *= 0.9  # chipped edge of every band
			if (x * 7 + y * 3) % 97 < 2 and h > 0.5:
				wear *= 0.65  # a scratch
			var col: Color = Color(0.78, 0.58, 0.06) if yel else Color(0.045, 0.045, 0.05)
			img.set_pixel(x, y, Color(col.r * wear, col.g * wear, col.b * wear))
	img.generate_mipmaps()
	var m := _plain(Color.WHITE, 0.7)
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	# plain box UVs (0..1 a face, faces 0.64 x 1.1 m): triplanar blended two diagonals into triangles. 2 x 3.4 repeats = 0.32 m square cells, true 45 degrees
	m.uv1_scale = Vector3(2.0, 3.4, 1.0)
	return m


# --- room ----------------------------------------------------------------------------------------------------------

## Four cast-concrete walls, an oil-paint dado on the lower metre, the ceiling slab.
static func _walls(shell: Node3D) -> void:
	var w: float = ROOM_HALF_W * 2.0
	var d: float = ROOM_BACK + ROOM_FRONT
	var zc: float = (ROOM_FRONT - ROOM_BACK) * 0.5
	var back: StandardMaterial3D = _pbr("concrete_wall_006/", Color(0.62, 0.6, 0.58), 0.3, 0.7)
	var side: StandardMaterial3D = _pbr("concrete_slab_wall/", Color(0.5, 0.5, 0.5), 0.3, 0.6)
	var front: StandardMaterial3D = _pbr("concrete_wall_006/", Color(0.5, 0.5, 0.5), 0.3, 0.5)
	back.cull_mode = BaseMaterial3D.CULL_DISABLED
	side.cull_mode = BaseMaterial3D.CULL_DISABLED
	front.cull_mode = BaseMaterial3D.CULL_DISABLED
	var bl: float = BAY_X - BAY_W * 0.5  # the bay is a real opening through the back wall (outside layers sit behind it)
	var br: float = BAY_X + BAY_W * 0.5
	_quad(shell, "BackWall", Vector2(bl + ROOM_HALF_W, ROOM_H), Vector3((bl - ROOM_HALF_W) * 0.5, ROOM_H * 0.5, -ROOM_BACK), Vector3(0, 0, 1), back)
	_quad(shell, "BackWallR", Vector2(ROOM_HALF_W - br, ROOM_H), Vector3((br + ROOM_HALF_W) * 0.5, ROOM_H * 0.5, -ROOM_BACK), Vector3(0, 0, 1), back)
	_quad(shell, "BackWallTop", Vector2(BAY_W, ROOM_H - BAY_H), Vector3(BAY_X, (ROOM_H + BAY_H) * 0.5, -ROOM_BACK), Vector3(0, 0, 1), back)
	_quad(shell, "LeftWall", Vector2(d, ROOM_H), Vector3(-ROOM_HALF_W, ROOM_H * 0.5, zc), Vector3(1, 0, 0), side)
	_quad(shell, "RightWall", Vector2(d, ROOM_H), Vector3(ROOM_HALF_W, ROOM_H * 0.5, zc), Vector3(-1, 0, 0), side)
	_quad(shell, "FrontWall", Vector2(w, ROOM_H), Vector3(0.0, ROOM_H * 0.5, ROOM_FRONT), Vector3(0, 0, -1), front)
	# the oil-paint dado: teal-green, chipped to a darker band at the floor, with a cream line on top
	var dado := _tool()
	var dh: float = 1.25
	for seg: Array in [[-ROOM_HALF_W, bl], [br, ROOM_HALF_W]]:
		_face(dado, Vector3(seg[0], 0, -ROOM_BACK + 0.012), Vector3(seg[1], 0, -ROOM_BACK + 0.012), Vector3(seg[1], dh, -ROOM_BACK + 0.012), Vector3(seg[0], dh, -ROOM_BACK + 0.012), Vector3(0, 0, 1))
	_face(dado, Vector3(-ROOM_HALF_W + 0.012, 0, ROOM_FRONT), Vector3(-ROOM_HALF_W + 0.012, 0, -ROOM_BACK), Vector3(-ROOM_HALF_W + 0.012, dh, -ROOM_BACK), Vector3(-ROOM_HALF_W + 0.012, dh, ROOM_FRONT), Vector3(1, 0, 0))
	_face(dado, Vector3(ROOM_HALF_W - 0.012, 0, -ROOM_BACK), Vector3(ROOM_HALF_W - 0.012, 0, ROOM_FRONT), Vector3(ROOM_HALF_W - 0.012, dh, ROOM_FRONT), Vector3(ROOM_HALF_W - 0.012, dh, -ROOM_BACK), Vector3(-1, 0, 0))
	var paint: StandardMaterial3D = _pbr("concrete_wall_006/", Color(0.16, 0.3, 0.28), 0.4, 0.8, 0.55)
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	_commit(shell, "Dado", dado, paint)
	var line := _tool()
	_box(line, Vector3((bl - ROOM_HALF_W) * 0.5, dh + 0.02, -ROOM_BACK + 0.02), Vector3(bl + ROOM_HALF_W, 0.04, 0.03))
	_box(line, Vector3((br + ROOM_HALF_W) * 0.5, dh + 0.02, -ROOM_BACK + 0.02), Vector3(ROOM_HALF_W - br, 0.04, 0.03))
	_box(line, Vector3(-ROOM_HALF_W + 0.02, dh + 0.02, zc), Vector3(0.03, 0.04, d))
	_box(line, Vector3(ROOM_HALF_W - 0.02, dh + 0.02, zc), Vector3(0.03, 0.04, d))
	_commit(shell, "DadoLine", line, _plain(Color(0.62, 0.58, 0.46), 0.6))


## Relief and a light gradient on the three big walls: poured-concrete formwork joints (vertical seams every 2.9 m, two
## horizontal pour lines) that catch the lamps, and a soft black falloff toward the ceiling and the room corners.
static func _wall_relief(shell: Node3D) -> void:
	var d: float = ROOM_BACK + ROOM_FRONT
	var zc: float = (ROOM_FRONT - ROOM_BACK) * 0.5
	var seams := _tool()
	for yy: float in [2.6, 3.95]:
		var back_l: float = BAY_X - BAY_W * 0.5
		var back_r: float = BAY_X + BAY_W * 0.5
		if yy > BAY_H:
			_box(seams, Vector3(0, yy, -ROOM_BACK + 0.012), Vector3(ROOM_HALF_W * 2.0, 0.035, 0.03))
		else:
			_box(seams, Vector3((back_l - ROOM_HALF_W) * 0.5, yy, -ROOM_BACK + 0.012), Vector3(back_l + ROOM_HALF_W, 0.035, 0.03))
			_box(seams, Vector3((back_r + ROOM_HALF_W) * 0.5, yy, -ROOM_BACK + 0.012), Vector3(ROOM_HALF_W - back_r, 0.035, 0.03))
		_box(seams, Vector3(-ROOM_HALF_W + 0.012, yy, zc), Vector3(0.03, 0.035, d))
		_box(seams, Vector3(ROOM_HALF_W - 0.012, yy, zc), Vector3(0.03, 0.035, d))
	for i: int in 7:
		var x: float = -8.7 + 2.9 * i
		if x > BAY_X - BAY_W * 0.5 - 0.1 and x < BAY_X + BAY_W * 0.5 + 0.1:
			continue
		_box(seams, Vector3(x, 3.0, -ROOM_BACK + 0.012), Vector3(0.035, 3.6, 0.03))
	for i: int in 8:
		var z: float = -8.7 + 2.5 * i
		_box(seams, Vector3(-ROOM_HALF_W + 0.012, 3.0, z), Vector3(0.03, 3.6, 0.035))
		_box(seams, Vector3(ROOM_HALF_W - 0.012, 3.0, z), Vector3(0.03, 3.6, 0.035))
	_commit(shell, "WallSeams", seams, _plain(Color(0.07, 0.072, 0.075), 0.9))
	# the gradient: black with alpha, darker up high and toward the ends of each wall (vertex colours, one mesh)
	var st := _tool()
	var walls: Array = [
		[Vector3(-ROOM_HALF_W, 0, -ROOM_BACK + 0.02), Vector3(1, 0, 0), ROOM_HALF_W * 2.0],
		[Vector3(-ROOM_HALF_W + 0.02, 0, ROOM_FRONT), Vector3(0, 0, -1), d],
		[Vector3(ROOM_HALF_W - 0.02, 0, -ROOM_BACK), Vector3(0, 0, 1), d],
	]
	for wl: Array in walls:
		var o: Vector3 = wl[0]
		var dir: Vector3 = wl[1]
		var len: float = wl[2]
		var cols: int = 6
		for c: int in cols:
			var t0: float = float(c) / cols
			var t1: float = float(c + 1) / cols
			var e0: float = 0.5 * pow(absf(t0 * 2.0 - 1.0), 2.0)  # extra darkness toward both ends
			var e1: float = 0.5 * pow(absf(t1 * 2.0 - 1.0), 2.0)
			var p0: Vector3 = o + dir * len * t0
			var p1: Vector3 = o + dir * len * t1
			var nrm: Vector3 = dir.cross(Vector3.UP)
			var q: Array = [[p0, 0.0 + e0 * 0.5], [p1, 0.0 + e1 * 0.5], [p1 + Vector3(0, ROOM_H, 0), 0.55 + e1 * 0.4], [p0 + Vector3(0, ROOM_H, 0), 0.55 + e0 * 0.4]]
			for idx: int in [0, 1, 2, 0, 2, 3]:
				st.set_color(Color(0, 0, 0, clampf(float(q[idx][1]), 0.0, 0.9)))
				st.set_normal(nrm)
				st.add_vertex(q[idx][0])
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.vertex_color_use_as_albedo = true
	gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	gm.no_depth_test = false
	_commit(shell, "WallGradient", st, gm)


## Concrete columns with a yellow-black guard at the foot, and an I-beam lintel across the back wall.
static func _columns_and_beams(shell: Node3D) -> void:
	var conc: StandardMaterial3D = _pbr("concrete_wall_006/", Color(0.72, 0.7, 0.66), 0.35, 0.6)
	var cols := _tool()
	var guard := _tool()
	for x: float in [-4.7, 1.4, 7.4, -9.9]:
		_box(cols, Vector3(x, ROOM_H * 0.5, -ROOM_BACK + 0.3), Vector3(0.6, ROOM_H, 0.6))
		_box(guard, Vector3(x, 0.55, -ROOM_BACK + 0.3), Vector3(0.64, 1.1, 0.64))
	_commit(shell, "Columns", cols, conc)
	_commit(shell, "ColumnGuards", guard, _hazard())
	# (UI V2's taller top bar covers the whole upper wall: the I-beam lintel and the ceiling beams are gone, not just moved)
	# a fire extinguisher and a grey electrical panel with conduit on the columns
	var red := _tool()
	_cyl(red, Vector3(1.0, 1.15, -ROOM_BACK + 0.65), 0.07, 0.42, Basis(), -1.0, 10)
	_cyl(red, Vector3(-4.35, 1.15, -ROOM_BACK + 0.65), 0.07, 0.42, Basis(), -1.0, 10)
	_commit(shell, "Extinguishers", red, _plain(Color(0.62, 0.05, 0.04), 0.4, 0.3))
	var panel := _tool()
	_box(panel, Vector3(7.8, 1.9, -ROOM_BACK + 0.08), Vector3(0.7, 0.9, 0.14))
	_box(panel, Vector3(7.8, 3.6, -ROOM_BACK + 0.04), Vector3(0.05, 2.6, 0.05))
	_commit(shell, "Panel", panel, _plain(Color(0.34, 0.36, 0.34), 0.55, 0.4))


## The half-raised roll-up shutter over a night skyline: the bay's opening, the lowered corrugated lip, the drum, the board
## above it (the Dolapdere kit's OTO SERVIS sign), a cool light spill.
static func _shutter_bay(shell: Node3D) -> void:
	var zb: float = -ROOM_BACK
	_street_outside(shell, zb)
	var lip: StandardMaterial3D = _pbr("corrugated_iron_03/", Color(0.55, 0.53, 0.5), 0.8, 0.8, 0.55)
	lip.cull_mode = BaseMaterial3D.CULL_DISABLED
	lip.metallic = 0.5
	_quad(shell, "ShutterLip", Vector2(BAY_W + 0.1, BAY_H - SHUTTER_LOW), Vector3(BAY_X, (BAY_H + SHUTTER_LOW) * 0.5, zb + 0.1), Vector3(0, 0, 1), lip)
	var st := _tool()
	_box(st, Vector3(BAY_X, SHUTTER_LOW - 0.04, zb + 0.11), Vector3(BAY_W + 0.1, 0.09, 0.1))  # the bottom bar
	_box(st, Vector3(BAY_X, BAY_H + 0.22, zb + 0.2), Vector3(BAY_W + 0.5, 0.42, 0.36))  # the drum housing
	for sx: float in [-1.0, 1.0]:  # guide rails and a steel jamb frame
		_box(st, Vector3(BAY_X + sx * (BAY_W * 0.5 + 0.06), BAY_H * 0.5 + 0.1, zb + 0.12), Vector3(0.12, BAY_H + 0.2, 0.2))
	_box(st, Vector3(BAY_X, 0.04, zb + 0.15), Vector3(BAY_W + 0.4, 0.08, 0.3))  # the threshold
	for sx: float in [-1.0, 1.0]:  # window grille: two mullions and a transom in front of the street
		_box(st, Vector3(BAY_X + sx * 1.45, BAY_H * 0.5, zb + 0.07), Vector3(0.06, BAY_H, 0.06))
	_box(st, Vector3(BAY_X, 1.4, zb + 0.07), Vector3(BAY_W, 0.06, 0.06))
	for i: int in 5:  # the shutter's slats: shadow lines on the half-raised curtain
		_box(st, Vector3(BAY_X, SHUTTER_LOW + 0.1 * float(i + 1), zb + 0.145), Vector3(BAY_W, 0.014, 0.02))
	_commit(shell, "ShutterFrame", st, _steel(Color(0.12, 0.125, 0.13)))
	# The street grille is fixed. Point visitors toward the steel door on the right.
	var ex := _tool()
	_box(ex, Vector3(1.03, 1.55, zb + 0.05), Vector3(0.6, 0.18, 0.03))
	_commit(shell, "ExitSign", ex, _glow(Color(0.2, 1.0, 0.45), 2.0))
	_label(shell, "ÇIKIŞ >", Vector3(1.03, 1.55, zb + 0.08), 0.1, Color(0.02, 0.12, 0.05))
	# the board above: lit by a goose-neck lamp, a faint emission so the painted name reads at night
	var sign_m := StandardMaterial3D.new()
	sign_m.albedo_texture = _tex(SIGN_TEX)
	sign_m.roughness = 0.75
	sign_m.emission_enabled = true
	sign_m.emission_texture = sign_m.albedo_texture
	sign_m.emission = Color(1, 1, 1)
	sign_m.emission_energy_multiplier = 0.45
	_quad(shell, "WallSign", Vector2(SIGN_W, SIGN_W * 0.25), Vector3(SIGN_X, SIGN_Y, zb + 0.05), Vector3(0, 0, 1), sign_m).add_to_group(BOARD_GROUP)
	var arm := _tool()
	_box(arm, Vector3(SIGN_X, SIGN_Y + 0.5, zb + 0.35), Vector3(0.04, 0.04, 0.6))
	_ball(arm, Vector3(SIGN_X, SIGN_Y + 0.43, zb + 0.62), 0.07)
	_commit(shell, "SignLamp", arm, _glow(AMBER, 2.5))


## What the bay looks at, in depth: reveal of the wall, a dark street, two layers of near rooftops with lit windows, the
## skyline photo far back, two thin haze veils, and a cool light spill on the floor inside (round 6 red team: the window read as a flat photo).
static func _street_outside(shell: Node3D, zb: float) -> void:
	var reveal := _tool()
	_box(reveal, Vector3(BAY_X - BAY_W * 0.5 - 0.02, BAY_H * 0.5, zb - 0.22), Vector3(0.04, BAY_H, 0.46))
	_box(reveal, Vector3(BAY_X + BAY_W * 0.5 + 0.02, BAY_H * 0.5, zb - 0.22), Vector3(0.04, BAY_H, 0.46))
	_box(reveal, Vector3(BAY_X, BAY_H + 0.02, zb - 0.22), Vector3(BAY_W + 0.08, 0.04, 0.46))
	_commit(shell, "BayReveal", reveal, _plain(Color(0.16, 0.16, 0.17), 0.9))
	_quad(shell, "StreetGround", Vector2(16.0, 16.0), Vector3(BAY_X, 0.0, zb - 8.0), Vector3(0, 1, 0), _flat(Color(0.035, 0.04, 0.055)))
	# the skyline photo, far and scaled up so it fills the opening at its distance
	var view := StandardMaterial3D.new()
	view.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	view.albedo_texture = _tex(CITY_PHOTO)
	view.albedo_color = Color(0.95, 0.97, 1.05)
	view.uv1_scale = Vector3(0.33, 0.405, 1.0)
	view.uv1_offset = Vector3(0.206, 0.1, 0.0)
	view.disable_fog = true
	var sc: float = 1.7
	_quad(shell, "CityView", Vector2(BAY_W * sc, BAY_H * sc), Vector3(BAY_X, BAY_H * 0.5 * sc, zb - 6.0), Vector3(0, 0, 1), view)
	# two layers of rooftops in front of the skyline (parallax as the camera orbits), a few windows lit
	var near := _tool()
	var mid: SurfaceTool = near
	var lit := _tool()
	for layer: Array in [[near, -1.5, 0.9, 1.5, 0.0], [mid, -3.2, 0.7, 2.1, 1.7]]:
		var st: SurfaceTool = layer[0]
		var dz: float = layer[1]
		var x: float = BAY_X - 3.6
		var k: int = int(layer[4])
		while x < BAY_X + 3.6:
			var wd: float = 0.7 + 0.5 * absf(sin(float(k) * 2.3))
			var ht: float = float(layer[2]) + float(layer[3]) * 0.5 * absf(sin(float(k) * 1.7 + 0.6))
			_box(st, Vector3(x + wd * 0.5, ht * 0.5, zb + dz), Vector3(wd, ht, 0.5))
			if k % 3 == 0:
				_cyl(st, Vector3(x + wd * 0.3, ht + 0.18, zb + dz), 0.12, 0.36, Basis(), -1.0, 8)  # a water tank
			for wy: int in 3:
				if (k + wy) % 2 == 0:
					_box(lit, Vector3(x + wd * 0.3 + 0.18 * float(wy % 2), 0.4 + 0.34 * float(wy) + 0.1 * float(k % 2), zb + dz + 0.26), Vector3(0.1, 0.14, 0.01))
			x += wd + 0.04
			k += 1
	_commit(shell, "NearRoofs", near, _flat(Color(0.016, 0.019, 0.03)))
	_commit(shell, "RoofWindows", lit, _glow(WINDOW_LIT, 2.0))
	# haze veils: one between the far and the mid layer, one at the glass, thicker toward the street
	_vquad(shell, "WindowHaze", [Vector3(BAY_X - 2.4, 0, zb - 0.06), Vector3(BAY_X + 2.4, 0, zb - 0.06), Vector3(BAY_X + 2.4, BAY_H, zb - 0.06), Vector3(BAY_X - 2.4, BAY_H, zb - 0.06)],
		[Color(0.35, 0.45, 0.7, 0.3), Color(0.35, 0.45, 0.7, 0.3), Color(0.35, 0.45, 0.7, 0.04), Color(0.35, 0.45, 0.7, 0.04)], false)
	# the cool spill on the floor inside, fading with distance and toward the edges (additive)
	_vquad(shell, "WindowSpill", [Vector3(BAY_X - 2.0, 0.012, zb + 0.2), Vector3(BAY_X + 2.0, 0.012, zb + 0.2), Vector3(BAY_X + 3.2, 0.012, zb + 5.5), Vector3(BAY_X - 3.2, 0.012, zb + 5.5)],
		[Color(0.35, 0.5, 0.95, 0.5), Color(0.35, 0.5, 0.95, 0.5), Color(0.35, 0.5, 0.95, 0.0), Color(0.35, 0.5, 0.95, 0.0)], true)


static func _flat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	m.disable_fog = true
	return m


## One vertex-coloured quad (corners in order round it, the colour's alpha is the fade): alpha-blended veil or additive light.
static func _vquad(parent: Node3D, nm: String, pts: Array, cols: Array, additive: bool) -> void:
	var st := _tool()
	for idx: int in [0, 1, 2, 0, 2, 3]:
		st.set_color(cols[idx])
		st.add_vertex(pts[idx])
	_commit(parent, nm, st, _vmat(additive))


## The unshaded vertex-coloured material of a veil or a light pool (the vertex alpha is the fade).
static func _vmat(additive: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	return m


static func _label(shell: Node3D, text: String, pos: Vector3, size_m: float, col: Color, rot_y: float = 0.0) -> Label3D:
	var l := Label3D.new()
	l.name = "Label_" + text.substr(0, 6)
	l.text = text
	if ResourceLoader.exists(FONT):
		l.font = load(FONT) as Font
	l.font_size = 96
	l.pixel_size = size_m / 96.0
	l.modulate = col
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	l.position = pos
	l.rotation.y = rot_y
	l.add_to_group(BOARD_GROUP)
	shell.add_child(l)
	return l


## The tool bay: pegboard with hung tools, a workbench with a vise, a sticker-bombed locker, a red roll cart.
static func _tool_bay(shell: Node3D) -> void:
	var zb: float = -ROOM_BACK
	var peg := StandardMaterial3D.new()
	peg.albedo_texture = _tex(PEGBOARD)
	peg.albedo_color = Color(0.5, 0.52, 0.5)
	peg.roughness = 0.7
	peg.uv1_scale = Vector3(3.0, 1.2, 1.0)
	_quad(shell, "Pegboard", Vector2(3.0, 1.2), Vector3(BENCH_X, 2.4, zb + 0.05), Vector3(0, 0, 1), peg)
	var tools := _tool()  # wrenches, a hammer, pliers and a hanging tyre iron on the pegboard
	for i: int in 9:
		var tx: float = BENCH_X - 1.3 + 0.3 * float(i)
		_box(tools, Vector3(tx, 2.45 + 0.1 * float(i % 3), zb + 0.09), Vector3(0.035, 0.34 + 0.06 * float(i % 4), 0.012))
		_box(tools, Vector3(tx, 2.45 + 0.1 * float(i % 3) + 0.2 + 0.03 * float(i % 4), zb + 0.09), Vector3(0.07, 0.05, 0.012))
	_box(tools, Vector3(BENCH_X + 1.2, 2.1, zb + 0.09), Vector3(0.5, 0.03, 0.012))
	_commit(shell, "PegTools", tools, _steel(Color(0.5, 0.52, 0.55)))
	# the workbench: planks on a steel frame, a lower shelf with tyres, a vise
	var wood: StandardMaterial3D = _pbr("dark_wooden_planks/", Color(0.55, 0.42, 0.3), 0.7, 0.5, 0.6)
	var top := _tool()
	_box(top, Vector3(BENCH_X, 0.93, zb + 0.5), Vector3(2.7, 0.07, 0.8))
	_box(top, Vector3(BENCH_X, 0.28, zb + 0.5), Vector3(2.6, 0.04, 0.7))
	_commit(shell, "BenchTop", top, wood)
	var fr := _tool()
	for sx: float in [-1.28, 1.28]:
		for sz: float in [0.15, 0.85]:
			_box(fr, Vector3(BENCH_X + sx, 0.45, zb + sz), Vector3(0.06, 0.9, 0.06))
	_box(fr, Vector3(BENCH_X - 1.0, 1.06, zb + 0.55), Vector3(0.16, 0.18, 0.22))  # vise body
	_cyl(fr, Vector3(BENCH_X - 1.0, 1.22, zb + 0.7), 0.025, 0.4, Basis(Vector3(1, 0, 0), PI * 0.5), -1.0, 8)  # its screw
	_cyl(fr, Vector3(BENCH_X + 0.5, 1.07, zb + 0.4), 0.06, 0.2, Basis(), 0.04, 10)  # an oil can
	_box(fr, Vector3(BENCH_X + 0.2, 0.99, zb + 0.6), Vector3(0.4, 0.05, 0.2))  # a parts tray
	_commit(shell, "BenchFrame", fr, _steel(Color(0.1, 0.11, 0.12)))
	# locker: a tall steel cabinet with two doors, covered in stickers and tags (the Dolapdere atlas)
	var lk := _tool()
	var lx: float = 1.95
	_box(lk, Vector3(lx, 0.95, zb + 0.35), Vector3(0.95, 1.9, 0.5))
	_commit(shell, "Locker", lk, _plain(Color(0.22, 0.3, 0.27), 0.55, 0.45))
	var stick := _tool()
	var cells: Array = [[0, 0, 0.0, 1.5, 0.34, 0.42], [1, 0, 0.24, 1.15, 0.36, 0.4], [2, 0, -0.2, 0.75, 0.38, 0.42], [3, 0, 0.18, 0.5, 0.34, 0.4],
		[0, 1, -0.25, 1.4, 0.4, 0.4], [1, 1, 0.12, 1.0, 0.5, 0.42], [2, 1, -0.12, 0.3, 0.4, 0.4], [3, 1, 0.26, 1.65, 0.45, 0.4]]
	for c: Array in cells:
		var u0: float = float(c[0]) * 0.25
		var v0: float = float(c[1]) * 0.5
		var cx: float = lx + float(c[2])
		var cy: float = float(c[3])
		var w: float = float(c[4])
		var h: float = float(c[5])
		var zf: float = zb + 0.61
		_face(stick, Vector3(cx - w * 0.5, cy - h * 0.5, zf), Vector3(cx + w * 0.5, cy - h * 0.5, zf), Vector3(cx + w * 0.5, cy + h * 0.5, zf), Vector3(cx - w * 0.5, cy + h * 0.5, zf), Vector3(0, 0, 1), Rect2(u0, v0 + 0.5, 0.25, -0.5))
	var sm := StandardMaterial3D.new()
	sm.albedo_texture = _tex(DECALS)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	sm.alpha_scissor_threshold = 0.5
	sm.roughness = 0.5
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	_commit(shell, "LockerStickers", stick, sm)
	# the roll cart: red steel, five drawers with chrome handles, castors
	var cart := _tool()
	var rx: float = 3.05
	_box(cart, Vector3(rx, 0.55, zb + 0.55), Vector3(0.8, 0.7, 0.5))
	_box(cart, Vector3(rx, 0.94, zb + 0.55), Vector3(0.84, 0.05, 0.54))
	_commit(shell, "RollCart", cart, _plain(Color(0.6, 0.06, 0.05), 0.4, 0.4))
	var dr := _tool()
	for i: int in 4:
		_box(dr, Vector3(rx, 0.28 + 0.15 * float(i), zb + 0.805), Vector3(0.7, 0.012, 0.01))
		_box(dr, Vector3(rx, 0.34 + 0.15 * float(i), zb + 0.815), Vector3(0.26, 0.02, 0.025))
	for sx: float in [-0.34, 0.34]:
		_cyl(dr, Vector3(rx + sx, 0.1, zb + 0.55), 0.05, 0.05, Basis(Vector3(0, 0, 1), PI * 0.5), -1.0, 8)
	_commit(shell, "CartDetails", dr, _steel(Color(0.5, 0.5, 0.52)))
	# an oil drum and a stack of pallets and crates by the bench
	var drum := _tool()
	_cyl(drum, Vector3(BENCH_X + 1.85, 0.45, zb + 0.55), 0.29, 0.9, Basis(), -1.0, 16)
	_torus(drum, Vector3(BENCH_X + 1.85, 0.45, zb + 0.55), 0.285, 0.31, Basis(), 16)
	_commit(shell, "OilDrum", drum, _plain(Color(0.1, 0.22, 0.4), 0.5, 0.5))


## The tyre rack (three rows of tyres on a steel frame, LASTIK above) and the tea corner (ÇAY OCAĞI): a low table, stools,
## a kettle and tulip glasses with tea.
static func _tyre_and_tea_corner(shell: Node3D) -> void:
	var zb: float = -ROOM_BACK
	var rx: float = -8.0
	var fr := _tool()
	for sx: float in [-1.5, 0.0, 1.5]:
		_box(fr, Vector3(rx + sx, 1.05, zb + 0.35), Vector3(0.07, 2.1, 0.07))
	for yy: float in [0.12, 0.85, 1.58]:
		_box(fr, Vector3(rx, yy, zb + 0.4), Vector3(3.1, 0.06, 0.6))
	_commit(shell, "TyreRack", fr, _steel(Color(0.12, 0.12, 0.13)))
	var tyres := _tool()
	var upright: Basis = Basis(Vector3(1, 0, 0), PI * 0.5)
	for row: int in 3:
		for i: int in 4:
			var ty: float = 0.12 + 0.73 * float(row) + 0.33
			_torus(tyres, Vector3(rx - 1.1 + 0.73 * float(i), ty, zb + 0.4), 0.17, 0.33, upright, 20)
	_commit(shell, "Tyres", tyres, _plain(Color(0.035, 0.035, 0.04), 0.7))
	# the tea corner
	var tx: float = 9.0
	var tz: float = zb + 1.7
	var steel := _tool()
	_cyl(steel, Vector3(tx, 0.55, tz), 0.4, 0.04, Basis(), -1.0, 20)  # the tabletop
	_cyl(steel, Vector3(tx, 0.27, tz), 0.04, 0.54, Basis(), -1.0, 8)
	_cyl(steel, Vector3(tx, 0.02, tz), 0.22, 0.04, Basis(), -1.0, 14)
	_cyl(steel, Vector3(tx + 0.1, 0.7, tz + 0.05), 0.09, 0.24, Basis(), 0.07, 12)  # the kettle's lower pot
	_cyl(steel, Vector3(tx + 0.1, 0.89, tz + 0.05), 0.065, 0.16, Basis(), 0.05, 12)  # and its upper
	_commit(shell, "TeaTable", steel, _steel(Color(0.5, 0.48, 0.44)))
	var stools := _tool()
	for a: float in [0.3, 2.4, 4.4]:
		var sp: Vector3 = Vector3(tx + cos(a) * 0.78, 0.0, tz + sin(a) * 0.78)
		_cyl(stools, sp + Vector3(0, 0.22, 0), 0.19, 0.04, Basis(), -1.0, 14)
		for k: int in 3:
			var ka: float = TAU * float(k) / 3.0
			_cyl(stools, sp + Vector3(cos(ka) * 0.11, 0.1, sin(ka) * 0.11), 0.014, 0.2, Basis(), -1.0, 6)
	_commit(shell, "TeaStools", stools, _plain(Color(0.55, 0.14, 0.1), 0.6))
	var glasses := _tool()
	for a: float in [0.2, 1.9, 3.6]:
		var gp: Vector3 = Vector3(tx + cos(a) * 0.22, 0.6, tz + sin(a) * 0.22)
		_cyl(glasses, gp, 0.03, 0.08, Basis(), 0.036, 10)
	_commit(shell, "TeaGlasses", glasses, _glow(Color(1.0, 0.45, 0.12), 1.4))
	# Wayfinding on the jamb next to the open bay, pointing toward the tea table.
	_label(shell, "ÇAY OCAĞI >", Vector3(1.03, 1.27, zb + 0.06), 0.11, Color(0.95, 0.9, 0.78))
	_label(shell, "PARK YASAKTIR", Vector3(1.03, 1.02, zb + 0.06), 0.095, Color(0.92, 0.88, 0.72))


## The two-post lift against the right wall: two orange posts either side of the car, an overhead bar, four arms, and a car on
## it (the game's own LOD2 trim in a dark graphite, nose to the back wall).
static func _lift(shell: Node3D) -> void:
	var o := LIFT_AT
	var posts := _tool()
	for sx: float in [-1.65, 1.65]:
		_box(posts, o + Vector3(sx, 1.6, 0.0), Vector3(0.3, 3.2, 0.36))
		_box(posts, o + Vector3(sx, 0.03, 0.0), Vector3(0.6, 0.06, 0.8))
	_box(posts, o + Vector3(0, 3.22, 0.0), Vector3(3.5, 0.14, 0.24))  # the overhead bar
	_commit(shell, "LiftPosts", posts, _plain(Color(0.62, 0.22, 0.05), 0.5, 0.35))
	var arms := _tool()
	for sx: float in [-1.15, 1.15]:
		for sz: float in [-0.9, 0.9]:
			_box(arms, o + Vector3(sx, LIFT_UP - 0.15, sz), Vector3(0.9, 0.12, 0.16))
	for sx: float in [-1.65, 1.65]:
		_box(arms, o + Vector3(sx, LIFT_UP - 0.15, 0.0), Vector3(0.34, 0.2, 0.5))  # the carriages on the posts
	_commit(shell, "LiftArms", arms, _steel(Color(0.12, 0.12, 0.13)))
	if _lo:
		return
	var path: String = CarCatalog.scene_path(LIFT_CAR)
	if not ResourceLoader.exists(path):
		return
	var car := (load(path) as PackedScene).instantiate() as CarLod
	car.force_lod = 1  # LOD1 with real paint: LOD2 and the near-black paint read as a black blob
	car.name = "LiftCar"
	car.paint_colour = Color(0.2, 0.22, 0.27)  # mid graphite blue: a car on a lift is not a second hero, but it must read
	car.position = o + Vector3(0, LIFT_UP + 0.05, 0.0)
	shell.add_child(car)


## The second work bay, far behind the hero and lit on its own: two free-standing concrete columns frame it, a work lamp
## hangs over the lift, and a workstation with a laptop stands beside it (V3: foreground / mid-ground / background, with dark
## working sections between the lit zones).
static func _background_bay(shell: Node3D) -> void:
	var conc: StandardMaterial3D = _pbr("concrete_wall_006/", Color(0.55, 0.54, 0.52), 0.35, 0.6)
	var cols := _tool()
	var guard := _tool()
	for cx: float in [LIFT_AT.x - 2.4, LIFT_AT.x + 2.9]:  # (rear 3/4 cameras of long cars sit in the back-left sector: nothing may stand there)
		_box(cols, Vector3(cx, ROOM_H * 0.5, LIFT_AT.z + 0.4), Vector3(0.6, ROOM_H, 0.6))
		_box(guard, Vector3(cx, 0.55, LIFT_AT.z + 0.4), Vector3(0.64, 1.1, 0.64))
	_commit(shell, "BayColumns", cols, conc)
	_commit(shell, "BayColumnGuards", guard, _hazard())
	var lamp := _tool()
	_box(lamp, Vector3(LIFT_AT.x, 4.45, LIFT_AT.z), Vector3(2.6, 0.06, 0.22))
	_commit(shell, "LiftLamp", lamp, _glow(TUBE, 3.0), ShowroomSet.NO_PROBE_LAYER_BIT)
	var wk := _tool()
	var wp := Vector3(LIFT_AT.x + 3.2, 0.0, LIFT_AT.z + 1.4)
	_box(wk, wp + Vector3(0, 0.9, 0), Vector3(1.6, 0.06, 0.7))
	for sx: float in [-0.75, 0.75]:
		for sz: float in [-0.3, 0.3]:
			_box(wk, wp + Vector3(sx, 0.45, sz), Vector3(0.05, 0.9, 0.05))
	_box(wk, wp + Vector3(0, 0.28, 0), Vector3(1.5, 0.04, 0.6))
	_commit(shell, "Workstation", wk, _steel(Color(0.22, 0.23, 0.25)))
	# The lamp's pool on the bay floor: a soft additive white disc, so the bay separates from the dark between. It fades to
	# nothing at its rim: until 2026-12-14 it was one flat 6 m square, and the rear three-quarter camera of a tablet stands
	# on it, so its straight edge crossed the bottom of the frame as a pale slab.
	var pr: float = 3.4
	var pool := _tool()
	for i: int in 24:
		pool.set_color(Color(1, 0.97, 0.9, 0.3))
		pool.add_vertex(LIFT_AT + Vector3(0, 0.012, 0))
		pool.set_color(Color(1, 0.97, 0.9, 0.0))
		for a: float in [TAU * float(i + 1) / 24.0, TAU * float(i) / 24.0]:
			pool.add_vertex(LIFT_AT + Vector3(cos(a) * pr, 0.012, sin(a) * pr))
	_commit(shell, "LiftPool", pool, _vmat(true))
	var scr := _tool()
	_box(scr, wp + Vector3(0.2, 1.1, -0.1), Vector3(0.42, 0.27, 0.02), Basis(Vector3(1, 0, 0), -0.2))
	_commit(shell, "WorkScreen", scr, _glow(Color(0.55, 0.85, 1.0), 2.4))
	if _lo:
		return
	var sp := SpotLight3D.new()
	sp.name = "LiftWork"
	sp.light_color = Color(1.0, 0.98, 0.95)
	sp.light_energy = 40.0
	sp.light_specular = 0.4
	sp.spot_range = 9.0
	sp.spot_angle = 60.0
	shell.add_child(sp)
	_aim(sp, Vector3(LIFT_AT.x - 0.3, 4.3, LIFT_AT.z + 1.2), Vector3(LIFT_AT.x, 1.2, LIFT_AT.z))
	var under := OmniLight3D.new()  # low fill so the underside, the sills and the wheels of the lift car read
	under.name = "LiftUnder"
	under.light_color = Color(1.0, 0.97, 0.92)
	under.light_energy = 6.0
	under.omni_range = 5.0
	under.light_specular = 0.3
	under.position = Vector3(LIFT_AT.x, 0.55, LIFT_AT.z + 1.4)
	shell.add_child(under)
	var stn := SpotLight3D.new()  # a lamp over the workstation
	stn.name = "StationLamp"
	stn.light_color = Color(1.0, 0.98, 0.95)
	stn.light_energy = 18.0
	stn.light_specular = 0.2
	stn.spot_range = 7.0
	stn.spot_angle = 55.0
	shell.add_child(stn)
	_aim(stn, Vector3(LIFT_AT.x + 3.0, 3.4, LIFT_AT.z + 1.0), Vector3(LIFT_AT.x + 3.2, 0.9, LIFT_AT.z + 1.4))


## The other three walls, each built in a node turned so its wall is at local z = -L facing +Z: right with two closed roll-up
## shutters, a steel door and painted boards; left with shelving racks and a steel mezzanine; front with a sliding gate.
static func _side_walls(shell: Node3D) -> void:
	for e: Array in [["WallRight", -PI * 0.5, 10.5, 0], ["WallLeft", PI * 0.5, 10.5, 1], ["WallFront", PI, 11.0, 2]]:
		var n := Node3D.new()
		n.name = e[0]
		n.rotation.y = float(e[1])
		shell.add_child(n)
		var zb: float = -float(e[2])
		var pillars := _tool()
		var guards := _tool()
		for x: float in [-7.5, 0.0, 7.5]:
			_box(pillars, Vector3(x, ROOM_H * 0.5, zb + 0.3), Vector3(0.6, ROOM_H, 0.6))
			_box(guards, Vector3(x, 0.55, zb + 0.3), Vector3(0.64, 1.1, 0.64))
		_commit(n, "Pillars", pillars, _pbr("concrete_wall_006/", Color(0.66, 0.64, 0.6), 0.35, 0.6))
		_commit(n, "PillarGuards", guards, _hazard())
		match int(e[3]):
			0:
				_kit_right(n, zb)
			1:
				_kit_left(n, zb)
			_:
				_kit_front(n, zb)


## Closed roll-up shutters (corrugated, a sliver of cool light under each) and a steel exit door.
static func _kit_right(n: Node3D, zb: float) -> void:
	var lip: StandardMaterial3D = _pbr("corrugated_iron_03/", Color(0.5, 0.48, 0.45), 0.8, 0.8, 0.55)
	lip.cull_mode = BaseMaterial3D.CULL_DISABLED
	lip.metallic = 0.5
	var fr := _tool()
	var spill := _tool()
	for x: float in [-4.6, 4.2]:
		_quad(n, "Shutter", Vector2(3.8, 3.15), Vector3(x, 1.575 + 0.06, zb + 0.1), Vector3(0, 0, 1), lip)
		_box(fr, Vector3(x, 3.3, zb + 0.2), Vector3(4.3, 0.4, 0.36))
		_box(fr, Vector3(x, 0.1, zb + 0.11), Vector3(3.9, 0.09, 0.1))
		for sx: float in [-1.0, 1.0]:
			_box(fr, Vector3(x + sx * 1.95, 1.65, zb + 0.12), Vector3(0.12, 3.3, 0.2))
		_box(spill, Vector3(x, 0.035, zb + 0.14), Vector3(3.7, 0.025, 0.03))
	# the steel door
	_box(fr, Vector3(-0.3, 1.05, zb + 0.1), Vector3(1.05, 2.1, 0.08))
	_box(fr, Vector3(-0.3, 2.14, zb + 0.1), Vector3(1.2, 0.08, 0.14))
	_commit(n, "ShutterFrames", fr, _steel(Color(0.13, 0.135, 0.14)))
	_commit(n, "ShutterSpill", spill, _glow(Color(0.55, 0.7, 1.0), 2.5))
	_racks(n, zb, [-8.6, 9.0])
	_wall_lamp(n, Vector3(-4.6, 3.0, zb), 0.0)
	_wall_lamp(n, Vector3(4.2, 3.0, zb), 0.0)
	_side_dressing(n, zb, -4.6, 4.25, true)


## Layers in front of a wall's shutters or gate, so the views that look at it have a composition behind the car (round 6 red
## team: blank wall): a parts shelf with tyres and cartons at shelf_x, a tool wall over a bench with a vise at tool_x, a warm
## strip lamp over the tool wall and a work lamp over the shelf. extras adds a roll cabinet, a wall cabinet and a compressor.
static func _side_dressing(n: Node3D, zb: float, shelf_x: float, tool_x: float, extras: bool) -> void:
	var steel := _tool()
	var cartons := _tool()
	var red := _tool()
	var tyres := _tool()
	var tools := _tool()
	for dx: float in [-1.6, 0.0, 1.6]:  # parts shelf: five shelves, uprights, loaded
		for sz: float in [0.12, 0.62]:
			_box(steel, Vector3(shelf_x + dx, 1.4, zb + 0.15 + sz), Vector3(0.06, 2.8, 0.06))
	for yy: float in [0.3, 0.95, 1.6, 2.25, 2.8]:
		_box(steel, Vector3(shelf_x, yy, zb + 0.46), Vector3(3.2, 0.04, 0.58))
	for i: int in 4:
		_box(cartons, Vector3(shelf_x - 1.2 + 0.78 * float(i), 1.1, zb + 0.46), Vector3(0.62, 0.3 + 0.06 * float(i % 2), 0.44), Basis(Vector3(0, 1, 0), 0.07 * float(i - 1)))
		_box(cartons, Vector3(shelf_x - 1.0 + 0.9 * float(i), 1.75, zb + 0.46), Vector3(0.5, 0.36, 0.42))
	for i: int in 3:
		_cyl(tyres, Vector3(shelf_x - 1.0 + 1.2 * float(i), 0.62, zb + 0.46), 0.3, 0.2, Basis(Vector3(1, 0, 0), PI * 0.5), -1.0, 14)
		_cyl(tyres, Vector3(shelf_x - 1.0 + 1.2 * float(i), 0.62, zb + 0.66), 0.3, 0.2, Basis(Vector3(1, 0, 0), PI * 0.5), -1.0, 14)
		_cyl(red, Vector3(shelf_x - 1.3 + 0.5 * float(i), 2.4, zb + 0.4), 0.07, 0.22, Basis(), -1.0, 8)  # oil cans
		_cyl(red, Vector3(shelf_x - 1.3 + 0.5 * float(i), 2.4, zb + 0.6), 0.07, 0.22, Basis(), -1.0, 8)
	# tool wall: pegboard over a bench, hung tools
	_quad(n, "SidePegboard", Vector2(3.3, 1.3), Vector3(tool_x, 2.15, zb + 0.16), Vector3(0, 0, 1), _pegmat())
	for i: int in 11:
		var tx: float = tool_x - 1.5 + 0.3 * float(i)
		_box(tools, Vector3(tx, 2.2 + 0.12 * float(i % 3), zb + 0.2), Vector3(0.035, 0.38 + 0.07 * float(i % 4), 0.02))
		_box(tools, Vector3(tx, 2.2 + 0.12 * float(i % 3) + 0.24, zb + 0.2), Vector3(0.08, 0.05, 0.02))
	_box(steel, Vector3(tool_x, 1.52, zb + 0.22), Vector3(3.3, 0.03, 0.14))  # tool shelf under the board
	_box(steel, Vector3(tool_x, 0.92, zb + 0.4), Vector3(3.3, 0.06, 0.62))  # bench top
	for i: int in 3:
		_box(steel, Vector3(tool_x - 1.45 + 1.45 * float(i), 0.45, zb + 0.4), Vector3(0.9, 0.9, 0.56))  # drawer units
		_box(tools, Vector3(tool_x - 1.45 + 1.45 * float(i), 0.62, zb + 0.69), Vector3(0.7, 0.05, 0.02))
	_box(tools, Vector3(tool_x + 1.05, 1.06, zb + 0.45), Vector3(0.22, 0.2, 0.24))  # the vise
	_cyl(red, Vector3(tool_x - 1.05, 1.1, zb + 0.4), 0.09, 0.25, Basis(), -1.0, 8)
	if extras:  # roll cabinet and wall cabinet between the shutter and the door, a compressor beside the door
		_box(red, Vector3(-1.75, 0.55, zb + 0.45), Vector3(0.9, 1.1, 0.6))
		_box(red, Vector3(-1.75, 1.16, zb + 0.45), Vector3(0.96, 0.06, 0.64))
		_box(tools, Vector3(-1.75, 0.85, zb + 0.76), Vector3(0.7, 0.04, 0.03))
		_box(tools, Vector3(-1.75, 0.55, zb + 0.76), Vector3(0.7, 0.04, 0.03))
		_box(steel, Vector3(-1.75, 1.9, zb + 0.35), Vector3(0.8, 1.2, 0.36))
		_cyl(steel, Vector3(1.4, 0.62, zb + 0.5), 0.26, 1.0, Basis(Vector3(0, 0, 1), PI * 0.5), -1.0, 14)
		for lx: float in [1.05, 1.75]:
			_box(steel, Vector3(lx, 0.25, zb + 0.5), Vector3(0.05, 0.5, 0.3))
	_commit(n, "SideSteel", steel, _steel(Color(0.2, 0.22, 0.26)))
	_commit(n, "SideCartons", cartons, _plain(Color(0.45, 0.34, 0.2), 0.85))
	_commit(n, "SideRed", red, _plain(Color(0.6, 0.07, 0.05), 0.45, 0.3))
	_commit(n, "SideTyres", tyres, _plain(Color(0.03, 0.03, 0.035), 0.8))
	_commit(n, "SideTools", tools, _steel(Color(0.5, 0.52, 0.55)))
	if extras:
		var led := _tool()  # the roll cabinet's LED: a red status strip over the drawers
		_box(led, Vector3(-1.75, 1.0, zb + 0.77), Vector3(0.7, 0.02, 0.02))
		_commit(n, "CabinetLED", led, _glow(Color(1.0, 0.1, 0.08), 3.0))
	var strip := _tool()  # white strip over the tool wall and a work lamp over the shelf
	_box(strip, Vector3(tool_x, 3.0, zb + 0.28), Vector3(2.6, 0.06, 0.1))
	_cyl(strip, Vector3(shelf_x, 3.15, zb + 0.46), 0.14, 0.18, Basis(), 0.04, 10)
	_commit(n, "SideLamps", strip, _glow(AMBER, 3.0))


static func _pegmat() -> StandardMaterial3D:
	var peg := StandardMaterial3D.new()
	peg.albedo_texture = _tex(PEGBOARD)
	peg.albedo_color = Color(0.5, 0.52, 0.5)
	peg.roughness = 0.7
	peg.uv1_scale = Vector3(3.0, 1.2, 1.0)
	return peg


## Steel shelving racks with cartons and yellow crates, at the given positions along a wall.
static func _racks(n: Node3D, zb: float, xs: Array) -> void:
	var rack := _tool()
	var boxes := _tool()
	var crates := _tool()
	for x: float in xs:
		for sx: float in [-1.2, 1.2]:
			for sz: float in [0.1, 0.62]:
				_box(rack, Vector3(x + sx, 1.1, zb + 0.15 + sz), Vector3(0.05, 2.2, 0.05))
		for yy: float in [0.25, 0.85, 1.45, 2.05]:
			_box(rack, Vector3(x, yy, zb + 0.46), Vector3(2.5, 0.04, 0.6))
			for i: int in 3:
				_box(boxes, Vector3(x - 0.8 + 0.8 * float(i), yy + 0.14, zb + 0.46), Vector3(0.6, 0.24, 0.45), Basis(Vector3(0, 1, 0), 0.08 * float(i)))
		_box(crates, Vector3(x + 0.4, 0.4, zb + 0.46), Vector3(0.5, 0.3, 0.4))
	_commit(n, "Racks", rack, _steel(Color(0.12, 0.16, 0.3)))
	_commit(n, "RackBoxes", boxes, _plain(Color(0.42, 0.32, 0.2), 0.85))
	_commit(n, "RackCrates", crates, _plain(Color(0.7, 0.52, 0.06), 0.6))


## Steel shelving racks with crates and boxes, and a steel mezzanine along the wall with a rail, posts and hanging lamps.
static func _kit_left(n: Node3D, zb: float) -> void:
	_racks(n, zb, [-6.3, -3.0])
	# the mezzanine: deck, edge beam, posts, rail and a hung lamp each
	var deck := _tool()
	var y: float = 3.0
	var x0: float = 2.2
	var x1: float = 9.9
	_box(deck, Vector3((x0 + x1) * 0.5, y, zb + 1.5), Vector3(x1 - x0, 0.08, 3.0))
	_box(deck, Vector3((x0 + x1) * 0.5, y - 0.18, zb + 2.95), Vector3(x1 - x0, 0.3, 0.05))
	_box(deck, Vector3((x0 + x1) * 0.5, y - 0.12, zb + 2.95), Vector3(x1 - x0, 0.03, 0.2))
	for x: float in [x0 + 0.3, 6.0, x1 - 0.3]:
		_box(deck, Vector3(x, y * 0.5, zb + 2.9), Vector3(0.14, y, 0.14))
	_box(deck, Vector3((x0 + x1) * 0.5, y + 1.0, zb + 3.0), Vector3(x1 - x0, 0.05, 0.05))
	var xx: float = x0
	while xx <= x1:
		_box(deck, Vector3(xx, y + 0.5, zb + 3.0), Vector3(0.03, 1.0, 0.03))
		xx += 0.5
	_box(deck, Vector3((x0 + x1) * 0.5, y + 0.55, zb + 3.0), Vector3(x1 - x0, 0.03, 0.03))
	_commit(n, "Mezzanine", deck, _steel(Color(0.17, 0.18, 0.19)))
	var lamps := _tool()
	for x: float in [4.0, 8.0]:
		_ball(lamps, Vector3(x, 2.6, zb + 2.0), 0.1)
	_commit(n, "MezzLamps", lamps, _glow(AMBER, 3.0))
	_wall_lamp(n, Vector3(-4.6, 2.9, zb), 0.0)
	_label_in(n, "DEPO", Vector3(6.0, 3.9, zb + 0.06), 0.5, Color(0.92, 0.78, 0.25))


## The row of numbered roll-up shutters (collection backdrop): four service bays between the hazard-guarded pillars, each
## with a closed corrugated curtain, a steel frame, a white LED strip over it, a status lamp and a sliver of cool light.
static func _kit_front(n: Node3D, zb: float) -> void:
	var lip: StandardMaterial3D = _pbr("corrugated_iron_03/", Color(0.5, 0.5, 0.5), 0.8, 0.8, 0.55)
	lip.cull_mode = BaseMaterial3D.CULL_DISABLED
	lip.metallic = 0.5
	var fr := _tool()
	var spill := _tool()
	var led := _tool()
	var ok := _tool()
	var busy := _tool()
	var bays: Array = [[-9.0, 2.4], [-3.75, 4.8], [3.75, 4.8], [9.0, 2.4]]
	for i: int in bays.size():
		var x: float = bays[i][0]
		var wd: float = bays[i][1]
		_quad(n, "Shutter", Vector2(wd, 3.3), Vector3(x, 1.65, zb + 0.1), Vector3(0, 0, 1), lip)
		_box(fr, Vector3(x, 3.45, zb + 0.2), Vector3(wd + 0.4, 0.4, 0.36))
		_box(fr, Vector3(x, 0.1, zb + 0.11), Vector3(wd + 0.1, 0.09, 0.1))
		for sx: float in [-1.0, 1.0]:
			_box(fr, Vector3(x + sx * (wd * 0.5 + 0.05), 1.65, zb + 0.12), Vector3(0.12, 3.3, 0.2))
		_box(spill, Vector3(x, 0.035, zb + 0.14), Vector3(wd - 0.1, 0.025, 0.03))
		_box(led, Vector3(x, 3.1, zb + 0.4), Vector3(wd * 0.8, 0.05, 0.08))
		_box(ok if i % 2 == 0 else busy, Vector3(x + wd * 0.5 - 0.25, 3.0, zb + 0.4), Vector3(0.09, 0.09, 0.05))
		if i == 0:
			_label(n, "BOKS 2", Vector3(x, 0.5, zb + 0.14), 0.22, Color(0.92, 0.92, 0.88))
	_commit(n, "ShutterFrames", fr, _steel(Color(0.13, 0.135, 0.14)))
	_commit(n, "ShutterSpill", spill, _glow(Color(0.55, 0.7, 1.0), 2.5))
	_commit(n, "BayLED", led, _glow(AMBER, 3.2))
	_commit(n, "BayFree", ok, _glow(Color(0.1, 1.0, 0.3), 3.0))
	_commit(n, "BayBusy", busy, _glow(Color(1.0, 0.12, 0.08), 3.0))


## Hand-painted trade boards from the Dolapdere atlas (4 x 2 cells), one mesh.
static func _boards(n: Node3D, zb: float, cells: Array, at: Array) -> void:
	var st := _tool()
	var boxes: Array = []
	for i: int in cells.size():
		var cell: int = int(cells[i][0])
		var p: Vector3 = at[i]
		var u: float = float(cell % 4) * 0.25
		var v: float = float(cell / 4) * 0.5
		var h: float = 0.62
		var z: float = zb + 0.05
		_face(st, Vector3(p.x - h, p.y - h, z), Vector3(p.x + h, p.y - h, z), Vector3(p.x + h, p.y + h, z), Vector3(p.x - h, p.y + h, z), Vector3(0, 0, 1), Rect2(u, v + 0.5, 0.25, -0.5))
		boxes.append(AABB(Vector3(p.x - h, p.y - h, z - 0.01), Vector3(2.0 * h, 2.0 * h, 0.02)))
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tex("res://assets/world/istanbul_dolapdere/dd_blades.png")
	m.roughness = 0.8
	m.emission_enabled = true
	m.emission_texture = m.albedo_texture
	m.emission = Color(1, 1, 1)
	m.emission_energy_multiplier = 0.3
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi: MeshInstance3D = _commit(n, "Boards", st, m)
	mi.set_meta("board_aabbs", boxes)  # one box a board, in the mesh's space
	mi.add_to_group(BOARD_GROUP)


## A wall lamp: a small emissive head on a bracket and, outside the Low preset, a warm spot washing the wall below it, so the
## side and rear walls have light and shade.
static func _wall_lamp(n: Node3D, at: Vector3, _unused: float) -> void:
	var st := _tool()
	_box(st, at + Vector3(0, 0, 0.12), Vector3(0.05, 0.05, 0.24))
	_ball(st, at + Vector3(0, -0.04, 0.3), 0.08)
	_commit(n, "WallLampHead", st, _glow(AMBER, 3.0))
	if _lo:
		return
	var sp := SpotLight3D.new()
	sp.name = "WallLamp"
	sp.light_color = Color(1.0, 0.97, 0.92)
	sp.light_energy = 5.0
	sp.light_specular = 0.0
	sp.spot_range = 7.0
	sp.spot_angle = 48.0
	n.add_child(sp)
	sp.transform = Transform3D(Basis.looking_at(Vector3(0.0, -1.0, -0.7), Vector3.UP), at + Vector3(0, -0.1, 0.4))


## A painted sign letter run: a Label3D in a turned wall node.
static func _label_in(n: Node3D, text: String, pos: Vector3, size_m: float, col: Color) -> Label3D:
	return _label(n, text, pos, size_m, col)


## Mid-depth floor props that layer the room: oil drums and a pallet of cartons by the right wall, an engine on a stand under a
## hoist on the left, a creeper and jack stands.
static func _floor_props(shell: Node3D) -> void:
	# a trolley jack under the lifted car and a tool cart by the tool bay (few props, each one strong). The jack stood 2.8 m
	# in front of the lift until 2026-12-14: the rear three-quarter camera stands there (within a metre of it on a phone),
	# and its red handle crossed the frame as a pipe. Under the lift it is inside the corner the camera never enters
	# (garage.gd _update_camera: shell x > 2.9 and z < -6.8), so from any camera near it, it is behind the lens.
	var jack := _tool()
	var jp := Vector3(LIFT_AT.x - 0.3, 0.0, LIFT_AT.z + 0.5)
	_box(jack, jp + Vector3(0, 0.14, 0), Vector3(0.95, 0.12, 0.3))
	_box(jack, jp + Vector3(0.35, 0.26, 0), Vector3(0.3, 0.16, 0.22))
	_cyl(jack, jp + Vector3(-0.1, 0.34, 0), 0.025, 0.7, Basis(Vector3(0, 0, 1), 1.1), -1.0, 8)
	_cyl(jack, jp + Vector3(0.52, 0.34, 0), 0.05, 0.12, Basis(), -1.0, 8)
	for wx: float in [-0.45, 0.45]:
		for wz: float in [-0.16, 0.16]:
			_cyl(jack, jp + Vector3(wx, 0.05, wz), 0.05, 0.05, Basis(Vector3(1, 0, 0), PI * 0.5), -1.0, 8)
	_commit(shell, "TrolleyJack", jack, _plain(Color(0.6, 0.06, 0.05), 0.4, 0.4))
	var cart := _tool()
	var cp := Vector3(-5.2, 0.0, -ROOM_BACK + 3.4)
	_box(cart, cp + Vector3(0, 0.55, 0), Vector3(0.9, 0.8, 0.55))
	_box(cart, cp + Vector3(0, 1.0, 0), Vector3(0.96, 0.05, 0.6))
	for wx: float in [-0.38, 0.38]:
		for wz: float in [-0.2, 0.2]:
			_cyl(cart, cp + Vector3(wx, 0.08, wz), 0.07, 0.05, Basis(Vector3(1, 0, 0), PI * 0.5), -1.0, 8)
	_commit(shell, "ToolCart", cart, _plain(Color(0.12, 0.3, 0.55), 0.4, 0.4))
	var led := _tool()  # the cart's drawer LED: a cold cyan line (a visible source of colour)
	_box(led, cp + Vector3(0, 0.93, 0.29), Vector3(0.7, 0.02, 0.02))
	_commit(shell, "CartLED", led, _glow(Color(0.2, 0.9, 1.0), 3.0))
	# a creeper and jack stands by the lift
	var cr := _tool()
	_box(cr, Vector3(LIFT_AT.x + 2.6, 0.08, LIFT_AT.z + 1.4), Vector3(0.45, 0.06, 1.0))
	for sz: float in [-0.5, 0.5]:
		_box(cr, Vector3(LIFT_AT.x + 2.9, 0.2, LIFT_AT.z - 1.2 + sz * 0.5), Vector3(0.22, 0.4, 0.22))
	_commit(shell, "Creeper", cr, _plain(Color(0.12, 0.12, 0.13), 0.6, 0.3))


## Yellow floor lines (a walkway along the back wall, the lift's box), oil stains, and soft contact darkening under the
## furniture.
static func _floor_marks(shell: Node3D) -> void:
	var ln := _tool()
	var y: float = 0.004
	_box(ln, Vector3(0, y, -ROOM_BACK + 1.6), Vector3(ROOM_HALF_W * 2.0 - 1.0, 0.006, 0.1))
	var o := LIFT_AT
	for sx: float in [-2.1, 2.1]:
		_box(ln, o + Vector3(sx, y, 0.0), Vector3(0.1, 0.006, 4.6))
	for sz: float in [-2.3, 2.3]:
		_box(ln, o + Vector3(0.0, y, sz), Vector3(4.3, 0.006, 0.1))
	_commit(shell, "FloorLines", ln, _plain(Color(0.3, 0.23, 0.07), 0.7))  # worn, low-contrast bay lines: only round the background lift bay
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.8))
	g.set_color(1, Color(0, 0, 0, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 64
	gt.height = 64
	var st := _tool()
	var blobs: Array = [[LIFT_AT + Vector3(0.3, 0, 0.2), 2.2], [LIFT_AT + Vector3(-0.8, 0, -0.3), 1.0], [Vector3(-2.5, 0, 3.0), 1.3], [Vector3(2.8, 0, -2.2), 1.1],
		[Vector3(BENCH_X, 0, -ROOM_BACK + 1.0), 2.8], [Vector3(-8.0, 0, -ROOM_BACK + 1.0), 3.0], [Vector3(9.0, 0, -ROOM_BACK + 1.7), 1.6], [Vector3(2.5, 0, -ROOM_BACK + 0.6), 2.0]]
	for b: Array in blobs:
		var c: Vector3 = b[0]
		var r: float = float(b[1])
		_face(st, c + Vector3(-r, 0.008, r), c + Vector3(r, 0.008, r), c + Vector3(r, 0.008, -r), c + Vector3(-r, 0.008, -r), Vector3(0, 1, 0))
	var sm := StandardMaterial3D.new()
	sm.albedo_texture = gt
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color(0.02, 0.018, 0.016, 1.0)
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	_commit(shell, "FloorStains", st, sm)


## The ceiling slab with fluorescent tubes on chains and cage work lamps on cables.
static func _ceiling(shell: Node3D) -> void:
	var slab: StandardMaterial3D = _pbr("concrete_panels/", Color(0.3, 0.3, 0.31), 0.3, 0.5)
	slab.cull_mode = BaseMaterial3D.CULL_DISABLED
	_quad(shell, "Ceiling", Vector2(ROOM_HALF_W * 2.0, ROOM_BACK + ROOM_FRONT), Vector3(0, ROOM_H, (ROOM_FRONT - ROOM_BACK) * 0.5), Vector3(0, -1, 0), slab)
	var chains := _tool()
	var row_i: int = 0
	for row: float in [-7.2, -4.4, 0.0, 2.0]:
		var tubes := _tool()  # one mesh a row; hard-edged lights stay out of the reflection probe (the paint mirrors the soft strips)
		var x: float = -8.0
		while x < 8.5:
			_box(tubes, Vector3(x, 4.45, row), Vector3(1.25, 0.05, 0.14))
			_box(chains, Vector3(x - 0.5, 4.8, row), Vector3(0.012, 0.7, 0.012))
			_box(chains, Vector3(x + 0.5, 4.8, row), Vector3(0.012, 0.7, 0.012))
			_box(chains, Vector3(x, 4.5, row), Vector3(1.3, 0.03, 0.2))  # the fixture's reflector
			x += 2.6
		_fx(_commit(shell, "CeilingPanel%d" % row_i, tubes, _fade(TUBE, 2.6), ShowroomSet.NO_PROBE_LAYER_BIT))
		row_i += 1
	_fx(_commit(shell, "TubeChains", chains, _fade(Color(0.1, 0.1, 0.11), 1.0)))
	var lamps := _tool()  # flat white LED fixtures hard against the ceiling over the work zones
	for p: Vector3 in _lamp_points():
		_box(lamps, Vector3(p.x, ROOM_H - 0.1, p.z), Vector3(1.0, 0.06, 0.3))
	_fx(_commit(shell, "LightGrid", lamps, _fade(AMBER, 3.2), ShowroomSet.NO_PROBE_LAYER_BIT))

static func _lamp_points() -> Array[Vector3]:
	return [Vector3(9.0, 4.2, -ROOM_BACK + 1.7), Vector3(BENCH_X, 4.3, -ROOM_BACK + 1.1), Vector3(LIFT_AT.x, 4.5, LIFT_AT.z), Vector3(-8.0, 4.4, -ROOM_BACK + 1.2), Vector3(2.4, 4.5, -ROOM_BACK + 1.1)]


## The room's practicals and washes: cool tubes over the floor, warm lamps over the bays, the shutter's cool spill.
static func _lights(shell: Node3D) -> void:
	for sgn: float in [-1.0, 1.0]:
		var sp := SpotLight3D.new()
		sp.name = "PanelSpot%s" % ("L" if sgn < 0.0 else "R")
		sp.light_color = Color(1.0, 0.98, 0.95)
		sp.light_energy = 3.2
		sp.light_specular = 0.0
		sp.spot_range = 12.0
		sp.spot_angle = 34.0
		shell.add_child(sp)
		_aim(sp, Vector3(2.6 * sgn, ROOM_H - 0.8, -1.0), Vector3(0.0, 0.5, 0.0))
	var wash := SpotLight3D.new()
	wash.name = "WallWash"
	wash.light_color = Color(1.0, 0.97, 0.92)
	wash.light_energy = 2.5
	wash.spot_range = 14.0
	wash.spot_angle = 56.0
	shell.add_child(wash)
	_aim(wash, Vector3(1.0, 4.4, -4.0), Vector3(2.0, 2.4, -ROOM_BACK))
	var rim := SpotLight3D.new()
	rim.name = "RimBack"
	rim.light_color = Color(0.9, 0.94, 1.0)
	rim.light_energy = 1.0  # 6.0 until 2026-12-14: it stands on the side the side and rear three-quarter views look from, and lit that flank flat from the front (a white car had no shade left on it)
	rim.light_specular = 0.25
	rim.spot_range = 9.0
	rim.spot_angle = 30.0
	shell.add_child(rim)
	_aim(rim, Vector3(0.0, 2.7, -4.6), Vector3(0.0, 0.7, 0.0))
	if _lo:
		return
	var warm_at: Array[Vector3] = _lamp_points()
	for i: int in warm_at.size():
		if i == 4:
			continue
		var o := OmniLight3D.new()
		o.name = "Practical%d" % i
		o.light_color = Color(1.0, 0.97, 0.92)
		o.light_energy = 1.4
		o.omni_range = 5.0
		o.light_specular = 0.2
		o.position = warm_at[i] - Vector3(0, 0.2, 0)
		shell.add_child(o)
	var bench := SpotLight3D.new()  # the work lamp over the bench: a warm pool on the pegboard and the locker
	bench.name = "BenchLamp"
	bench.light_color = Color(1.0, 0.97, 0.92)
	bench.light_energy = 14.0
	bench.light_specular = 0.2
	bench.spot_range = 8.0
	bench.spot_angle = 40.0
	shell.add_child(bench)
	_aim(bench, Vector3(BENCH_X - 0.6, 3.4, -ROOM_BACK + 2.6), Vector3(BENCH_X - 0.4, 1.5, -ROOM_BACK + 0.2))
	var cool := OmniLight3D.new()
	cool.name = "ShutterSpill"
	cool.light_color = Color(0.5, 0.65, 1.0)
	cool.light_energy = 2.4
	cool.omni_range = 7.0
	cool.light_specular = 0.3
	cool.position = Vector3(BAY_X, 1.4, -ROOM_BACK + 1.2)
	shell.add_child(cool)


## The car's floor: plain matte concrete with a few tyre marks and two or three oil stains (V3: no bay lines at the hero; the
## floor shader makes the stains and the area under the car glossier). Named TyreMarks and OilStains for the tests.
static func _floor_wear(parent: Node3D) -> void:
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.4))
	g.set_color(1, Color(0, 0, 0, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 64
	gt.height = 64
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = gt
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.012, 0.012, 0.014, 1.0)
	mat.roughness = 0.6
	mat.metallic_specular = 0.05
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var st := _tool()
	for b: Array in OIL_BLOBS:
		var c: Vector3 = b[0]
		var r: Vector2 = b[1]
		_face(st, c + Vector3(-r.x, 0.008, r.y), c + Vector3(r.x, 0.008, r.y), c + Vector3(r.x, 0.008, -r.y), c + Vector3(-r.x, 0.008, -r.y), Vector3(0, 1, 0))
	_commit(parent, "OilStains", st, mat)
	# tyre marks: long soft dark streaks where the wheels turn in and out of the bay (no hard edges)
	var tm := _tool()
	for t: Array in [[Vector3(-0.9, 0, 3.4), Vector2(0.16, 1.6)], [Vector3(0.95, 0, 3.6), Vector2(0.16, 1.4)], [Vector3(-0.2, 0, -4.7), Vector2(0.7, 0.2)], [Vector3(1.3, 0, -3.2), Vector2(0.14, 0.9)]]:
		var tc: Vector3 = t[0]
		var tr: Vector2 = t[1]
		_face(tm, tc + Vector3(-tr.x, 0.007, tr.y), tc + Vector3(tr.x, 0.007, tr.y), tc + Vector3(tr.x, 0.007, -tr.y), tc + Vector3(-tr.x, 0.007, -tr.y), Vector3(0, 1, 0))
	_commit(parent, "TyreMarks", tm, mat)


## Exposed ceiling services over the room: a rectangular duct, a round spiral duct with a stub to a wall fan, two cable
## trays and a red sprinkler main with drops and heads. Flat shapes that fade under the HUD like the other ceiling parts.
static func _ceiling_services(shell: Node3D) -> void:
	var duct := _tool()
	var tray := _tool()
	var pipe := _tool()
	var cy: float = ROOM_H - 0.5
	_box(duct, Vector3(0, cy, -6.45), Vector3(ROOM_HALF_W * 2.0 - 1.0, 0.5, 0.75))
	for xi: int in range(-9, 10, 3):
		_box(duct, Vector3(float(xi), cy, -6.45), Vector3(0.1, 0.58, 0.83))  # flanges
	_cyl(duct, Vector3(-5.6, cy + 0.1, 0.5), 0.3, 17.0, Basis(Vector3(1, 0, 0), PI * 0.5), -1.0, 16)
	for zi: int in range(-6, 9, 3):
		_cyl(duct, Vector3(-5.6, cy + 0.1, float(zi)), 0.33, 0.12, Basis(Vector3(1, 0, 0), PI * 0.5), -1.0, 16)
	_cyl(duct, Vector3(-9.4, cy + 0.1, 8.0), 0.3, 2.6, Basis(Vector3(0, 0, 1), PI * 0.5), -1.0, 12)
	for tz: float in [-2.1, 2.2]:
		for sd: float in [-0.25, 0.25]:
			_box(tray, Vector3(0, ROOM_H - 0.32, tz + sd), Vector3(ROOM_HALF_W * 2.0 - 2.0, 0.08, 0.03))
		var rx: float = -9.0
		while rx < 9.0:
			_box(tray, Vector3(rx, ROOM_H - 0.32, tz), Vector3(0.03, 0.03, 0.5))
			rx += 0.55
	for pz: float in [-9.3]:
		_cyl(pipe, Vector3(0, ROOM_H - 0.12, pz), 0.04, ROOM_HALF_W * 2.0 - 1.0, Basis(Vector3(0, 0, 1), PI * 0.5), -1.0, 8)
		var hx: float = -8.4
		while hx < 8.5:
			_cyl(pipe, Vector3(hx, ROOM_H - 0.3, pz), 0.012, 0.3, Basis(), -1.0, 6)
			_ball(pipe, Vector3(hx, ROOM_H - 0.46, pz), 0.04)
			hx += 2.8
	_fx(_commit(shell, "ServiceDucts", duct, _fade(Color(0.36, 0.37, 0.39), 1.0)))
	_fx(_commit(shell, "ServiceTrays", tray, _fade(Color(0.2, 0.2, 0.21), 1.0)))
	_fx(_commit(shell, "ServicePipes", pipe, _fade(Color(0.55, 0.05, 0.04), 1.0)))

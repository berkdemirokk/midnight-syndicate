extends RefCounted
## STREET EMPIRE garage, wave 5 (owner reference 11_GARAGE_ART_DIRECTION, 2026-12-04): a concrete and glass car gallery.
## Built in room space (+X to the right of the default camera, -Z toward the back wall) under one turned shell:
## - back wall of board-formed concrete with the STREET EMPIRE sign (the brand wordmark texture), a red light column and
##   a vitrine; above it on the left a mezzanine with glass railing, warm interior (wood, lamps, furniture, plants);
## - the right wall is a window wall: mullions over one Istanbul night skyline picture (Galata, hillside) set beyond
##   the glass, plus a cool spot from it onto the car: cool window light against the warm interior;
## - dark ceiling with rectangular softboxes (four over the car, a grid of strips along the room);
## - polished concrete floor (ShowroomSet floor shader, planar mirror on Medium and High), a thin red light ring.
## Low gets the same room with fewer lights. Everything is Mobile-renderer features, merged meshes where it can be.

const SHOWROOM_SET: Script = preload("res://world/garage_set/showroom_set.gd")
const CITY_PHOTO: String = "res://assets/world/far_photo/garage_skyline_night.jpg"
const WORDMARK: String = "res://assets/branding/wordmark_street_empire.png"
const CONCRETE: String = "res://assets/textures/cc0/brushed_concrete_03/basecolor.jpg"  ## CC0 Poly Haven
const WALL_DIR: String = "res://assets/textures/cc0/concrete_wall_006/"  ## CC0 Poly Haven: smooth board-formed concrete
const DADO: String = "res://assets/textures/cc0/concrete_tile_facade/"  ## CC0 Poly Haven: graphite panels
const WOOD_DIR: String = "res://assets/textures/cc0/dark_wooden_planks/"  ## CC0 Poly Haven: the mezzanine's warm wall
const ROOM_HALF_W: float = 10.5
const ROOM_BACK: float = 10.5  ## the back wall's distance behind the car (-Z)
const ROOM_FRONT: float = 11.0
const ROOM_H: float = 5.3
const ROOM_TURN: float = 3.833 + 0.5  ## faces the shell's back wall away from the overview camera (yaw -2.45), turned so the window wall shows
const MEZZ_Y: float = 2.9  ## underside of the mezzanine slab
const MEZZ_DEPTH: float = 4.2
const MEZZ_X0: float = -9.5
const MEZZ_X1: float = -3.6  ## the slab's free end; the arched window bay opens beyond it
## The sign hangs on the back wall at the mezzanine's end, left of the car: behind the car its lower edge met the roof of
## every car and on the phone its top met the camera tab bar (round 3 score). Narrow enough to stay right of the stat
## column and left of the car in every class framing.
const SIGN_X: float = 3.4  ## upper centre-right on the slats: clear of the left info column, the top bar and the car in both profiles
const SIGN_Y: float = 2.45
const SIGN_W: float = 1.5
const COLUMN_X: float = 7.75  ## the red light column, where the old sign's right end put it
const WASH_X: float = 4.6  ## the wall wash keeps lighting the wall behind the car
const PLANT: String = "res://assets/world/props_cc0/potted_plant.glb"  ## CC0 Poly Haven potted_plant_02, 0.84 m tall
const ARCH_X: float = -0.9  ## the arched window bay on the back wall: centre x, half width, sill and spring heights
const ARCH_R: float = 1.9
const ARCH_SILL: float = 0.5
const ARCH_SPRING: float = 2.7
const LIFT_X: float = 6.8  ## the glass car-lift tower at the right back: centre, radius, height
const LIFT_Z: float = -9.0
const LIFT_R: float = 1.2
const LIFT_H: float = 4.9
const LIFT_CARS: Array = [["noctra_sable", 0.2, 0.45], ["kestrel_vanta", 2.1, 2.2]]  ## id, platform height, yaw
const GOLD: Color = Color(1.0, 0.66, 0.26)  ## the stage LED ring, lift rings and brass details
const RED: Color = Color(0.941, 0.267, 0.196)
const PANEL_COLOUR: Color = Color(1.0, 0.97, 0.93)

static var _lo: bool = false


static func build(parent: Node3D, floor_material: ShaderMaterial, turntable_r: float, plate_y: float) -> void:
	_lo = Settings.get_preset_id() == "low"
	_floor(floor_material)
	var shell := Node3D.new()
	shell.name = "ShowroomShell"
	shell.rotation.y = ROOM_TURN
	parent.add_child(shell)
	_walls(shell)
	_back_wall_details(shell)
	_slat_wall(shell)
	_arch_window(shell)
	_lift_tower(shell)
	_window_wall(shell)
	_mezzanine(shell)
	_ceiling(shell)
	_lights(shell)
	_turntable_glow(parent, turntable_r, plate_y)


static func _floor(m: ShaderMaterial) -> void:
	if ResourceLoader.exists(CONCRETE):
		m.set_shader_parameter("concrete_tex", load(CONCRETE))
		m.set_shader_parameter("concrete_on", 1.0)
		m.set_shader_parameter("concrete_tile_m", 3.0)
		m.set_shader_parameter("concrete_gain", 0.05)
	m.set_shader_parameter("roughness_base", 0.2)
	m.set_shader_parameter("rough_var", 0.2)
	m.set_shader_parameter("reflection_strength", 0.9)
	m.set_shader_parameter("reflection_smear", 0.014)
	m.set_shader_parameter("pool_radius", 6.5)
	m.set_shader_parameter("fade_start", 12.0)
	m.set_shader_parameter("fade_end", 21.0)
	m.set_shader_parameter("fade_colour", Color(0.03, 0.034, 0.042))


# --- helpers -------------------------------------------------------------------------------------------------------

static func _quad(parent: Node3D, nm: String, size: Vector2, pos: Vector3, normal: Vector3, mat: Material, layers: int = 1) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	mi.material_override = mat
	var up: Vector3 = Vector3.UP if absf(normal.y) < 0.99 else Vector3.FORWARD
	mi.transform = Transform3D(Basis.looking_at(-normal, up), pos)  # a quad's front is +Z
	mi.layers = layers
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


static func _ball(st: SurfaceTool, centre: Vector3, r: float, squash: float = 1.0) -> void:
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0 * squash
	sm.radial_segments = 12
	sm.rings = 6
	st.append_from(sm, 0, Transform3D(Basis(), centre))


static func _commit(parent: Node3D, nm: String, st: SurfaceTool, mat: Material, layers: int = 1) -> MeshInstance3D:
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.layers = layers
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _unshaded(col: Color, tex: Texture2D = null) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	m.albedo_texture = tex
	m.disable_fog = true
	return m


static func _emissive(col: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col * 0.1
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	return m


static func _steel() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.09, 0.095, 0.105)
	m.metallic = 0.75
	m.roughness = 0.36
	return m


static func _pbr(dir: String, tint: Color, tiles: Vector2, normal_scale: float = 0.4) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.roughness = 0.62
	m.uv1_scale = Vector3(tiles.x, tiles.y, 1.0)
	if ResourceLoader.exists(dir + "basecolor.jpg"):
		m.albedo_texture = load(dir + "basecolor.jpg") as Texture2D
	if ResourceLoader.exists(dir + "normal.jpg"):
		m.normal_enabled = true
		m.normal_texture = load(dir + "normal.jpg") as Texture2D
		m.normal_scale = normal_scale
	if ResourceLoader.exists(dir + "roughness.jpg"):
		m.roughness_texture = load(dir + "roughness.jpg") as Texture2D
	return m


# --- room ----------------------------------------------------------------------------------------------------------

## Back, left and front walls (inward faces). The right wall is the window wall.
static func _walls(shell: Node3D) -> void:
	var w: float = ROOM_HALF_W * 2.0
	var d: float = ROOM_BACK + ROOM_FRONT
	var back: StandardMaterial3D = _pbr("res://assets/textures/cc0/brushed_concrete_03/", Color(0.8, 0.86, 1.0), Vector2(6.0, 1.7), 0.35)
	_quad(shell, "BackWall", Vector2(w, ROOM_H), Vector3(0.0, ROOM_H * 0.5, -ROOM_BACK), Vector3(0, 0, 1), back)
	var side: StandardMaterial3D = _pbr(DADO, Color(0.7, 0.72, 0.78), Vector2(7.0, 1.4), 0.6)
	_quad(shell, "LeftWall", Vector2(d, ROOM_H), Vector3(-ROOM_HALF_W, ROOM_H * 0.5, (ROOM_FRONT - ROOM_BACK) * 0.5), Vector3(1, 0, 0), side)
	var front: StandardMaterial3D = _pbr(WALL_DIR, Color(0.62, 0.62, 0.66), Vector2(5.0, 1.4), 0.3)
	_quad(shell, "FrontWall", Vector2(w, ROOM_H), Vector3(0.0, ROOM_H * 0.5, ROOM_FRONT), Vector3(0, 0, -1), front)
	# vertical reveals on the back and left walls: shadow gaps between concrete boards
	var rev: SurfaceTool = _tool()
	var x: float = -ROOM_HALF_W + 2.6
	var plate_lo: float = SIGN_Y - SIGN_W * 316.0 / 1396.0 * 0.85  # the sign plate's bottom and top edges
	var plate_hi: float = 2.0 * SIGN_Y - plate_lo
	while x < ROOM_HALF_W - 1.0:
		if absf(x - SIGN_X) < SIGN_W * 0.61:  # stop at the sign plate: a dark gap ran through the wordmark
			_box(rev, Vector3(x, plate_lo * 0.5, -ROOM_BACK + 0.012), Vector3(0.035, plate_lo, 0.02))
			_box(rev, Vector3(x, (plate_hi + ROOM_H) * 0.5, -ROOM_BACK + 0.012), Vector3(0.035, ROOM_H - plate_hi, 0.02))
		else:
			_box(rev, Vector3(x, ROOM_H * 0.5, -ROOM_BACK + 0.012), Vector3(0.035, ROOM_H, 0.02))
		x += 2.6
	var z: float = -ROOM_BACK + 3.0
	while z < ROOM_FRONT - 1.0:
		_box(rev, Vector3(-ROOM_HALF_W + 0.012, ROOM_H * 0.5, z), Vector3(0.02, ROOM_H, 0.035))
		z += 3.0
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.015, 0.015, 0.018)
	dark.roughness = 0.9
	_commit(shell, "WallReveals", rev, dark)


static func _back_wall_details(shell: Node3D) -> void:
	# the sign: the brand wordmark (white with the red slash) over a soft dark plate
	var plate := StandardMaterial3D.new()
	plate.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	plate.albedo_color = Color(0.0, 0.0, 0.0, 0.72)
	plate.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var sign_h: float = SIGN_W * 316.0 / 1396.0
	_quad(shell, "WallSignPlate", Vector2(SIGN_W * 1.22, sign_h * 1.5), Vector3(SIGN_X, SIGN_Y, -ROOM_BACK + 0.2), Vector3(0, 0, 1), plate)
	var tex: Texture2D = load(WORDMARK) as Texture2D if ResourceLoader.exists(WORDMARK) else null
	if tex != null:  # the 2D logo imports without mipmaps; on the small 3D sign the tagline aliased ("PULE THE CITY")
		var img: Image = tex.get_image()
		if img != null and not img.is_compressed():
			img.generate_mipmaps()
			tex = ImageTexture.create_from_image(img)
	var m := _unshaded(Color(0.92, 0.92, 0.94), tex)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_quad(shell, "WallSign", Vector2(SIGN_W, sign_h), Vector3(SIGN_X, SIGN_Y, -ROOM_BACK + 0.22), Vector3(0, 0, 1), m)
	# a dark anodised reveal at the corner of the sign wall, floor to ceiling: a shadow gap, not a light
	var col := _tool()
	_box(col, Vector3(COLUMN_X, ROOM_H * 0.5, -ROOM_BACK + 0.08), Vector3(0.12, ROOM_H, 0.06))
	_commit(shell, "WallReveal", col, _steel())
	# trophy vitrine under the mezzanine: warm lit shelves
	var vit := StandardMaterial3D.new()
	vit.albedo_color = Color(0.2, 0.12, 0.06)
	vit.emission_enabled = true
	vit.emission = Color(1.0, 0.66, 0.36)
	vit.emission_energy_multiplier = 0.55
	_quad(shell, "Vitrine", Vector2(3.4, 1.8), Vector3(-6.4, 1.3, -ROOM_BACK + 0.03), Vector3(0, 0, 1), vit)
	var shelf := _tool()
	for yy: float in [0.7, 1.25, 1.8]:
		_box(shelf, Vector3(-6.4, yy, -ROOM_BACK + 0.12), Vector3(3.4, 0.03, 0.25))
	for xx: float in [-8.1, -4.7]:
		_box(shelf, Vector3(xx, 1.3, -ROOM_BACK + 0.1), Vector3(0.06, 1.8, 0.2))
	_commit(shell, "VitrineFrame", shelf, _steel())


## Slatted walnut wall on the back wall right of the sign: vertical slats over a warm backlit gap, a warm wash on top. The room
## reads as architecture (depth between slat and backing, warm against the cool window light), not as a dark plate.
static func _slat_wall(shell: Node3D) -> void:
	var back := StandardMaterial3D.new()
	back.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	back.albedo_color = Color(0.6, 0.31, 0.13)
	var slats := _tool()
	# two bays: full height right of the mezzanine's end, and under the mezzanine slab behind the sign (the sign hangs on slats)
	for bay: Array in [[ARCH_X + ARCH_R + 0.75, 7.9, ROOM_H], [-9.3, -3.4, MEZZ_Y - 0.05]]:
		var x0: float = bay[0]
		var x1: float = bay[1]
		var h: float = bay[2]
		_quad(shell, "SlatBacking", Vector2(x1 - x0, h), Vector3((x0 + x1) * 0.5, h * 0.5, -ROOM_BACK + 0.03), Vector3(0, 0, 1), back)
		var x: float = x0 + 0.1
		while x < x1:
			_box(slats, Vector3(x, h * 0.5, -ROOM_BACK + 0.1), Vector3(0.11, h, 0.13))
			x += 0.22
	var wood: StandardMaterial3D = _pbr(WOOD_DIR, Color(0.55, 0.38, 0.26), Vector2(0.4, 2.0), 0.4)
	wood.roughness = 0.5
	_commit(shell, "SlatWall", slats, wood)


## An arched stone window bay on the back wall onto the night skyline: the Galata tower picture cropped into the opening,
## a stone surround with a projecting reveal, steel mullions and a thin warm gold line on the inner arch.
static func _arch_window(shell: Node3D) -> void:
	var zb: float = -ROOM_BACK
	var zf: float = zb + 0.3
	var top: float = ARCH_SPRING + ARCH_R
	# the view: the skyline picture cropped round the tower, unshaded, flat in the opening
	var tex: Texture2D = load(CITY_PHOTO) as Texture2D if ResourceLoader.exists(CITY_PHOTO) else null
	var view := _unshaded(Color(1.0, 1.0, 1.05), tex)
	view.uv1_scale = Vector3(0.22, 0.5, 1.0)
	view.uv1_offset = Vector3(0.26, 0.1, 0.0)
	_quad(shell, "ArchView", Vector2(ARCH_R * 2.0, top - ARCH_SILL), Vector3(ARCH_X, (top + ARCH_SILL) * 0.5, zb + 0.02), Vector3(0, 0, 1), view)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.62, 0.55, 0.47)
	stone.roughness = 0.85
	stone.cull_mode = BaseMaterial3D.CULL_DISABLED
	if ResourceLoader.exists(WALL_DIR + "basecolor.jpg"):
		stone.albedo_texture = load(WALL_DIR + "basecolor.jpg") as Texture2D
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 28
	var pts: Array[Vector2] = []
	for i: int in n + 1:
		var a: float = PI * float(i) / float(n)
		pts.append(Vector2(ARCH_X + ARCH_R * cos(a), ARCH_SPRING + ARCH_R * sin(a)))
	var out_top: float = top + 0.75
	var out_x: float = ARCH_R + 0.75
	for i: int in n:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		_face(st, Vector3(a.x, a.y, zf), Vector3(b.x, b.y, zf), Vector3(b.x, out_top, zf), Vector3(a.x, out_top, zf), Vector3(0, 0, 1))
		# the reveal: the opening's curved side, from the front plane back to the glass plane
		var na := Vector3(-cos(PI * float(i) / float(n)), -sin(PI * float(i) / float(n)), 0.0)
		_face(st, Vector3(a.x, a.y, zf), Vector3(b.x, b.y, zf), Vector3(b.x, b.y, zb + 0.02), Vector3(a.x, a.y, zb + 0.02), na)
	for sx: float in [-1.0, 1.0]:  # the jambs, sill to spring
		var xi: float = ARCH_X + sx * ARCH_R
		var xo: float = ARCH_X + sx * out_x
		_face(st, Vector3(xi, ARCH_SILL, zf), Vector3(xo, ARCH_SILL, zf), Vector3(xo, ARCH_SPRING, zf), Vector3(xi, ARCH_SPRING, zf), Vector3(0, 0, 1))
		_face(st, Vector3(xi, ARCH_SILL, zf), Vector3(xi, ARCH_SPRING, zf), Vector3(xi, ARCH_SPRING, zb + 0.02), Vector3(xi, ARCH_SILL, zb + 0.02), Vector3(-sx, 0, 0))
	_face(st, Vector3(ARCH_X - out_x, ARCH_SILL - 0.18, zf + 0.1), Vector3(ARCH_X + out_x, ARCH_SILL - 0.18, zf + 0.1), Vector3(ARCH_X + out_x, ARCH_SILL, zf), Vector3(ARCH_X - out_x, ARCH_SILL, zf), Vector3(0, 0, 1))  # the sill lip
	var mi := st.commit()
	var frame := MeshInstance3D.new()
	frame.name = "ArchFrame"
	frame.mesh = mi
	frame.material_override = stone
	frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shell.add_child(frame)
	# steel mullions: one vertical, two transoms
	var mul := _tool()
	_box(mul, Vector3(ARCH_X, (ARCH_SPRING + ARCH_SILL) * 0.5 + 0.5, zb + 0.08), Vector3(0.07, top - ARCH_SILL - 0.6, 0.07))
	for yy: float in [1.7, ARCH_SPRING]:
		_box(mul, Vector3(ARCH_X, yy, zb + 0.08), Vector3(ARCH_R * 2.0, 0.06, 0.07))
	_commit(shell, "ArchMullions", mul, _steel())
	# a thin warm gold line round the inner arch
	var line := _tool()
	for i: int in n:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var mid: Vector2 = (a + b) * 0.5
		var seg: float = a.distance_to(b)
		var ang: float = atan2(b.y - a.y, b.x - a.x)
		_box(line, Vector3(mid.x, mid.y, zf - 0.005), Vector3(seg, 0.035, 0.03), Basis(Vector3(0, 0, 1), ang))
	_commit(shell, "ArchGold", line, _emissive(GOLD, 2.6))


## A glass cylindrical car-lift: thin steel posts, gold LED rings, two platforms each holding a small car (LOD2, miniature).
static func _lift_tower(shell: Node3D) -> void:
	var c := Vector3(LIFT_X, 0.0, LIFT_Z)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.55, 0.7, 0.85, 0.1)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var cyl := MeshInstance3D.new()
	cyl.name = "LiftGlass"
	var cm := CylinderMesh.new()
	cm.top_radius = LIFT_R
	cm.bottom_radius = LIFT_R
	cm.height = LIFT_H
	cm.radial_segments = 28
	cm.rings = 1
	cm.cap_top = false
	cm.cap_bottom = false
	cyl.mesh = cm
	cyl.material_override = glass
	cyl.position = c + Vector3(0, LIFT_H * 0.5, 0)
	cyl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shell.add_child(cyl)
	var steel := _tool()
	for i: int in 10:  # posts
		var a: float = TAU * float(i) / 10.0
		_box(steel, c + Vector3(cos(a) * (LIFT_R + 0.02), LIFT_H * 0.5, sin(a) * (LIFT_R + 0.02)), Vector3(0.05, LIFT_H, 0.05))
	var disc := CylinderMesh.new()  # the base, the platforms and the cap
	disc.top_radius = LIFT_R + 0.05
	disc.bottom_radius = LIFT_R + 0.05
	disc.height = 0.12
	disc.radial_segments = 28
	for y: float in [0.06, 2.0, LIFT_H - 0.06]:
		steel.append_from(disc, 0, Transform3D(Basis(), c + Vector3(0, y, 0)))
	_commit(shell, "LiftFrame", steel, _steel())
	var rings := _tool()  # gold LED rings between the cars
	var tor := TorusMesh.new()
	tor.inner_radius = LIFT_R - 0.02
	tor.outer_radius = LIFT_R + 0.06
	tor.rings = 40
	tor.ring_segments = 6
	for y: float in [1.1, 3.2, 3.9, 4.5]:
		rings.append_from(tor, 0, Transform3D(Basis(), c + Vector3(0, y, 0)))
	_commit(shell, "LiftRings", rings, _emissive(GOLD, 3.0))
	if _lo:
		return
	var lamp := OmniLight3D.new()
	lamp.name = "LiftGlow"
	lamp.light_color = Color(1.0, 0.72, 0.4)
	lamp.light_energy = 1.6
	lamp.omni_range = 4.5
	lamp.position = c + Vector3(0, 2.4, 0.6)
	lamp.shadow_enabled = false
	shell.add_child(lamp)
	for e: Array in LIFT_CARS:
		var id: String = e[0]
		var packed: PackedScene = load(CarCatalog.scene_path(id)) as PackedScene
		if packed == null:
			continue
		var car := packed.instantiate() as CarLod
		car.force_lod = 2
		car.name = "LiftCar_" + id
		car.position = c + Vector3(0, float(e[1]) + 0.07, 0)
		car.rotation.y = float(e[2])
		car.scale = Vector3.ONE * 0.5
		shell.add_child(car)


## One quad (a, b, c, d in order round it) with an explicit normal and planar-projected UVs; the material draws both sides.
static func _face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3) -> void:
	for v: Vector3 in [a, b, c, a, c, d]:
		st.set_normal(normal)
		st.set_uv(Vector2(v.x + v.z, v.y) * 0.35)
		st.add_vertex(v)


## Window wall on the right: knee wall, mullions and transoms over the skyline picture beyond the glass.
static func _window_wall(shell: Node3D) -> void:
	var d: float = ROOM_BACK + ROOM_FRONT
	var zc: float = (ROOM_FRONT - ROOM_BACK) * 0.5
	var knee: StandardMaterial3D = _pbr(DADO, Color(0.4, 0.41, 0.45), Vector2(6.0, 0.5), 0.6)
	_quad(shell, "WindowKnee", Vector2(d, 0.95), Vector3(ROOM_HALF_W, 0.475, zc), Vector3(-1, 0, 0), knee)
	var spandrel: StandardMaterial3D = _pbr(WALL_DIR, Color(0.3, 0.3, 0.32), Vector2(5.0, 0.3), 0.3)
	_quad(shell, "WindowHead", Vector2(d, 0.5), Vector3(ROOM_HALF_W, ROOM_H - 0.25, zc), Vector3(-1, 0, 0), spandrel)
	# the skyline: one picture, one landmark each, a few metres behind the glass; seen at an angle it keeps parallax
	var tex: Texture2D = load(CITY_PHOTO) as Texture2D if ResourceLoader.exists(CITY_PHOTO) else null
	var pw: float = 46.0
	var ph: float = 23.0
	var city := _unshaded(Color(0.95, 0.95, 1.0), tex)
	_quad(shell, "CityView", Vector2(pw, ph), Vector3(ROOM_HALF_W + 9.0, 2.6 + ph * (0.5 - 0.35), 1.5), Vector3(-1, 0, 0), city)
	# mullions every 2.5 m, two transoms
	var steel: SurfaceTool = _tool()
	var z: float = -ROOM_BACK + 1.2
	while z < ROOM_FRONT - 0.5:
		_box(steel, Vector3(ROOM_HALF_W - 0.06, (ROOM_H + 0.95) * 0.5, z), Vector3(0.14, ROOM_H - 1.45, 0.16))
		z += 2.5
	for yy: float in [0.97, 3.0, ROOM_H - 0.52]:
		_box(steel, Vector3(ROOM_HALF_W - 0.06, yy, zc), Vector3(0.16, 0.07, d))
	_commit(shell, "WindowFrame", steel, _steel())
	# faint glass: a cool tint with a soft top-lit sheen
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.45, 0.62, 0.85, 0.07)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.metallic_specular = 0.9
	_quad(shell, "WindowGlass", Vector2(d, ROOM_H - 1.45), Vector3(ROOM_HALF_W - 0.1, (ROOM_H + 0.95) * 0.5, zc), Vector3(-1, 0, 0), glass)


## Mezzanine on the back-left: concrete slab on a steel beam, glass railing, warm wood wall, furniture, lamps, plants.
static func _mezzanine(shell: Node3D) -> void:
	var x0: float = MEZZ_X0
	var x1: float = MEZZ_X1
	var zf: float = -ROOM_BACK + MEZZ_DEPTH
	var wlen: float = x1 - x0
	var cx: float = (x0 + x1) * 0.5
	var cz: float = (-ROOM_BACK + zf) * 0.5
	var slab_mat := StandardMaterial3D.new()
	slab_mat.albedo_color = Color(0.3, 0.3, 0.32)
	slab_mat.roughness = 0.5
	var slab := _tool()
	_box(slab, Vector3(cx, MEZZ_Y + 0.15, cz), Vector3(wlen, 0.3, MEZZ_DEPTH))
	_commit(shell, "MezzSlab", slab, slab_mat)
	# soffit light: a warm white LED line under the slab's free edge and a red thread above it
	var led := _tool()
	_box(led, Vector3(cx, MEZZ_Y - 0.02, zf - 0.08), Vector3(wlen - 0.2, 0.025, 0.05))
	_box(led, Vector3(x1 - 0.08, MEZZ_Y - 0.02, cz), Vector3(0.05, 0.025, MEZZ_DEPTH - 0.2))
	_commit(shell, "MezzCove", led, _unshaded(Color(1.6, 1.45, 1.2)))
	# a dark soffit under the slab
	var under_mat := StandardMaterial3D.new()
	under_mat.albedo_color = Color(0.34, 0.34, 0.36)
	under_mat.emission_enabled = true
	under_mat.emission = Color(0.3, 0.28, 0.26)  # lit by the soffit panel: a pale underside, not a black slab
	_quad(shell, "MezzUnder", Vector2(wlen, MEZZ_DEPTH), Vector3(cx, MEZZ_Y, cz), Vector3(0, -1, 0), under_mat)
	# the soffit light: an emissive softbox panel inside a thin steel frame, not a bare glowing line
	var pan_w: float = wlen - 1.2
	_quad(shell, "SoffitFrame", Vector2(pan_w + 0.12, 0.72), Vector3(cx, MEZZ_Y - 0.004, zf - 1.1), Vector3(0, -1, 0), _steel())
	_quad(shell, "SoffitPanel", Vector2(pan_w, 0.6), Vector3(cx, MEZZ_Y - 0.008, zf - 1.1), Vector3(0, -1, 0), _unshaded(Color(1.5, 1.42, 1.28)))
	# glass railing along the two free edges, steel posts and handrail
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.6, 0.78, 0.95, 0.16)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	_quad(shell, "RailGlassFront", Vector2(wlen, 1.05), Vector3(cx, MEZZ_Y + 0.3 + 0.525, zf - 0.04), Vector3(0, 0, 1), glass)
	_quad(shell, "RailGlassSide", Vector2(MEZZ_DEPTH, 1.05), Vector3(x1 - 0.04, MEZZ_Y + 0.3 + 0.525, cz), Vector3(1, 0, 0), glass)
	var rail := _tool()
	_box(rail, Vector3(cx, MEZZ_Y + 1.4, zf - 0.04), Vector3(wlen, 0.05, 0.07))
	_box(rail, Vector3(x1 - 0.04, MEZZ_Y + 1.4, cz), Vector3(0.07, 0.05, MEZZ_DEPTH))
	var px: float = x0 + 0.4
	while px <= x1:
		_box(rail, Vector3(px, MEZZ_Y + 0.85, zf - 0.04), Vector3(0.05, 1.1, 0.05))
		px += 1.8
	var pz: float = -ROOM_BACK + 0.4
	while pz <= zf:
		_box(rail, Vector3(x1 - 0.04, MEZZ_Y + 0.85, pz), Vector3(0.05, 1.1, 0.05))
		pz += 1.7
	_box(rail, Vector3(cx, MEZZ_Y - 0.28, zf - 0.1), Vector3(wlen, 0.26, 0.14))  # the steel edge beam under the slab
	var rail_mat: StandardMaterial3D = _steel()
	rail_mat.albedo_color = Color(0.3, 0.31, 0.34)
	_commit(shell, "MezzRail", rail, rail_mat)
	# the warm upper wall: wood slats, lit by the interior lamps
	var wood: StandardMaterial3D = _pbr(WOOD_DIR, Color(0.75, 0.55, 0.38), Vector2(3.0, 1.0), 0.5)
	wood.emission_enabled = true
	wood.emission = Color(1.0, 0.55, 0.28)
	wood.emission_energy_multiplier = 0.32
	_quad(shell, "MezzWoodWall", Vector2(wlen - 0.2, ROOM_H - MEZZ_Y - 0.45), Vector3(cx, MEZZ_Y + 0.3 + (ROOM_H - MEZZ_Y - 0.3) * 0.5, -ROOM_BACK + 0.04), Vector3(0, 0, 1), wood)
	# furniture, dark leather and brass
	var leather := StandardMaterial3D.new()
	leather.albedo_color = Color(0.1, 0.07, 0.055)
	leather.roughness = 0.45
	var fur := _tool()
	var top: float = MEZZ_Y + 0.3
	_box(fur, Vector3(-7.0, top + 0.3, -ROOM_BACK + 0.6), Vector3(2.6, 0.55, 0.95))
	_box(fur, Vector3(-7.0, top + 0.72, -ROOM_BACK + 0.2), Vector3(2.6, 0.5, 0.22))
	_box(fur, Vector3(-4.2, top + 0.3, -ROOM_BACK + 1.2), Vector3(0.9, 0.55, 1.5))
	_box(fur, Vector3(-4.2, top + 0.72, -ROOM_BACK + 0.55), Vector3(0.9, 0.5, 0.22))
	_commit(shell, "MezzFurniture", fur, leather)
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.7, 0.5, 0.22)
	brass.metallic = 1.0
	brass.roughness = 0.3
	var br := _tool()
	_box(br, Vector3(-6.2, top + 0.34, -ROOM_BACK + 1.9), Vector3(1.3, 0.04, 0.7))
	_box(br, Vector3(-6.2, top + 0.17, -ROOM_BACK + 1.9), Vector3(1.1, 0.3, 0.5))
	for xx: float in [-9.3, -3.9]:
		_box(br, Vector3(xx, top + 0.85, -ROOM_BACK + 0.8), Vector3(0.025, 1.7, 0.025))
	for xx: float in [-8.6, -6.6, -4.9]:
		_box(br, Vector3(xx, (ROOM_H + top + 0.9) * 0.5, -ROOM_BACK + 1.7), Vector3(0.012, ROOM_H - top - 0.9, 0.012))
	_commit(shell, "MezzBrass", br, brass)
	# lamps: standing and pendant, warm emissive
	var lamp := _tool()
	for p: Vector3 in [Vector3(-9.3, top + 1.78, -ROOM_BACK + 0.8), Vector3(-3.9, top + 1.78, -ROOM_BACK + 0.8)]:
		_ball(lamp, p, 0.2)
	for xx: float in [-8.6, -6.6, -4.9]:
		_ball(lamp, Vector3(xx, top + 0.9, -ROOM_BACK + 1.7), 0.16)
	_commit(shell, "MezzLamps", lamp, _unshaded(Color(2.2, 1.55, 0.9)))
	# plants: the scanned CC0 potted plant (the ball-crown primitives read as toys), two upstairs. No floor plant: under the
	# sign its pot met the hood line of the phone and class framings wherever it stood (round 3 review)
	var plant: PackedScene = load(PLANT) as PackedScene if ResourceLoader.exists(PLANT) else null
	if plant != null:
		var spots: Array = [[Vector3(-4.0, top, -ROOM_BACK + 0.6), 1.5, 0.4], [Vector3(-9.1, top, -ROOM_BACK + 2.2), 1.5, 2.1]]
		for i: int in spots.size():
			var p: Node3D = plant.instantiate() as Node3D
			p.name = "Plant%d" % i
			p.position = spots[i][0]
			p.scale = Vector3.ONE * float(spots[i][1])
			p.rotation.y = float(spots[i][2])
			shell.add_child(p)


static func _ceiling(shell: Node3D) -> void:
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color(0.12, 0.125, 0.14)
	cm.roughness = 0.8
	cm.emission_enabled = true
	cm.emission = Color(0.16, 0.18, 0.22)  # a ceiling you can see, with the strips lit on it
	var d: float = ROOM_BACK + ROOM_FRONT
	_quad(shell, "Ceiling", Vector2(ROOM_HALF_W * 2.0, d), Vector3(0.0, ROOM_H, (ROOM_FRONT - ROOM_BACK) * 0.5), Vector3(0, -1, 0), cm)
	# four soft rectangular panels over the car (the paint's long highlights), a strip grid along the room
	for i: int in 4:
		var x: float = -2.4 if i % 2 == 0 else 2.4
		var z: float = -1.9 if i < 2 else 1.9
		var p: MeshInstance3D = SHOWROOM_SET.softbox(Vector3(x, ROOM_H - 0.02, z), Vector2(3.4, 1.7), Vector3.DOWN, PANEL_COLOUR, 2.4)
		p.name = "CeilingPanel%d" % i
		p.layers = SHOWROOM_SET.NO_PROBE_LAYER_BIT  # the paint mirrors the garage's own soft strips instead (garage.gd probe)
		shell.add_child(p)
	var glow := _tool()
	var frames := _tool()
	for zi: int in 6:
		var z: float = -ROOM_BACK + 1.2 + 3.1 * float(zi)
		for x: float in [-7.0, 0.0, 7.0] if zi % 2 == 0 else [-3.6, 3.6, 8.4]:
			if absf(x) < 3.5 and absf(z) < 3.4:
				continue  # the four big panels live there
			_box(glow, Vector3(x, ROOM_H - 0.04, z), Vector3(3.6, 0.04, 0.55))
			_box(frames, Vector3(x, ROOM_H - 0.06, z), Vector3(3.4, 0.08, 0.7))
	_commit(shell, "LightGrid", glow, _unshaded(Color(2.3, 2.2, 2.05)), SHOWROOM_SET.NO_PROBE_LAYER_BIT)
	_commit(shell, "LightGridFrames", frames, _steel())
	# ceiling beams across the room
	var beams := _tool()
	var z2: float = -ROOM_BACK + 2.0
	while z2 < ROOM_FRONT:
		_box(beams, Vector3(0.0, ROOM_H - 0.12, z2), Vector3(ROOM_HALF_W * 2.0, 0.24, 0.14))
		z2 += 6.2
	_commit(shell, "CeilingBeams", beams, _steel())


## Key, fill and rim for the room: two spots from the panels, a wash on the sign wall, a cool rim and (High) the cool
## window spot and a warm interior lamp. Shadowless: the Mobile renderer shadow-maps the directional key only.
static func _lights(shell: Node3D) -> void:
	for sgn: float in [-1.0, 1.0]:
		var sp := SpotLight3D.new()
		sp.name = "PanelSpot%s" % ("L" if sgn < 0.0 else "R")
		sp.light_color = Color(0.96, 0.97, 1.0)
		sp.light_energy = 2.6
		sp.light_specular = 0.0
		sp.spot_range = 12.0
		sp.spot_angle = 32.0
		shell.add_child(sp)
		_aim(sp, Vector3(2.4 * sgn, ROOM_H - 0.3, -1.0), Vector3(0.0, 0.5, 0.0))
	var wash := SpotLight3D.new()
	wash.name = "WallWash"
	wash.light_color = Color(1.0, 0.84, 0.66)
	wash.light_energy = 11.0
	wash.spot_range = 14.0
	wash.spot_angle = 52.0
	shell.add_child(wash)
	_aim(wash, Vector3(WASH_X - 1.0, ROOM_H - 0.3, -3.5), Vector3(WASH_X, 2.8, -ROOM_BACK))
	if not _lo:  # the front wall (seen behind the car in the rear views) is lit too: layered wall depth, not a black plate
		var fw := SpotLight3D.new()
		fw.name = "FrontWash"
		fw.light_color = Color(0.9, 0.94, 1.0)
		fw.light_energy = 4.0
		fw.light_specular = 0.0
		fw.spot_range = 14.0
		fw.spot_angle = 50.0
		shell.add_child(fw)
		_aim(fw, Vector3(-1.0, ROOM_H - 0.3, 3.5), Vector3(-0.5, 2.6, ROOM_FRONT))
	var rim := SpotLight3D.new()
	rim.name = "RimBack"
	rim.light_color = Color(0.92, 0.95, 1.0)
	rim.light_energy = 6.0
	rim.light_specular = 0.25
	rim.spot_range = 9.0
	rim.spot_angle = 30.0
	shell.add_child(rim)
	_aim(rim, Vector3(0.0, 2.7, -4.6), Vector3(0.0, 0.7, 0.0))
	if _lo:
		return
	var win := SpotLight3D.new()
	win.name = "WindowCool"
	win.light_color = Color(0.5, 0.66, 1.0)
	win.light_energy = 3.2
	win.light_specular = 0.35
	win.spot_range = 16.0
	win.spot_angle = 44.0
	shell.add_child(win)
	_aim(win, Vector3(ROOM_HALF_W - 1.0, 3.2, 2.0), Vector3(0.0, 0.7, 0.0))
	var warm := OmniLight3D.new()
	warm.name = "MezzWarm"
	warm.light_color = Color(1.0, 0.68, 0.4)
	warm.light_energy = 1.2
	warm.omni_range = 7.0
	warm.light_specular = 0.0
	shell.add_child(warm)
	warm.position = Vector3(-6.0, 3.8, -ROOM_BACK + 2.2)


## A thin red light ring on the floor round the turntable (emissive, it mirrors in the floor) and a chrome lip on the stage.
static func _turntable_glow(parent: Node3D, r: float, plate_y: float) -> void:
	var ring := MeshInstance3D.new()
	ring.name = "TurntableGlow"  # name kept for the tests: a thin warm gold LED ring, emissive so the floor mirrors it
	var tor := TorusMesh.new()
	tor.inner_radius = r + 0.05
	tor.outer_radius = r + 0.1
	tor.rings = 128
	tor.ring_segments = 8
	ring.mesh = tor
	ring.material_override = _emissive(GOLD, 3.2)
	ring.scale = Vector3(1.0, 0.3, 1.0)
	ring.position.y = 0.014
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


## Aims a light at a point, in shell space (look_at works in world space and the shell is turned).
static func _aim(l: Light3D, pos: Vector3, target: Vector3) -> void:
	l.transform = Transform3D(Basis.looking_at(target - pos, Vector3.UP), pos)


static func _radial() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color.BLACK)
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 64
	gt.height = 64
	return gt
class_name IstanbulDressing
extends Node3D
## Street dressing for three Istanbul streets the owner's photos judged flat (Taksim, Nisantasi, Dolapdere), built on the
## track's own centre line. Taksim: string-light motifs across the street every 30 m and two tram rails along the centre.
## Dolapdere: laundry lines with cloth cards, tangled cables and satellite dishes on poles. Nisantasi: black bollards and
## bins on the kerbs. Everything overhead stays above car height; kerb props stay 7.9 m from the centre line and clear of
## the racing line. One MultiMeshInstance3D per kind and 300 m cell, with a visibility range, so each kind costs about one
## draw per cell in range. Low halves the string lights and drops the cloth cards to a third.

const CELL_M: float = 300.0
const VIS_END_M: float = 420.0
const RAIL_VIS_END_M: float = 120.0  ## rails are thin strips read up close; past this they cost primitives for nothing
const MIRROR_SKIP_BIT: int = 1 << 4  ## = RaceScene.MIRROR_SKIP_BIT: the wet road mirror leaves the dressing out
const KERB_POST_M: float = 7.9  ## kerb-side props, clear of the 7 m kerb line
const CLEAR_LINE_M: float = 2.0  ## kerb props also stay this far from the racing line
const SPAN_HALF_M: float = 8.4  ## overhead lines end over the pavements, in front of the facades
const RAIL_OFFSET_M: float = 0.72  ## half the tram gauge, metres either side of the centre line
const RAIL_HALF_W_M: float = 0.035
const RAIL_STEP_M: float = 2.0
const RAIL_LIFT_M: float = 0.03  ## clear of the road surface: 1.5 cm z-fought on mobile depth
const FLAT_LIFT_M: float = 0.035  ## patches and manhole covers above the road
const BULBS_PER_SPAN: int = 5  ## was 9: the Taksim High primitive budget
const STRING_SPACING_M: float = 30.0
const STRING_SPACING_LOW_M: float = 60.0
const STRING_HEIGHT_M: float = 7.2
const STRING_SAG_M: float = 0.5
const LAUNDRY_SPACING_M: float = 45.0
const LAUNDRY_HEIGHT_M: float = 6.0
const LAUNDRY_SAG_M: float = 0.35
const CABLE_SPACING_M: float = 60.0
const DISH_SPACING_M: float = 150.0
const BOLLARD_SPACING_M: float = 14.0
const BIN_SPACING_M: float = 150.0
const CARD_SIZE: Vector2 = Vector2(0.55, 0.75)
const CLOTH: Array[Color] = [Color(0.92, 0.90, 0.84), Color(0.58, 0.22, 0.18), Color(0.22, 0.32, 0.50), Color(0.85, 0.70, 0.36), Color(0.36, 0.50, 0.36), Color(0.70, 0.72, 0.76), Color(0.62, 0.38, 0.52)]
const TRAM_RAIL_COLOUR: Color = Color(0.24, 0.23, 0.22)
const TRAM_DISTRICT: String = "istanbul_taksim"
const LAUNDRY_DISTRICT: String = "istanbul_dolapdere"
const BOLLARD_DISTRICT: String = "istanbul_nisantasi"
const COBBLE_DIR: String = "res://assets/textures/cc0/paving_stones_070/"  ## ambientCG PavingStones070 (CC0), 1K JPG
const ASPHALT_DIR: String = "res://assets/textures/cc0/asphalt_010/"  ## ambientCG Asphalt010 (CC0), 1K JPG
const COBBLE_TILE_M: float = 1.3  ## one paving stone group per 1.3 m of road
const WET_ASPHALT_SHADER: String = "res://shaders/wet_asphalt.gdshader"
const TRAM_SCENE: String = "res://assets/world/props_real/tram/red_heritage_tram.glb"  ## own Blender model (assets_src/world/tram)
const TRAM_LATERAL_M: float = -11.0  ## on the spur beyond the pavement: clear of the road and the racing line
const TRAM_S_FRACTION: float = 0.3  ## where along the lap the tram stands
const ROAD_STEP_M: float = 30.0
const PEOPLE_DIR: String = "res://assets/world/props_people/"  ## Quaternius CC0 idle people (poly.pizza, assets_src/world/people)
const PEOPLE_MODELS: Array[String] = ["business_man", "casual_character", "animated_woman", "beach_character"]
const PEOPLE_LOW_MODELS: int = 2  ## Low: two of the four models
const PEOPLE_SPACING_M: float = 48.0  ## one slot per side every 48 m on High (36 m put the Taksim primitives over the 440k target)
const PEOPLE_SPACING_LOW_M: float = 60.0
const PEOPLE_CELL_M: float = 100.0
const PEOPLE_VIS_END_M: float = 150.0  ## people are read close up; beyond this they are not drawn
const PEOPLE_SIDE_MIN_M: float = 7.6  ## pavement between the 7 m kerb and the facades
const PEOPLE_SIDE_MAX_M: float = 9.4

var placed: Dictionary = {}  ## kind -> instance count (tests and metrics)
var _track: Track = null
var _night: bool = false
var kerb_min_m: float = INF  ## smallest distance from the centre line of any accepted kerb-side prop
var kerb_line_min_m: float = INF  ## smallest distance from the racing line of any accepted kerb-side prop
var road_materials: Array[ShaderMaterial] = []  ## cobble copies of the Taksim road material: the race adds them to its road list (mirror, wetness)


## setup(track, time_of_day_id, low_preset): builds the dressing for the track's district; other tracks get nothing.
func setup(track: Track, time_of_day_id: String, low_preset: bool) -> void:
	_track = track
	var path: String = track.scene_file_path
	_night = time_of_day_id == "night"
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261207
	if path.contains(TRAM_DISTRICT):
		_cobble_road()
		_tram_rails()
		_string_lights(low_preset)
		_heritage_tram()
	elif path.contains(LAUNDRY_DISTRICT):
		_road_patches(rng)
		_laundry(rng, low_preset)
		_dishes(rng)
	elif path.contains(BOLLARD_DISTRICT):
		_bollards(rng)
		_bins(rng)
	_people(rng, low_preset)
	_mirror_skip()


## Every piece of the dressing leaves the wet road mirror: same layer move as RaceScene._tag_mirror_skipped, which
## scans the track and so never reaches these nodes (they sit under the IstanbulDressing node).
func _mirror_skip() -> void:
	for n: Node in find_children("*", "GeometryInstance3D", true, false):
		var gi: GeometryInstance3D = n as GeometryInstance3D
		gi.layers = (gi.layers & ~1) | MIRROR_SKIP_BIT

static func handles(track_scene_path: String) -> bool:
	if "--no-district-dressing" in OS.get_cmdline_user_args():  # A/B runs
		return false
	return track_scene_path.contains(TRAM_DISTRICT) or track_scene_path.contains(LAUNDRY_DISTRICT) or track_scene_path.contains(BOLLARD_DISTRICT)


## Point on the centre line at s, lifted by h above the road, and the lateral (right-hand) unit vector there.
func _at(s: float, lateral: float, h: float) -> Vector3:
	var p: Vector3 = _track.get_point_at(s)
	var t: Vector3 = _track.get_tangent_at(s)
	return p + Vector3(-t.z, 0.0, t.x) * lateral + Vector3.UP * h


func _right(s: float) -> Vector3:
	var t: Vector3 = _track.get_tangent_at(s)
	return Vector3(-t.z, 0.0, t.x)


## Ground frame of a flat piece: local +Z along the road, local +X against the right-hand direction, so det = +1
## (Basis(right, UP, tangent) is mirrored, det -1, and back-face culling hid the patches and cards).
func _frame(s: float) -> Basis:
	return Basis(-_right(s), Vector3.UP, _track.get_tangent_at(s))


## A kerb prop may stand here: clear of the kerb line and of the racing line.
func _kerb_ok(s: float, lateral: float) -> bool:
	var line_clear: float = absf(lateral - _track.get_line_offset(s))
	if line_clear < CLEAR_LINE_M:
		return false
	kerb_min_m = minf(kerb_min_m, absf(lateral))  # what was accepted, at the placement s (tests read these)
	kerb_line_min_m = minf(kerb_line_min_m, line_clear)
	return true


## Sag curve: 0 at the ends, -sag at the middle.
static func _sag(t: float, sag: float) -> float:
	return -sag * (1.0 - pow(2.0 * t - 1.0, 2.0))


## Box along the segment a to b (local +Z is the segment, unit length scaled to its length).
static func _seg(a: Vector3, b: Vector3) -> Transform3D:
	var d: Vector3 = b - a
	var basis: Basis = Basis.looking_at(d.normalized(), Vector3.UP).scaled(Vector3(1.0, 1.0, d.length()))
	return Transform3D(basis, (a + b) * 0.5)


## Taksim: the asphalt road takes the cobble maps. Each road material is copied (the track's own material is shared across
## tracks) and the copy keeps the hour's wetness and mirror tuning, so only the albedo, normal and roughness maps change.
func _cobble_road() -> void:
	var copies: Dictionary = {}
	var albedo: Texture2D = load(COBBLE_DIR + "PavingStones070_1K-JPG_Color.jpg") as Texture2D
	var normal: Texture2D = load(COBBLE_DIR + "PavingStones070_1K-JPG_NormalGL.jpg") as Texture2D
	var rough: Texture2D = load(COBBLE_DIR + "PavingStones070_1K-JPG_Roughness.jpg") as Texture2D
	if albedo == null or normal == null or rough == null:
		return  # textures not imported: the asphalt road stays
	for n: Node in _track.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi.mesh == null:
			continue
		for s: int in mi.mesh.get_surface_count():
			var mat: Material = mi.get_surface_override_material(s)
			if mat == null:
				mat = mi.mesh.surface_get_material(s)
			var sm: ShaderMaterial = mat as ShaderMaterial
			if sm == null or sm.resource_name != "M_Asphalt" or sm.shader == null or sm.shader.resource_path != WET_ASPHALT_SHADER:
				continue
			if not copies.has(sm):
				var c: ShaderMaterial = sm.duplicate() as ShaderMaterial
				c.set_shader_parameter("albedo_tex", albedo)
				c.set_shader_parameter("normal_tex", normal)
				c.set_shader_parameter("roughness_tex", rough)
				c.set_shader_parameter("tile_metres", COBBLE_TILE_M)
				copies[sm] = c
				road_materials.append(c)
			mi.set_surface_override_material(s, copies[sm])
	placed["cobble_surfaces"] = copies.size()


## Taksim: the red heritage tram on the spur, facing the direction of travel.
func _heritage_tram() -> void:
	var scene: PackedScene = load(TRAM_SCENE) as PackedScene
	if scene == null:
		return
	var s: float = _track.length * TRAM_S_FRACTION
	var tram: Node3D = scene.instantiate() as Node3D
	tram.name = "HeritageTram"
	tram.transform = Transform3D(Basis.looking_at(_track.get_tangent_at(s), Vector3.UP), _at(s, TRAM_LATERAL_M, 0.0))
	add_child(tram)
	placed["heritage_tram"] = 1


## Dolapdere: asphalt patches and manhole covers on the road, flat (no physics; the car drives over them).
func _road_patches(rng: RandomNumberGenerator) -> void:
	var patch_xfs: Array[Transform3D] = []
	var hole_xfs: Array[Transform3D] = []
	var s: float = 0.0
	while s < _track.length:
		if rng.randf() < 0.5:
			var basis: Basis = _frame(s).rotated(Vector3.UP, rng.randf_range(-0.3, 0.3))
			patch_xfs.append(Transform3D(basis, _at(s + rng.randf_range(-6.0, 6.0), rng.randf_range(-3.0, 3.0), FLAT_LIFT_M)))
		if rng.randf() < 0.3:
			hole_xfs.append(Transform3D(Basis(), _at(s, rng.randf_range(-2.5, 2.5), FLAT_LIFT_M)))
		s += ROAD_STEP_M
	var patch_mesh := PlaneMesh.new()
	patch_mesh.size = Vector2(2.4, 1.8)
	_multimesh("road_patch", patch_mesh, patch_xfs, [], _asphalt_patch_mat())
	_multimesh("manhole", _cyl(0.42, 0.03), hole_xfs, [], _mat(Color(0.10, 0.10, 0.10), 0.5, 0.6))


func _asphalt_patch_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.7, 0.7, 0.7)  ## a patch of fresh asphalt is a shade paler than the worn road
	m.roughness = 1.0
	var albedo: Texture2D = load(ASPHALT_DIR + "Asphalt010_1K-JPG_Color.jpg") as Texture2D
	var normal: Texture2D = load(ASPHALT_DIR + "Asphalt010_1K-JPG_NormalGL.jpg") as Texture2D
	var rough: Texture2D = load(ASPHALT_DIR + "Asphalt010_1K-JPG_Roughness.jpg") as Texture2D
	if albedo != null:
		m.albedo_texture = albedo
	if normal != null:
		m.normal_enabled = true
		m.normal_texture = normal
	if rough != null:
		m.roughness_texture = rough
	return m


## Idle sidewalk people (one static model per slot, instanced per model and 100 m cell). Pavement only, clear of the
## racing line; High draws four models, Low two and every 60 m. A model that is not shipped is skipped.
func _people(rng: RandomNumberGenerator, low_preset: bool) -> void:
	var spacing: float = PEOPLE_SPACING_LOW_M if low_preset else PEOPLE_SPACING_M
	var n_models: int = PEOPLE_LOW_MODELS if low_preset else PEOPLE_MODELS.size()
	var per_model: Array = []
	for m: int in n_models:
		per_model.append([] as Array[Transform3D])
	var s: float = spacing * 0.5
	while s < _track.length:
		for side: float in [-1.0, 1.0]:
			if rng.randf() < 0.5:
				continue
			var lat: float = side * rng.randf_range(PEOPLE_SIDE_MIN_M, PEOPLE_SIDE_MAX_M)
			if not _kerb_ok(s, lat):
				continue
			var m: int = rng.randi() % n_models
			var basis: Basis = Basis(Vector3.UP, rng.randf() * TAU)
			(per_model[m] as Array).append(Transform3D(basis, _at(s, lat, 0.12)))
		s += spacing
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.8
	for m: int in n_models:
		var xfs: Array[Transform3D] = []
		xfs.assign(per_model[m])
		if xfs.is_empty():
			continue
		var path: String = PEOPLE_DIR + PEOPLE_MODELS[m] + ".glb"
		if not ResourceLoader.exists(path):
			continue
		_multimesh("person_" + PEOPLE_MODELS[m], StreetProps._mesh_of(path), xfs, [], mat, PEOPLE_CELL_M, PEOPLE_VIS_END_M)


## Taksim: every STRING_SPACING_M a catenary of bulbs and cable across the street, from kerb to kerb.
func _string_lights(low_preset: bool) -> void:
	var spacing: float = STRING_SPACING_LOW_M if low_preset else STRING_SPACING_M
	var cables: Array[Transform3D] = []
	var bulbs: Array[Transform3D] = []
	var s: float = spacing * 0.5
	while s < _track.length:
		var prev: Vector3 = Vector3.INF
		for i: int in BULBS_PER_SPAN:
			var t: float = float(i) / float(BULBS_PER_SPAN - 1)
			var p: Vector3 = _at(s, lerpf(-SPAN_HALF_M, SPAN_HALF_M, t), STRING_HEIGHT_M + _sag(t, STRING_SAG_M))
			bulbs.append(Transform3D(Basis(), p))
			if prev != Vector3.INF:
				cables.append(_seg(prev, p))
			prev = p
		s += spacing
	_multimesh("string_cable", _box(0.03, 0.03, 1.0), cables, [], _mat(Color(0.05, 0.05, 0.05), 0.8))
	_multimesh("string_bulb", _bulb_mesh(), bulbs, [], _bulb_mat())


## Tram rails along the centre line: two strips per RAIL_STEP_M, split into one mesh per CELL_M cell (node at the cell
## centre, so visibility ranges work), no shadow casting. Cars drive over them (no physics).
func _tram_rails() -> void:
	var by_cell: Dictionary = {}  # Vector2i -> PackedVector3Array of triangle corners (world space)
	var s: float = 0.0
	while s + RAIL_STEP_M <= _track.length:
		var c: Vector2i = Vector2i(floori(_at(s, 0.0, 0.0).x / CELL_M), floori(_at(s, 0.0, 0.0).z / CELL_M))
		if not by_cell.has(c):
			by_cell[c] = PackedVector3Array()
		var verts: PackedVector3Array = by_cell[c]
		for side: float in [-RAIL_OFFSET_M, RAIL_OFFSET_M]:
			var a0: Vector3 = _at(s, side - RAIL_HALF_W_M, RAIL_LIFT_M)
			var a1: Vector3 = _at(s, side + RAIL_HALF_W_M, RAIL_LIFT_M)
			var b0: Vector3 = _at(s + RAIL_STEP_M, side - RAIL_HALF_W_M, RAIL_LIFT_M)
			var b1: Vector3 = _at(s + RAIL_STEP_M, side + RAIL_HALF_W_M, RAIL_LIFT_M)
			for v: Vector3 in [a0, a1, b1, a0, b1, b0]:
				verts.append(v)
		by_cell[c] = verts
		s += RAIL_STEP_M
	var count: int = 0
	for c: Vector2i in by_cell:
		var verts: PackedVector3Array = by_cell[c]
		if verts.is_empty():
			continue
		var centre := Vector3((float(c.x) + 0.5) * CELL_M, 0.0, (float(c.y) + 0.5) * CELL_M)
		var local := PackedVector3Array()
		var norms := PackedVector3Array()
		for v: Vector3 in verts:
			local.append(v - centre)
			norms.append(Vector3.UP)
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = local
		arrays[Mesh.ARRAY_NORMAL] = norms
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var rails := MeshInstance3D.new()
		rails.name = "TramRails_%d_%d" % [c.x, c.y]
		rails.mesh = mesh
		rails.material_override = _mat(TRAM_RAIL_COLOUR, 0.35, 0.9, true)
		rails.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rails.visibility_range_end = RAIL_VIS_END_M
		rails.visibility_range_end_margin = 20.0
		rails.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		rails.position = centre
		add_child(rails)
		count += verts.size()
	placed["tram_rail_points"] = count


## Dolapdere: laundry lines across the street every LAUNDRY_SPACING_M, cloth cards hanging from them, and two tangled cables per CABLE_SPACING_M.
func _laundry(rng: RandomNumberGenerator, low_preset: bool) -> void:
	var cables: Array[Transform3D] = []
	var cards: Array[Transform3D] = []
	var cols: Array[Color] = []
	var s: float = 0.0
	while s < _track.length:
		var prev: Vector3 = Vector3.INF
		var line_pts: Array[Vector3] = []
		for i: int in 7:
			var t: float = float(i) / 6.0
			var p: Vector3 = _at(s, lerpf(-SPAN_HALF_M, SPAN_HALF_M, t), LAUNDRY_HEIGHT_M + _sag(t, LAUNDRY_SAG_M))
			line_pts.append(p)
			if prev != Vector3.INF:
				cables.append(_seg(prev, p))
			prev = p
		var n_cards: int = 1 if low_preset else 3
		for k: int in n_cards:
			var at: Vector3 = line_pts[1 + k * 2]  # a point on the sagging line
			var basis: Basis = _frame(s)
			cards.append(Transform3D(basis, at + Vector3.DOWN * (CARD_SIZE.y * 0.5 + 0.04)))
			cols.append(CLOTH[rng.randi() % CLOTH.size()])
		s += LAUNDRY_SPACING_M
	s = CABLE_SPACING_M * 0.5
	while s < _track.length:
		for h: float in [8.0, 8.9]:  # two tangled cables, one a little higher
			var l: float = rng.randf_range(-SPAN_HALF_M, -SPAN_HALF_M * 0.6)
			var r: float = rng.randf_range(SPAN_HALF_M * 0.6, SPAN_HALF_M)
			var prev2: Vector3 = Vector3.INF
			for i: int in 4:
				var p: Vector3 = _at(s, lerpf(l, r, float(i) / 3.0), h + _sag(float(i) / 3.0, 0.9))
				if prev2 != Vector3.INF:
					cables.append(_seg(prev2, p))
				prev2 = p
		s += CABLE_SPACING_M
	_multimesh("laundry_line", _box(0.02, 0.02, 1.0), cables, [], _mat(Color(0.08, 0.08, 0.08), 0.8))
	_multimesh("laundry_card", QuadMesh.new(), cards, cols, _cloth_mat())


## Dolapdere: satellite dishes on poles on the kerb side, one per DISH_SPACING_M, on a random side.
func _dishes(rng: RandomNumberGenerator) -> void:
	var poles: Array[Transform3D] = []
	var dishes: Array[Transform3D] = []
	var s: float = DISH_SPACING_M * 0.5
	while s < _track.length:
		var side: float = KERB_POST_M if rng.randf() < 0.5 else -KERB_POST_M
		if _kerb_ok(s, side):
			poles.append(Transform3D(Basis(), _at(s, side, 2.2)))
			var tilt: Basis = Basis(Vector3.RIGHT, deg_to_rad(-35.0))
			dishes.append(Transform3D(tilt, _at(s, side, 4.5)))
		s += DISH_SPACING_M
	_multimesh("dish_pole", _cyl(0.05, 4.4), poles, [], _mat(Color(0.12, 0.12, 0.12), 0.6))
	_multimesh("dish", _cyl_dish(), dishes, [], _mat(Color(0.78, 0.78, 0.76), 0.45, 0.4))


## Nisantasi: a black bollard every BOLLARD_SPACING_M on each kerb (about 60 % of the spots).
func _bollards(rng: RandomNumberGenerator) -> void:
	var xfs: Array[Transform3D] = []
	var s: float = 0.0
	while s < _track.length:
		for side: float in [-KERB_POST_M, KERB_POST_M]:
			if rng.randf() < 0.6 and _kerb_ok(s, side):
				xfs.append(Transform3D(Basis(), _at(s, side, 0.42)))
		s += BOLLARD_SPACING_M
	_multimesh("bollard", _cyl(0.11, 0.85), xfs, [], _mat(Color(0.03, 0.03, 0.03), 0.5))


## Nisantasi: a bin on the kerb every BIN_SPACING_M, the CC0 trash can model.
func _bins(rng: RandomNumberGenerator) -> void:
	var mesh: Mesh = StreetProps._mesh_of(StreetProps.DIR + "trash_can.glb")
	if mesh == null:
		return
	var xfs: Array[Transform3D] = []
	var s: float = BIN_SPACING_M * 0.5
	while s < _track.length:
		var side: float = KERB_POST_M if rng.randf() < 0.5 else -KERB_POST_M
		if _kerb_ok(s, side):
			xfs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), _at(s, side, 0.0)))
		s += BIN_SPACING_M
	_multimesh("trash_can", mesh, xfs, [], null)


## One MultiMeshInstance3D per cell of CELL_M, placed at the cell centre (visibility ranges measured from there).
func _multimesh(kind: String, mesh: Mesh, xfs: Array[Transform3D], cols: Array, mat: Material, cell_m: float = CELL_M, vis_end_m: float = VIS_END_M) -> void:
	if xfs.is_empty() or mesh == null:
		return
	placed[kind] = xfs.size()
	var groups: Dictionary = {}
	for i: int in xfs.size():
		var c := Vector2i(floori(xfs[i].origin.x / cell_m), floori(xfs[i].origin.z / cell_m))
		if not groups.has(c):
			groups[c] = []
		(groups[c] as Array).append(i)
	for c: Vector2i in groups:
		var ids: Array = groups[c]
		var centre := Vector3((float(c.x) + 0.5) * cell_m, 0.0, (float(c.y) + 0.5) * cell_m)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = not cols.is_empty()
		mm.mesh = mesh
		mm.instance_count = ids.size()
		for j: int in ids.size():
			var xf: Transform3D = xfs[ids[j]]
			mm.set_instance_transform(j, Transform3D(xf.basis, xf.origin - centre))
			if mm.use_colors:
				mm.set_instance_color(j, cols[ids[j]])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "%s_%d_%d" % [kind, c.x, c.y]
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.visibility_range_end = vis_end_m
		mmi.visibility_range_end_margin = 20.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
		mmi.position = centre


static func _box(x: float, y: float, z: float) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3(x, y, z)
	return m


static func _cyl(radius: float, height: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = 6
	m.rings = 1
	return m


static func _cyl_dish() -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = 0.42
	m.bottom_radius = 0.06
	m.height = 0.16
	m.radial_segments = 8
	m.rings = 1
	return m


static func _bulb_mesh() -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = 0.08
	m.height = 0.16
	m.radial_segments = 6
	m.rings = 3
	return m


func _bulb_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var warm := Color(1.0, 0.78, 0.5)
	m.albedo_color = warm
	m.emission_enabled = true
	m.emission = warm
	m.emission_energy_multiplier = 5.0 if _night else 1.0  ## HDR emission: bloom picks the bulbs up at night, faint by day
	return m


static func _mat(colour: Color, roughness: float, metallic: float = 0.0, double_sided: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = roughness
	m.metallic = metallic
	if double_sided:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _cloth_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

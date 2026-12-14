class_name BogazWaterfront
extends Node3D
## Sea side of the Bogaz coast road, beyond the iron railing: waterside timber houses (yali) with stone boat sheds
## standing in the water, a stone quay shelf with coping and mooring bollards along the open stretches, and two more
## ferries far out on the strait. The pieces are the Blender kit in assets/world/kits/landmarks (build_yali.py).
## It also dresses the strait itself: the track's water meshes get bogaz_water.gdshader, whose night light streaks stand
## in for FarScenery's streak quads.
## Scenery only, no colliders: it all lies beyond the seaside railing. Placement reads the centreline JSON (arc length s,
## position, right vector), so it needs no Track node; the sea is on the left of the race direction (negative lateral).
## Time of day is read from the RaceScene above (config.time_of_day); without one it is day.

const DIR: String = "res://assets/world/kits/landmarks/"
const CENTRELINE: String = "res://assets/world/istanbul_bogaz/istanbul_bogaz_centerline.json"
const CC0_DIR: String = "res://assets/textures/cc0/"
const FERRY_KIT: String = "res://assets/world/kits/bosphorus/ferry_lod0.glb"
const SHELF_LAT_M: float = -13.4  ## lateral of the shelf's landward edge: just seaward of the railing (sea side is negative)
const YALI_PLAN: Array = [["a", 214.0], ["b", 457.0], ["c", 522.0], ["d", 588.0], ["a", 689.0]]  ## variant, arc length s of the module centre
const YALI_PLAN_LOW: Array = [["a", 214.0], ["c", 522.0], ["a", 689.0]]
const SHELF_HALF_M: Dictionary = {"a": 11.5, "b": 10.0, "c": 13.5, "d": 9.0}  ## half length of a yali module (house plus quay)
const QUAY_S0: float = 172.0
const QUAY_S1: float = 724.0
const QUAY_STEP_M: float = 12.0  ## length of the kit module
const QUAY_MIN_M: float = 5.0  ## a shorter free stretch stays open water
const QUAY_CHUNK: int = 6  ## modules per MultiMesh: one draw per surface per chunk
## s intervals the quay and houses leave alone: the mosque quay (Landmarks), the two ferry piers
const KEEP_OUT: Array = [[246.0, 354.0], [386.0, 422.0], [626.0, 658.0]]
## LOD2 is the photo elevation: it starts where the kit LOD1 is under about 110 px wide; nearer, the mipmapped photo
## blurred its trim into the paint and the kit's crisp frames read better
const LOD_RANGES: Array = [[0.0, 150.0], [150.0, 250.0], [250.0, 1600.0]]  ## LOD0 (window frames, eaves, shutters) out to 150 m: at 80 m the houses read as plain boxes
const LOD_RANGES_LOW: Array = [[0.0, 60.0], [60.0, 200.0], [200.0, 1600.0]]  ## the chase view meets the first house at 70 to 200 m: sashes, shutters and brackets (LOD1) stay that far
const QUAY_END_M: float = 420.0
const MIRROR_SKIP_BIT: int = 1 << 4  ## props layer: the planar mirror leaves it out (PlanarReflection.excluded_layers)
const NIGHT_BY_TOD: Dictionary = {"day": 0.0, "sunset": 0.2, "night": 1.0}  ## sunset was 0.5: half of the night's lamp wash on houses the low sun still lights
## Final production (2026-12-14): the track's finishing values that live on nodes of other owners, written once they exist
## (_tune_fronts, _grade_track). Only uniforms with neutral defaults that nothing else writes, so no other value is overwritten.
## Street fronts (photo_facade / storefront_glass emit_gain, emit_warmth): the night pictures and the street wash are sodium
## orange and the row glowed at 0.7 of its night level at sunset. [gain, warmth]
const FRONT_LIGHT: Dictionary = {"sunset": [0.22, 0.6], "night": [0.6, 0.3]}  # night 0.7 / 0.5 until the fine tune: the restaurant row still read orange-amber, 7 to 8 % of it at the clip point
const FRONT_WHITE: Vector3 = Vector3(1.0, 0.8, 0.58)  ## linear: the warm white the street light is pulled toward
const FRONT_NODE: String = "StreetFronts"
const FRONT_SHADERS: PackedStringArray = ["res://world/street_fronts/photo_facade.gdshader", "res://world/street_fronts/storefront_glass.gdshader"]
## PostFx split tone on this track (post_grade.gdshader track_*): [shadow tint, highlight tint, saturation scale]. The hour's
## own grade warms shadows and highlights alike: the sunset read as one orange wash and the floodlit walls as orange.
const TRACK_TONE: Dictionary = {
	"sunset": [Vector3(0.96, 0.99, 1.06), Vector3(1.01, 1.0, 0.99), 0.95],  # highlights were 1.03 / 0.97: the pale sky went pink
	"night": [Vector3(0.9, 0.95, 1.12), Vector3(1.0, 1.0, 1.0), 0.9]}
const POST_NODE: String = "PostFx"
const LAMP_WASH: Color = Color(1.0, 0.86, 0.68)  ## promenade lamp wash on the houses (bogaz_waterfront.gdshader wash): the shader's 1.0, 0.74, 0.5 is sodium orange in linear
## Paint of the clapboards per variant: oxblood red, ochre, off-white, blue-grey (the old Bosphorus house paints)
const TIMBER_TINT: Dictionary = {
	"a": Color(0.37, 0.12, 0.1), "b": Color(0.8, 0.62, 0.34), "c": Color(0.86, 0.83, 0.74), "d": Color(0.5, 0.6, 0.67)}
const SURFACE_SHADER: Shader = preload("res://world/istanbul_bogaz/bogaz_waterfront.gdshader")
## Kit surface -> [tint, CC0 texture folder, tile m, roughness, texture share, texture colour share, texture gain]
const SURFACES: Dictionary = {
	"M_Timber": [Color.WHITE, "white_plaster_02", 3.0, 0.7, 0.3, 0.0, 4.0],  # weathered paint: the texture's luminance only
	"M_Trim": [Color(0.9, 0.88, 0.82), "", 1.0, 0.6, 0.0, 0.0, 1.0],
	"M_Stone": [Color(0.92, 0.93, 0.98), "large_sandstone_blocks_01", 2.6, 0.85, 1.0, 0.8, 1.5],
	"M_Paving": [Color(0.95, 0.93, 0.9), "concrete_pavers_02", 2.0, 0.8, 1.0, 0.5, 2.2],
	"M_Roof": [Color(0.66, 0.56, 0.54), "clay_roof_tiles_03", 1.8, 0.85, 1.0, 0.8, 1.0]}
const BOARD_M: float = 0.24  ## clapboard exposure
## LOD2: photo elevation of the timber storeys (assets_src/world/kit_landmarks/build_yali_photo.py), per variant a
## day picture in its paint and per source picture the derived night window light
const PHOTO_DIR: String = "res://assets/world/kits/landmarks/yali_photo/"
const PHOTO_OF: Dictionary = {"a": "01", "b": "01", "c": "02", "d": "02"}
const PHOTO_TRIM_WASH: float = 0.35  ## lamp wash on the photo's trim and glass (its paint takes the kit's timber wash): more and the house glowed pink-white
const PHOTO_NIGHT_DIM: float = 0.5  ## photo albedo share at night (and the LOD2 eave trim): its trim area is far larger than the kit's, it washed the house out
const PHOTO_FILL_K: float = 0.35  ## moon fill share on the photo: at the kit's full fill the front read lilac-grey, not dark
const PHOTO_GLOW_K: float = 2.25  ## the photo's windows are smaller than the kit's panes: brighter, or the lit ones read dimmer than the mosque
const PANE_GLOW: float = 0.85  ## lit pane emission at night (the pane's vertex colour is its light); 1.5 bloomed the amber to white
const WASH_ENERGY: float = 0.6  ## promenade lamp wash on the house at night
const TIMBER_WASH_LUMA: float = 0.28  ## the timber wash is scaled to this paint luminance: oxblood needs 2.5 times the wash, off-white half of it
const NIGHT_FILL: Vector3 = Vector3(0.12, 0.16, 0.26)  ## moon and sky fill at night, linear share of the paint: the upper storey fell to black above the lamps
const SUNSET_BOUNCE: Vector3 = Vector3(0.25, 0.21, 0.10)  ## sunset only (shader bounce), linear share of the paint: the house fronts that look away from the low sun were near black. Painted boards take it scaled to their paint like the night wash (TIMBER_WASH_LUMA): at the plain share the oxblood boards stayed at 13, 0, 0
const WATER_SHADER: Shader = preload("res://shaders/bogaz_water.gdshader")
const WATER_TEX: String = "res://assets/world/water/"
const WATER_TRIES: int = 120  ## frames to wait for the builder's water meshes
## bogaz_water.gdshader uniforms per time of day (TimeOfDay tunes only world/materials/water.gdshader). sun_colour is
## the glitter of the sun or the moon (linear, with its energy); its direction is read from the sky, see _aim_glitter.
const WATER_LOOK: Dictionary = {
	## day: a darker, hazier mirror and broader, calmer ripples; the bright sky blue on fine facets read as noise at speed
	## round 3 (score 2026-12-11: the day sea tiled and read noisy): turned octaves and wind patches break the repeat, a
	## softer zenith blue and calmer chop stop the saturated speckle
	## fix pass: a warm town mirror (0.42, 0.38, 0.33 at 0.55) read as khaki mud, a cobalt zenith (0.1, 0.24, 0.48) as near
	## speckle, chop 0.18 at far_calm 0.35 caught the sky over the crest as a dashed white line: a teal-grey town mirror,
	## a grey-blue zenith, calmer near and far facets
	"day": {"deep_colour": Color(0.04, 0.15, 0.2), "shore_colour": Color(0.22, 0.29, 0.3), "shore_base_colour": Color(0.27, 0.3, 0.3), "shore_base_mix": 0.4, "zenith_colour": Color(0.13, 0.23, 0.37),
		"horizon_colour": Color(0.5, 0.62, 0.74), "sun_colour": Vector3(1.4, 1.3, 1.1), "sun_sharp": 500.0, "blocker_glow": Vector3(0.3, 0.26, 0.2),
		"chop_tile_m": 6.0, "chop_strength": 0.15, "ripple_lod": 3.0, "far_calm": 0.27, "octave_turn": 0.9, "patch_m": 240.0, "patch_calm": 0.45},
	"sunset": {"deep_colour": Color(0.05, 0.12, 0.2), "shore_colour": Color(0.17, 0.18, 0.22), "zenith_colour": Color(0.17, 0.27, 0.52),
		"horizon_colour": Color(0.7, 0.66, 0.68), "sun_colour": Vector3(3.2, 2.3, 1.3), "sun_sharp": 220.0, "streak_energy": 0.15,
		"blocker_glow": Vector3(0.2, 0.17, 0.13)},  # final production 2026-12-14: the orange horizon (0.98, 0.7, 0.44) turned the whole strait orange; the sky is warm on the sun's side only
	"night": {"deep_colour": Color(0.012, 0.02, 0.04), "shore_colour": Color(0.02, 0.025, 0.04), "shore_top_m": 110.0, "zenith_colour": Color(0.05, 0.065, 0.11),
		"horizon_colour": Color(0.16, 0.19, 0.27), "sun_colour": Vector3(0.32, 0.37, 0.5), "sun_sharp": 70.0, "streak_energy": 1.0,
		"blocker_glow": Vector3(0.8, 0.6, 0.36)}}  # was 0.85, 0.5, 0.17: the mosque's flood is warm white now (Landmarks.setup)
const SKY_DIR_PARAMS: PackedStringArray = ["sun_dir", "moon_dir"]  ## the sky shader's light direction (TimeOfDay): day_sky, moon_night_sky
const BLOCKER_RADIUS_M: float = 20.0  ## the quay mosque hides the far-shore lights behind it (no streaks under its plinth) and the water at its foot mirrors its wall
## Night lights the water mirrors as streaks: world position, radius m, linear colour. Bridge (FarScenery: towers x 350
## and 950, deck 75 m up at z 800), the far mosque, the quay mosque (Landmarks, s 300).
const STREAK_LIGHTS: Array = [
	[Vector3(350.0, 45.0, 800.0), 8.0, Color(1.6, 0.1, 0.05)], [Vector3(950.0, 45.0, 800.0), 8.0, Color(1.6, 0.1, 0.05)],
	[Vector3(500.0, 72.0, 800.0), 10.0, Color(0.8, 0.2, 0.12)], [Vector3(650.0, 72.0, 800.0), 10.0, Color(1.0, 0.1, 0.05)],
	[Vector3(800.0, 72.0, 800.0), 10.0, Color(0.8, 0.2, 0.12)], [Vector3(255.0, 25.0, 570.0), 18.0, Color(1.2, 0.86, 0.5)],
	[Vector3(343.0, 12.0, -201.0), 14.0, Color(1.3, 0.94, 0.56)]]  # the two mosques: warm white as their floods (were 1.2, 0.72, 0.24 and 1.3, 0.78, 0.26)
const FAR_STREAK_QUADS: String = "WaterReflections"  ## FarScenery's streak quads: hidden once the shader draws the streaks
const BOAT_KITS: Dictionary = {"kayik": "res://assets/world/kits/landmarks/boat_kayik.glb", "launch": "res://assets/world/kits/landmarks/boat_launch.glb"}
const WATER_Y: float = -1.2  ## the Bogaz water plane (water_00); a boat's origin is its waterline
## Boats moored off the quay ahead of the start straight (owner reference 2026-12-07: Ortakoy at night has boats):
## kind, arc length s, metres seaward of the shelf edge, heading off the road direction (deg). One MultiMesh per kind.
const BOATS: Array = [["kayik", 575.0, 16.0, 25.0], ["launch", 604.0, 34.0, -15.0], ["kayik", 690.0, 20.0, 160.0],
	["kayik", 740.0, 42.0, 70.0], ["launch", 790.0, 24.0, 10.0], ["kayik", 860.0, 30.0, -40.0]]
const BOATS_LOW: Array = [["kayik", 575.0, 16.0, 25.0], ["kayik", 690.0, 20.0, 160.0], ["kayik", 740.0, 42.0, 70.0]]
const BOAT_BOB_M: float = 0.08  ## swell: heave amplitude
const BOAT_ROLL_DEG: float = 2.0  ## swell: roll amplitude
const FERRIES: Array = [  ## x on the strait, speed m/s, z range of the out-and-back run, start phase
	{"x": 556.0, "speed": 3.6, "z0": -430.0, "z1": 120.0, "phase": 0.15},
	{"x": 600.0, "speed": 2.9, "z0": -200.0, "z1": 300.0, "phase": 0.7}]

var stats: Dictionary = {}  ## counts for tests and the report
var _tod: String = "day"
var _night: float = 0.0
var _low: bool = false
var _centre: Array = []  ## [{s, pos, right, tangent}] one per sample
var _mats: Dictionary = {}
var _ferries: Array[Node3D] = []
var _ferry_state: Array[float] = []
var _boat_mm: Array[MultiMesh] = []
var _boat_base: Array = []  ## per MultiMesh: [Transform3D] at rest
var _clock: float = 0.0
var _water_tries: int = WATER_TRIES
var _look_tries: int = WATER_TRIES  ## frames to wait for the street fronts and the PostFx pass (RaceScene adds them after the track)
var _fronts_done: bool = false
var _post_mat: ShaderMaterial = null


func _ready() -> void:
	_tod = _find_tod()
	_night = float(NIGHT_BY_TOD.get(_tod, 0.0))
	_low = Settings.get_preset_id() == "low"
	if not _load_centreline():
		push_warning("BogazWaterfront: no centreline, nothing built")
		return
	var plan: Array = YALI_PLAN_LOW if _low else YALI_PLAN
	var used: Array = []
	for item: Array in plan:
		_add_yali(String(item[0]), float(item[1]))
		var half: float = float(SHELF_HALF_M[String(item[0])])
		used.append([float(item[1]) - half, float(item[1]) + half])
	_add_quay(used)
	_add_ferries()
	_add_boats()


func _process(delta: float) -> void:
	_clock += delta
	if _water_tries > 0:  # the builder adds the water, and RaceScene the far scenery, after this node is ready
		_water_tries -= 1
		if not stats.has("water_meshes"):
			_dress_water()
		else:
			var aimed: bool = _aim_glitter()
			if (_night <= 0.0 or _hide_far_streaks()) and aimed:
				_water_tries = 0
	if _look_tries > 0:
		_look_tries -= 1
		_fronts_done = _fronts_done or _tune_fronts()
		if _fronts_done and (_post_mat != null or _grade_track()):
			_look_tries = 0
	for m: int in _boat_mm.size():
		var base: Array = _boat_base[m]
		for i: int in base.size():
			var ph: float = float(i) * 1.7 + float(m) * 0.9
			var t: Transform3D = base[i]
			var sway := Basis(t.basis.x.normalized(), deg_to_rad(BOAT_ROLL_DEG) * sin(_clock * 0.9 + ph))
			_boat_mm[m].set_instance_transform(i, Transform3D(sway * t.basis, t.origin + Vector3.UP * BOAT_BOB_M * sin(_clock * 1.3 + ph)))
	for i: int in _ferries.size():
		var f: Dictionary = FERRIES[i]
		var run: float = absf(float(f["z1"]) - float(f["z0"]))
		_ferry_state[i] = fposmod(_ferry_state[i] + delta * float(f["speed"]) / run, 2.0)
		var going_out: bool = _ferry_state[i] < 1.0
		var p: float = _ferry_state[i] if going_out else 2.0 - _ferry_state[i]
		_ferries[i].position = Vector3(float(f["x"]), -0.2, lerpf(float(f["z0"]), float(f["z1"]), p))
		_ferries[i].basis = Basis.looking_at(Vector3(0.0, 0.0, 1.0 if going_out else -1.0))


func _exit_tree() -> void:
	if _post_mat != null:  # the pass may outlive the track: hand the hour's own grade back
		_post_mat.set_shader_parameter("track_tone", 0.0)
		_post_mat.set_shader_parameter("track_saturation", 1.0)
		_post_mat = null


## Street fronts of this track: the finishing of their night light. False until RaceScene has added them.
func _tune_fronts() -> bool:
	if not FRONT_LIGHT.has(_tod):
		return true
	var fronts: Node = get_tree().root.find_child(FRONT_NODE, true, false)
	if fronts == null:
		return false
	var light: Array = FRONT_LIGHT[_tod]
	var seen: Dictionary = {}
	for n: Node in fronts.find_children("*", "GeometryInstance3D", true, false):
		var mats: Array = [(n as GeometryInstance3D).material_override]
		var mesh: Mesh = (n as MeshInstance3D).mesh if n is MeshInstance3D else ((n as MultiMeshInstance3D).multimesh.mesh if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null else null)
		for i: int in (mesh.get_surface_count() if mesh != null else 0):
			mats.append(mesh.surface_get_material(i))
			if n is MeshInstance3D:
				mats.append((n as MeshInstance3D).get_surface_override_material(i))
		for m: Variant in mats:
			if m is ShaderMaterial and not seen.has(m) and (m as ShaderMaterial).shader != null and FRONT_SHADERS.has((m as ShaderMaterial).shader.resource_path):
				seen[m] = true
				(m as ShaderMaterial).set_shader_parameter("emit_gain", float(light[0]))
				(m as ShaderMaterial).set_shader_parameter("emit_warmth", float(light[1]))
				(m as ShaderMaterial).set_shader_parameter("emit_white", FRONT_WHITE)
	stats["front_materials"] = seen.size()
	return true


## The PostFx pass of the race: this track's split tone for the hour. False until the pass exists.
func _grade_track() -> bool:
	if not TRACK_TONE.has(_tod):
		return true
	var post: Node = get_tree().root.find_child(POST_NODE, true, false)
	if post == null:
		return false
	for c: Node in post.get_children():
		if c is ColorRect and (c as ColorRect).material is ShaderMaterial:
			var tone: Array = TRACK_TONE[_tod]
			_post_mat = (c as ColorRect).material as ShaderMaterial
			_post_mat.set_shader_parameter("track_shadow", tone[0])
			_post_mat.set_shader_parameter("track_highlight", tone[1])
			_post_mat.set_shader_parameter("track_saturation", float(tone[2]))
			_post_mat.set_shader_parameter("track_tone", 1.0)
			return true
	return false


func _find_tod() -> String:
	var n: Node = get_parent()
	while n != null:
		var cfg: Variant = n.get("config")
		if cfg != null and cfg is Object and (cfg as Object).get("time_of_day") != null:
			return String((cfg as Object).get("time_of_day"))
		n = n.get_parent()
	return "day"


func _load_centreline() -> bool:
	if not FileAccess.file_exists(CENTRELINE):
		return false
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(CENTRELINE))
	if not data is Dictionary or not (data as Dictionary).has("samples"):
		return false
	for sm: Variant in (data as Dictionary)["samples"]:
		var d: Dictionary = sm
		var p: Array = d["pos"]
		var r: Array = d["right"]
		var t: Array = d["tangent"]
		_centre.append({"s": float(d["offset_m"]), "pos": Vector3(p[0], p[1], p[2]), "right": Vector3(r[0], r[1], r[2]), "tangent": Vector3(t[0], t[1], t[2])})
	return _centre.size() > 10


## World transform of the kit frame at arc length s: +X along the road, local +Z to the right (landward), origin on the
## shelf's landward edge SHELF_LAT_M to the sea side of the centre line.
func frame_at(s: float) -> Transform3D:
	var i: int = clampi(int(floor(s / float(_centre[1]["s"] - _centre[0]["s"]))), 0, _centre.size() - 2)
	var a: Dictionary = _centre[i]
	var b: Dictionary = _centre[i + 1]
	var k: float = clampf((s - float(a["s"])) / maxf(float(b["s"]) - float(a["s"]), 0.001), 0.0, 1.0)
	var pos: Vector3 = (a["pos"] as Vector3).lerp(b["pos"], k)
	var right: Vector3 = ((a["right"] as Vector3).lerp(b["right"], k)).normalized()
	var tang: Vector3 = ((a["tangent"] as Vector3).lerp(b["tangent"], k)).normalized()
	return Transform3D(Basis(tang, Vector3.UP, right), pos + right * SHELF_LAT_M)


# --- yali ------------------------------------------------------------------------------------------

func _add_yali(variant: String, s: float) -> void:
	var root := Node3D.new()
	root.name = "Yali_%s_%d" % [variant, int(s)]
	add_child(root)
	root.transform = frame_at(s)
	var ranges: Array = LOD_RANGES_LOW if _low else LOD_RANGES
	for lod: int in 3:
		var scene: PackedScene = load(DIR + "landmark_yali_%s_lod%d.glb" % [variant, lod]) as PackedScene
		var inst: Node3D = scene.instantiate() as Node3D
		root.add_child(inst)
		for mi: Node in inst.find_children("*", "MeshInstance3D", true, false):
			_style(mi as MeshInstance3D, variant, lod, ranges)
	stats["yali"] = int(stats.get("yali", 0)) + 1


func _style(mi: MeshInstance3D, variant: String, lod: int, ranges: Array) -> void:
	mi.visibility_range_begin = float((ranges[lod] as Array)[0])
	mi.visibility_range_end = float((ranges[lod] as Array)[1])
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if lod == 0:
		mi.layers = (mi.layers & ~1) | MIRROR_SKIP_BIT  ## the wet-road mirror leaves the near LOD out
	for i: int in mi.mesh.get_surface_count():
		var src: Material = mi.mesh.surface_get_material(i)
		var surf: String = src.resource_name if src != null else ""
		mi.set_surface_override_material(i, _material(surf + "/far" if lod == 2 and surf == "M_Trim" else surf, variant))


# --- quay ------------------------------------------------------------------------------------------

func _add_quay(taken: Array) -> void:
	var blocked: Array = KEEP_OUT.duplicate()
	blocked.append_array(taken)
	var scene: PackedScene = load(DIR + "landmark_quay_lod0.glb") as PackedScene
	var inst: Node3D = scene.instantiate() as Node3D
	var src_mi: MeshInstance3D = inst.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var mesh: ArrayMesh = src_mi.mesh.duplicate() as ArrayMesh
	for i: int in mesh.get_surface_count():
		var src: Material = mesh.surface_get_material(i)
		mesh.surface_set_material(i, _material(src.resource_name if src != null else "", "a"))
	inst.free()
	# Each free stretch between the houses, the mosque quay and the piers is filled end to end: modules on a fixed
	# 12 m grid left open water at a house's shelf and, on a bend, a gap between every two of them.
	blocked.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	blocked.append([QUAY_S1, QUAY_S1])
	var spots: Array[Transform3D] = []
	var from: float = QUAY_S0
	for iv: Array in blocked:
		var to: float = minf(float(iv[0]), QUAY_S1)
		if to - from >= QUAY_MIN_M:
			var n: int = maxi(1, roundi((to - from) / QUAY_STEP_M))
			for k: int in n:
				spots.append(_span(lerpf(from, to, float(k) / float(n)), lerpf(from, to, float(k + 1) / float(n))))
		from = maxf(from, float(iv[1]))
	var chunk: int = 0
	while chunk * QUAY_CHUNK < spots.size():
		var part: Array = spots.slice(chunk * QUAY_CHUNK, (chunk + 1) * QUAY_CHUNK)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = part.size()
		for k: int in part.size():
			mm.set_instance_transform(k, part[k])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Quay%d" % chunk
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = QUAY_END_M
		add_child(mmi)
		chunk += 1
	stats["quay"] = spots.size()
	stats["quay_chunks"] = chunk


## Kit frame of a quay module stretched over arc lengths a..b: its ends meet its neighbours on the shelf's landward edge.
func _span(a: float, b: float) -> Transform3D:
	var p0: Vector3 = frame_at(a).origin
	var p1: Vector3 = frame_at(b).origin
	var along: Vector3 = p1 - p0
	return Transform3D(Basis(along / QUAY_STEP_M, Vector3.UP, along.cross(Vector3.UP).normalized()), (p0 + p1) * 0.5)


# --- ferries ---------------------------------------------------------------------------------------

func _add_ferries() -> void:
	if not ResourceLoader.exists(FERRY_KIT):
		return
	var scene: PackedScene = load(FERRY_KIT) as PackedScene
	var count: int = 1 if _low else FERRIES.size()
	for i: int in count:
		var ferry: Node3D = scene.instantiate() as Node3D
		ferry.name = "DistantFerry%d" % i
		for mi: Node in ferry.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ferry)
		_ferries.append(ferry)
		_ferry_state.append(float((FERRIES[i] as Dictionary)["phase"]) * 2.0)
	set_process(true)
	stats["ferries"] = count


# --- boats ----------------------------------------------------------------------------------------

## Moored boats (assets_src/world/kit_landmarks/build_boats.py, in-house). One MultiMesh per kind: a kind costs one
## draw per material, however many boats. Lamps and windows glow at dusk and night.
func _add_boats() -> void:
	var by_kind: Dictionary = {}
	for b: Array in (BOATS_LOW if _low else BOATS):
		var fr: Transform3D = frame_at(float(b[1]))
		var sea: Vector3 = -fr.basis.z
		var pos: Vector3 = fr.origin + sea * float(b[2])
		pos.y = WATER_Y
		var heading: Basis = Basis(Vector3.UP, deg_to_rad(float(b[3]))) * Basis(fr.basis.x, Vector3.UP, fr.basis.z).orthonormalized()
		if not by_kind.has(b[0]):
			by_kind[b[0]] = []
		(by_kind[b[0]] as Array).append(Transform3D(heading, pos))
	var count: int = 0
	for kind: String in by_kind:
		var path: String = BOAT_KITS[kind]
		if not ResourceLoader.exists(path):
			continue
		var src: Node = (load(path) as PackedScene).instantiate()
		var found: Array[Node] = src.find_children("*", "MeshInstance3D", true, false)
		if found.is_empty():
			src.free()
			continue
		var mesh: Mesh = (found[0] as MeshInstance3D).mesh.duplicate() as Mesh
		src.free()
		for si: int in mesh.get_surface_count():
			mesh.surface_set_material(si, _boat_mat(mesh.surface_get_material(si)))
		var xfs: Array = by_kind[kind]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = xfs.size()
		for i: int in xfs.size():
			mm.set_instance_transform(i, xfs[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Boats_%s" % kind
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.layers = MIRROR_SKIP_BIT
		mmi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF  # the swell moves them in _process
		add_child(mmi)
		_boat_mm.append(mm)
		_boat_base.append(xfs)
		count += xfs.size()
	stats["boats"] = count
	set_process(true)


func _boat_mat(src: Material) -> StandardMaterial3D:
	var name: String = src.resource_name if src != null else ""
	var m := StandardMaterial3D.new()
	m.albedo_color = (src as BaseMaterial3D).albedo_color if src is BaseMaterial3D else Color(0.8, 0.8, 0.8)
	m.roughness = 0.55
	if name.begins_with("M_Glass") or name.begins_with("M_Lamp"):
		var lamp: bool = name.begins_with("M_Lamp")
		m.emission_enabled = _night > 0.0
		m.emission = Color(1.0, 0.92, 0.75) if lamp else Color(1.0, 0.72, 0.4)
		m.emission_energy_multiplier = (6.0 if lamp else 2.2) * _night
	else:
		_lamp_wash(m)
	return m


# --- materials -------------------------------------------------------------------------------------

func _tex(folder: String, file: String) -> Texture2D:
	var path: String = CC0_DIR + folder + "/" + file
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


## Dusk and night: a boat is never a black cut-out. A faint warm wash stands for the promenade lamps.
func _lamp_wash(m: StandardMaterial3D) -> void:
	if _night <= 0.0:
		return
	m.emission_enabled = true
	m.emission = Color(1.0, 0.74, 0.5) * (m.albedo_color * 0.55 + Color(0.12, 0.12, 0.12))
	m.emission_energy_multiplier = 0.45 * _night


## Kit surface to material. Paint, stone, tiles and panes share bogaz_waterfront.gdshader (the house is never a black
## cut-out at night: the shader washes it with the promenade lamps; a real light per house is over the Low budget).
func _material(surface: String, variant: String) -> Material:
	var key: String = surface + ("/" + variant if surface == "M_Timber" or surface == "M_Photo" else "")
	var far_trim: bool = surface == "M_Trim/far"  # eave and cornice over the LOD2 photo: dimmed with it at night
	if far_trim:
		key = surface
		surface = "M_Trim"
	if _mats.has(key):
		return _mats[key]
	var m: Material
	var paint: Color = (TIMBER_TINT.get(variant, Color.WHITE) as Color).srgb_to_linear()
	var wash_k: float = clampf(TIMBER_WASH_LUMA / maxf(paint.get_luminance(), 0.01), 0.5, 2.5)
	if surface == "M_Photo":
		var pm := ShaderMaterial.new()
		pm.shader = SURFACE_SHADER
		pm.set_shader_parameter("photo", 1.0)
		pm.set_shader_parameter("photo_tex", load(PHOTO_DIR + "yali_%s.jpg" % variant))
		pm.set_shader_parameter("light_tex", load(PHOTO_DIR + "yali_%s_lights.jpg" % PHOTO_OF.get(variant, "01")))
		pm.set_shader_parameter("roughness_value", 0.75)
		pm.set_shader_parameter("photo_dim", lerpf(1.0, PHOTO_NIGHT_DIM, _night))
		pm.set_shader_parameter("glow", PANE_GLOW * PHOTO_GLOW_K * _night)
		pm.set_shader_parameter("wash_energy", WASH_ENERGY * _night * wash_k)  # the paint takes the kit timber wash
		pm.set_shader_parameter("wash", LAMP_WASH)
		pm.set_shader_parameter("photo_trim_wash", WASH_ENERGY * _night * PHOTO_TRIM_WASH)
		pm.set_shader_parameter("fill", NIGHT_FILL * _night * PHOTO_FILL_K)
		m = pm
	elif SURFACES.has(surface) or surface == "M_Glass":
		var sm := ShaderMaterial.new()
		sm.shader = SURFACE_SHADER
		if surface == "M_Glass":
			sm.set_shader_parameter("pane", 1.0)
			sm.set_shader_parameter("glow", PANE_GLOW * _night)
		else:
			var r: Array = SURFACES[surface]
			sm.set_shader_parameter("tint", TIMBER_TINT.get(variant, Color(0.8, 0.62, 0.34)) if surface == "M_Timber" else r[0])
			sm.set_shader_parameter("detail_tex", _tex(String(r[1]), "basecolor.jpg") if String(r[1]) != "" else null)
			sm.set_shader_parameter("tile_m", r[2])
			sm.set_shader_parameter("roughness_value", r[3])
			sm.set_shader_parameter("tex_share", r[4])
			sm.set_shader_parameter("tex_colour", r[5])
			sm.set_shader_parameter("tex_gain", r[6])
			sm.set_shader_parameter("board_m", BOARD_M if surface == "M_Timber" else 0.0)
			sm.set_shader_parameter("wash_energy", WASH_ENERGY * _night * (wash_k if surface == "M_Timber" else 1.0))
			sm.set_shader_parameter("wash", LAMP_WASH)
			sm.set_shader_parameter("fill", NIGHT_FILL * _night)
			if far_trim:  # at night it read as a bright white band over the dark photo front
				var dim: float = lerpf(1.0, PHOTO_NIGHT_DIM, _night)
				sm.set_shader_parameter("tint", (r[0] as Color) * dim)
				sm.set_shader_parameter("wash_energy", WASH_ENERGY * _night * dim)
				sm.set_shader_parameter("fill", NIGHT_FILL * _night * PHOTO_FILL_K)
		m = sm
	else:  # M_Iron; anything unknown is drawn as iron and reported
		var st := StandardMaterial3D.new()
		st.vertex_color_use_as_albedo = true
		st.albedo_color = Color(0.09, 0.09, 0.1)
		st.metallic = 0.6
		st.roughness = 0.5
		if surface != "M_Iron":
			push_warning("BogazWaterfront: unknown surface '%s'" % surface)
		m = st
	if m is ShaderMaterial:
		(m as ShaderMaterial).set_shader_parameter("bounce", SUNSET_BOUNCE * (wash_k if surface == "M_Timber" else 1.0) if _tod == "sunset" else Vector3.ZERO)
	m.resource_name = key
	_mats[key] = m
	return m


# --- water -----------------------------------------------------------------------------------------

## Puts bogaz_water.gdshader on the track's water meshes, once the builder has added them.
func _dress_water() -> void:
	var meshes: Array[Node] = get_parent().find_children("water_*", "MeshInstance3D", true, false)
	if meshes.is_empty():
		return
	var sm := ShaderMaterial.new()
	sm.resource_name = "M_BogazWater"
	sm.shader = WATER_SHADER
	sm.set_shader_parameter("swell_tex", load(WATER_TEX + "water_swell.png"))
	sm.set_shader_parameter("chop_tex", load(WATER_TEX + "water_chop.png"))
	var look: Dictionary = WATER_LOOK.get(_tod, WATER_LOOK["day"])
	for k: String in look:
		sm.set_shader_parameter(k, look[k])
	var mosque: Vector3 = (STREAK_LIGHTS[STREAK_LIGHTS.size() - 1] as Array)[0]
	sm.set_shader_parameter("blocker", Vector3(mosque.x, mosque.z, BLOCKER_RADIUS_M))
	if float(look.get("streak_energy", 0.0)) > 0.0:
		var pos := PackedVector4Array()
		var col := PackedColorArray()
		for l: Array in STREAK_LIGHTS:
			var at: Vector3 = l[0]
			pos.append(Vector4(at.x, at.y, at.z, float(l[1])))
			col.append(l[2])
		sm.set_shader_parameter("streak_pos", pos)
		sm.set_shader_parameter("streak_col", col)
	for n: Node in meshes:
		(n as MeshInstance3D).material_override = sm
	_mats["water"] = sm
	stats["water_meshes"] = meshes.size()


## Points the water's glitter at the sun or the moon of the sky (TimeOfDay writes it to the sky shader). False until
## the sky exists.
func _aim_glitter() -> bool:
	for we: Node in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		var env: Environment = (we as WorldEnvironment).environment
		var sky: ShaderMaterial = env.sky.sky_material as ShaderMaterial if env != null and env.sky != null else null
		for key: String in SKY_DIR_PARAMS:
			var dir: Variant = sky.get_shader_parameter(key) if sky != null else null
			if dir is Vector3:
				(_mats["water"] as ShaderMaterial).set_shader_parameter("sun_dir", (dir as Vector3).normalized())
				stats["glitter_dir"] = dir
				return true
	return false


## The shader draws the streaks now: FarScenery's soft streak quads would double them. False until they exist.
func _hide_far_streaks() -> bool:
	var quads: Node = get_tree().root.find_child(FAR_STREAK_QUADS, true, false)
	if quads is Node3D:
		(quads as Node3D).visible = false
	return quads != null

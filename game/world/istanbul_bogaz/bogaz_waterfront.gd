class_name BogazWaterfront
extends Node3D
## Sea side of the Bogaz coast road, beyond the iron railing: waterside timber houses (yali) with stone boat sheds
## standing in the water, a stone quay shelf with coping and mooring bollards along the open stretches, and two more
## ferries far out on the strait. The pieces are the Blender kit in assets/world/kits/landmarks (build_yali.py).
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
const QUAY_STEP_M: float = 12.0
const QUAY_CHUNK: int = 6  ## modules per MultiMesh: one draw per surface per chunk
## s intervals the quay and houses leave alone: the mosque quay (Landmarks), the two ferry piers
const KEEP_OUT: Array = [[246.0, 354.0], [386.0, 422.0], [626.0, 658.0]]
const LOD_RANGES: Array = [[0.0, 150.0], [150.0, 300.0], [300.0, 1600.0]]  ## LOD0 (window frames, eaves, shutters) out to 150 m: at 80 m the houses read as plain boxes
const LOD_RANGES_LOW: Array = [[0.0, 45.0], [45.0, 170.0], [170.0, 1600.0]]
const QUAY_END_M: float = 420.0
const MIRROR_SKIP_BIT: int = 1 << 4  ## props layer: the planar mirror leaves it out (PlanarReflection.excluded_layers)
const NIGHT_BY_TOD: Dictionary = {"day": 0.0, "sunset": 0.5, "night": 1.0}
## Paint of the timber per variant (linear-ish, multiplied into the plank texture): ochre, oxblood red, cream, grey-green
const TIMBER_TINT: Dictionary = {
	"a": Color(1.4, 1.12, 0.72), "b": Color(1.25, 0.5, 0.38), "c": Color(1.7, 1.58, 1.3), "d": Color(1.1, 1.3, 1.22)}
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
		var half: float = float(SHELF_HALF_M[String(item[0])]) + 0.5
		used.append([float(item[1]) - half, float(item[1]) + half])
	_add_quay(used)
	_add_ferries()


func _process(delta: float) -> void:
	for i: int in _ferries.size():
		var f: Dictionary = FERRIES[i]
		var run: float = absf(float(f["z1"]) - float(f["z0"]))
		_ferry_state[i] = fposmod(_ferry_state[i] + delta * float(f["speed"]) / run, 2.0)
		var going_out: bool = _ferry_state[i] < 1.0
		var p: float = _ferry_state[i] if going_out else 2.0 - _ferry_state[i]
		_ferries[i].position = Vector3(float(f["x"]), -0.2, lerpf(float(f["z0"]), float(f["z1"]), p))
		_ferries[i].basis = Basis.looking_at(Vector3(0.0, 0.0, 1.0 if going_out else -1.0))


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


func _overlaps(s: float, half: float, intervals: Array) -> bool:
	for iv: Array in intervals:
		if s + half > float(iv[0]) and s - half < float(iv[1]):
			return true
	return false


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
		mi.set_surface_override_material(i, _material(src.resource_name if src != null else "", variant))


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
	var spots: Array[Transform3D] = []
	var s: float = QUAY_S0 + QUAY_STEP_M * 0.5
	while s < QUAY_S1:
		if not _overlaps(s, QUAY_STEP_M * 0.5, blocked):
			spots.append(frame_at(s))
		s += QUAY_STEP_M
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


# --- materials -------------------------------------------------------------------------------------

func _tex(folder: String, file: String) -> Texture2D:
	var path: String = CC0_DIR + folder + "/" + file
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


func _textured(base: Color, folder: String, tile_m: float, rough: float, normal: float = 0.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true  ## baked ambient occlusion (the Mobile renderer has no SSAO)
	m.albedo_color = base
	m.albedo_texture = _tex(folder, "basecolor.jpg")
	var nt: Texture2D = _tex(folder, "normal.jpg")
	if nt != null:
		m.normal_enabled = true
		m.normal_texture = nt
		m.normal_scale = normal
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE / tile_m
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = rough
	_lamp_wash(m, m.albedo_texture)
	return m


## Dusk and night: the house is never a black cut-out. A faint warm wash stands for the promenade lamps and the lit windows
## (a real light per house would cost more than the Low budget allows).
func _lamp_wash(m: StandardMaterial3D, tex: Texture2D) -> void:
	if _night <= 0.0:
		return
	m.emission_enabled = true
	m.emission = Color(1.0, 0.74, 0.5) * (m.albedo_color * 0.55 + Color(0.12, 0.12, 0.12))
	m.emission_energy_multiplier = 0.45 * _night
	if tex != null:
		m.emission_texture = tex


func _material(surface: String, variant: String) -> Material:
	var key: String = surface + ("/" + variant if surface == "M_Timber" else "")
	if _mats.has(key):
		return _mats[key]
	var m: StandardMaterial3D
	match surface:
		"M_Timber":
			m = _textured(TIMBER_TINT.get(variant, Color(1.8, 1.5, 1.0)), "dark_wooden_planks", 2.4, 0.78)
		"M_Trim":
			m = StandardMaterial3D.new()  # white paint: no texture (the plaster set is orange)
			m.vertex_color_use_as_albedo = true
			m.albedo_color = Color(0.86, 0.84, 0.78)
			m.roughness = 0.6
			_lamp_wash(m, null)
		"M_Stone":
			m = _textured(Color(0.86, 0.84, 0.78), "sandstone_blocks_08", 2.6, 0.85)
		"M_Paving":
			m = _textured(Color(0.8, 0.78, 0.72), "concrete_pavers_02", 2.0, 0.8)
		"M_Roof":
			m = _textured(Color(0.42, 0.21, 0.15), "clay_plaster", 1.6, 0.9, 0.8)
		"M_Glass":
			m = StandardMaterial3D.new()
			m.vertex_color_use_as_albedo = true
			m.albedo_color = Color(0.1, 0.14, 0.19)
			m.roughness = 0.12
			m.metallic = 0.3
			m.emission_enabled = _night > 0.0
			m.emission = Color(1.0, 0.7, 0.36)
			m.emission_energy_multiplier = 2.2 * _night
		"M_Iron":
			m = StandardMaterial3D.new()
			m.vertex_color_use_as_albedo = true
			m.albedo_color = Color(0.09, 0.09, 0.1)
			m.metallic = 0.6
			m.roughness = 0.5
		_:  # M_Dark and anything unknown: unlit panes and shed interiors
			m = StandardMaterial3D.new()
			m.vertex_color_use_as_albedo = true
			m.albedo_color = Color(0.03, 0.035, 0.04)
			m.roughness = 0.45
			if surface != "M_Dark":
				push_warning("BogazWaterfront: unknown surface '%s'" % surface)
	m.resource_name = key
	_mats[key] = m
	return m

class_name GalataDecor
extends Node3D
## Facade depth for the photo-fronted rows of Karakoy - Galata: timber cumba bay windows on corbels with tiled caps, iron
## balconies with louvred shutters, a stone string course above the shopfronts and downpipes at the party walls.
## The photo rows (PhotoFronts) are flat pictures; these are real geometry (assets_src/world/kit_istanbul_ext/build_ext.py)
## placed per house with seeded variation (kind, floor, side, tint), so a street always looks the same.
## One MultiMesh per kind and 140 m cell, one shared shader (vertex colour paint, instance colour wear, night windows).

const DIR: String = "res://assets/world/kits/istanbul/ext/"
const SHADER: Shader = preload("res://world/istanbul_galata/galata_decor.gdshader")
const LAYOUT: String = "res://assets/world/istanbul_galata/istanbul_galata_layout.json"
const CELL_M: float = 140.0
const RANGE_HIGH_M: float = 80.0  ## 95 (round 1): High night draw budget; past 80 m the photo relief carries it
const RANGE_LOW_M: float = 60.0
const GROUND_FLOOR_M: float = 4.2  ## top of the shopfront: where the first upper floor starts
const FLOOR_M: float = 3.2
const CUMBA_KINDS: PackedStringArray = ["ist_cumba_a", "ist_cumba_b", "ist_cumba_c"]
const CUMBA_W: Dictionary = {"ist_cumba_a": 2.6, "ist_cumba_b": 3.3, "ist_cumba_c": 1.9}
const BALCONY_KINDS: PackedStringArray = ["ist_balcony_a", "ist_balcony_b"]
const BALCONY_W: Dictionary = {"ist_balcony_a": 2.2, "ist_balcony_b": 3.0}
const GALATA_ROW: String = "galata_row"  ## pictures of build_galata_rows.py: bay, balcony and lantern are in the picture and its relief
const NIGHT_GLOW: Dictionary = {"day": 0.0, "sunset": 0.45, "night": 1.0}

var placed: Dictionary = {}  ## kind -> instance count (tests, metrics)
var _cells: Dictionary = {}  ## Vector2i -> {kind -> Array[Transform3D] (world), kind -> Array[Color]}
var _mat: ShaderMaterial = null
var trim: GalataTrim = null  ## window surrounds, balconies, awnings, cornices (galata_trim.gd)


## rows: the PhotoFronts of the track, after its setup(): its shop list gives every house (street face at z 0 facing -Z).
func setup(track: Track, rows: Node, time_of_day_id: String, low_preset: bool) -> void:
	var shops: Array = rows.get("_shop_info") if rows != null else []
	if shops == null or shops.is_empty() or "--no-galata-decor" in OS.get_cmdline_user_args():
		return
	var heights: Array = _building_heights()
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("night", float(NIGHT_GLOW.get(time_of_day_id, 0.0)))
	trim = GalataTrim.new()
	trim.name = "Trim"
	add_child(trim)
	trim.setup(float(NIGHT_GLOW.get(time_of_day_id, 0.0)), low_preset)
	for i: int in shops.size():
		var shop: Dictionary = shops[i]
		_dress_house(track, shop, heights, low_preset, trim.add_house(shop))
	trim.add_passages()
	trim.build()
	_build(low_preset)


static func _building_heights() -> Array:
	var out: Array = []
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT))
	for v: Variant in layout["instances"]:
		var d: Dictionary = v
		if String(d["kind"]) == "building":
			var p: Array = d["position"]
			out.append({"at": Vector2(float(p[0]), float(p[2])), "h": float(d["height_m"]), "r": float(d["width_m"]) * 0.5 + 6.0})
	return out


static func _height_at(at: Vector3, heights: Array) -> float:
	var best: float = 0.0
	var best_d: float = INF
	var p := Vector2(at.x, at.z)
	for b: Dictionary in heights:
		var d: float = p.distance_to(b["at"])
		if d < float(b["r"]) and d < best_d:
			best_d = d
			best = float(b["h"])
	return best


func _dress_house(track: Track, shop: Dictionary, heights: Array, low_preset: bool, trimmed: bool) -> void:
	var xf: Transform3D = shop["xf"]
	var w: float = float(shop["w"])
	if w < 3.6:
		return
	var h: float = _height_at(xf.origin, heights)
	if h < GROUND_FLOOR_M + FLOOR_M:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(roundi(xf.origin.x * 4.0), roundi(xf.origin.y * 4.0), roundi(xf.origin.z * 4.0))) + 77
	var floors: int = clampi(int((h - GROUND_FLOOR_M - 0.8) / FLOOR_M), 1, 4)
	var tint: float = rng.randf_range(0.78, 1.05)
	var colour := Color(tint, tint * rng.randf_range(0.94, 1.0), tint * rng.randf_range(0.88, 1.0), 1.0)
	var face := xf.basis * Basis(Vector3.UP, PI)  # asset +Z (out of the wall) -> house -Z (the street)
	var used_floor: int = -1
	# a trimmed house has its windows modelled: a bay pasted over them would cut through; a Galata row house has its own relief bay
	if not trimmed and rng.randf() < 0.42 and w >= 4.6 and not String(shop.get("atlas", "")).begins_with(GALATA_ROW):
		var kind: String = CUMBA_KINDS[rng.randi() % CUMBA_KINDS.size()]
		if w < float(CUMBA_W[kind]) + 1.2:
			kind = "ist_cumba_c"
		used_floor = 1 + rng.randi() % maxi(floors - 1, 1) if floors > 1 else 0
		var x: float = rng.randf_range(-1.0, 1.0) * maxf(w * 0.5 - float(CUMBA_W[kind]) * 0.5 - 0.4, 0.0) * 0.6
		_put(kind, xf, face, Vector3(x, GROUND_FLOOR_M + float(used_floor) * FLOOR_M + 0.55, -0.01), Vector3.ONE, colour)
	# no balconies: the photo rows are flat pictures, window positions are unknown, a slab pasted over a photo window floats (seen in the facade frame)
	if low_preset:
		return
	# no string course: the photo shopfronts carry their own stone band (a 3D one doubled it, seen in the facade frame)
	if rng.randf() < 0.55:
		var side: float = 1.0 if rng.randf() < 0.5 else -1.0
		_put("ist_downpipe_1m", xf, face, Vector3(side * (w * 0.5 - 0.12), 0.0, -0.03), Vector3(1.0, h - 0.8, 1.0), colour)


func _put(kind: String, xf: Transform3D, face: Basis, local: Vector3, scale: Vector3, colour: Color) -> void:
	var at: Vector3 = xf * local
	var cell := Vector2i(floori(at.x / CELL_M), floori(at.z / CELL_M))
	if not _cells.has(cell):
		_cells[cell] = {}
	var by: Dictionary = _cells[cell]
	if not by.has(kind):
		by[kind] = []
	(by[kind] as Array).append([Transform3D(face * Basis.from_scale(scale), at), colour])
	placed[kind] = int(placed.get(kind, 0)) + 1


func _build(low_preset: bool) -> void:
	var meshes: Dictionary = {}
	for cell: Vector2i in _cells:
		var by: Dictionary = _cells[cell]
		var centre := Vector3((float(cell.x) + 0.5) * CELL_M, 0.0, (float(cell.y) + 0.5) * CELL_M)
		for kind: String in by:
			if not meshes.has(kind):
				meshes[kind] = _mesh_of(DIR + kind + ".glb")
			var mesh: Mesh = meshes[kind]
			if mesh == null:
				continue
			var items: Array = by[kind]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = mesh
			mm.instance_count = items.size()
			var ymax: float = 0.0
			for j: int in items.size():
				var xf: Transform3D = items[j][0]
				ymax = maxf(ymax, xf.origin.y)
				xf.origin -= centre
				mm.set_instance_transform(j, xf)
				mm.set_instance_color(j, items[j][1])
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "Decor_%s_%d_%d" % [kind, cell.x, cell.y]
			mmi.multimesh = mm
			mmi.material_override = _mat
			mmi.position = centre
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.custom_aabb = AABB(Vector3(-CELL_M, -2.0, -CELL_M), Vector3(2.0 * CELL_M, 50.0, 2.0 * CELL_M))
			mmi.visibility_range_end = RANGE_LOW_M if low_preset else RANGE_HIGH_M
			mmi.visibility_range_end_margin = 12.0
			mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			add_child(mmi)


static func _mesh_of(path: String) -> Mesh:
	if not ResourceLoader.exists(path):
		return null
	var inst: Node = (load(path) as PackedScene).instantiate()
	var found: Array[Node] = inst.find_children("*", "MeshInstance3D", true, false)
	var mesh: Mesh = (found[0] as MeshInstance3D).mesh if not found.is_empty() else null
	inst.free()
	return mesh

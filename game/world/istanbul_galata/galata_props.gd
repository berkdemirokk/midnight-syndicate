class_name GalataProps
extends Node3D
## Street dressing of the Karakoy - Galata climb (assets/world/props_real/galata/, built by
## assets_src/world/props_real/galata/build_galata_props.py): period wall lanterns with warm glass beside the doors (their
## glass glows at sunset and night only), climbing ivy and bougainvillea cards beside the lanterns and up the taller party
## walls, fabric awnings over the shopfronts, and chevron race barriers along both kerbs of the climb. Houses come from the
## photo-row shop list and heights as GalataDecor, seeded per house; one MultiMesh per kind and 140 m cell with a visibility
## range. Low keeps lanterns, barriers and the wall bougainvillea (one MultiMesh per cell: the concept's blossom on the
## fronts near the camera for about two draws); High adds the awnings and the ivy cards at the doors.

const DIR: String = "res://assets/world/props_real/galata/"
const CENTRE_PATH: String = "res://assets/world/istanbul_galata/istanbul_galata_centerline.json"
const CELL_M: float = 140.0
const RANGE_HIGH_M: float = 80.0  ## 95 (round 1): High night draw budget; past 80 m the photo relief carries it
const RANGE_LOW_M: float = 60.0
const GROUND_FLOOR_M: float = 4.2
const FLOOR_M: float = 3.2
const AWNING_W_M: float = 2.0  ## the asset is 2.0 m wide
const VINE_SCALE: float = 1.6
const BARRIER_EVERY_SAMPLES: int = 12  ## centreline samples are 2 m apart: a barrier every 24 m
const BARRIER_KERB_M: float = 7.0  ## kerbs are 7 m from the centre line
const BARRIER_CLEAR_M: float = 0.5  ## the road-facing face of a barrier stands at least this far outside the kerb
const BLOSSOM: String = "blossom_wall"  ## kind: Greenery's judas photo card flattened onto the front
const BLOSSOM_SCALE: Vector3 = Vector3(0.75, 0.9, 0.08)  ## of the 5.5 m card: about 4 m wide, 5 m high, 0.4 m deep
const BLOSSOM_OUT_M: float = 0.3  ## in front of the street face, clear of the window trim
## The blossom card's own material copy: judas has no night picture (black glow) and keeps 15 % of its albedo at night,
## so the wall bougainvillea read as a black blob beside the lit shops. Here the day photo is its own glow, dim, as if
## lit by the shop and lantern below (concept 02_Galata); day and dusk are unchanged (the shader fades it in at night).
const BLOSSOM_TINT: Color = Color(0.9, 0.96, 0.92)  ## Greenery's judas day tint, one step off: its own cached copy
const BLOSSOM_NIGHT_GLOW: float = 0.42
const BLOSSOM_NIGHT_DIM: float = 0.6
const LANTERN_GLOW: Dictionary = {"day": 0.0, "sunset": 0.35, "night": 1.0}  ## share of the asset's glass emission

var placed: Dictionary = {}  ## kind -> instance count (tests, metrics)
var barrier_offset_m: float = 0.0  ## centre line to barrier origin, measured from the barrier GLB bounds (set by _place_barriers)
var _cells: Dictionary = {}  ## Vector2i -> {kind -> Array[Transform3D]} (world)
var _boxes: Dictionary = {}  ## Vector2i -> Array[Transform3D] (world): barrier collision box centres
var _box_size: Vector3 = Vector3.ZERO


## rows: the PhotoFronts of the track (its _shop_info lists every house at z 0 facing -Z).
func setup(rows: Node, time_of_day_id: String, low_preset: bool) -> void:
	var shops: Array = rows.get("_shop_info") if rows != null else []
	if shops == null or shops.is_empty():
		return
	var heights: Array = GalataDecor._building_heights()
	for shop: Dictionary in shops:
		_dress_house(shop, heights, low_preset)
	_place_barriers()
	_build(low_preset, time_of_day_id)


func _dress_house(shop: Dictionary, heights: Array, low_preset: bool) -> void:
	var xf: Transform3D = shop["xf"]
	var w: float = float(shop["w"])
	if w < 3.6:
		return
	var h: float = GalataDecor._height_at(xf.origin, heights)
	if h < GROUND_FLOOR_M + FLOOR_M:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(roundi(xf.origin.x * 4.0), roundi(xf.origin.y * 4.0), roundi(xf.origin.z * 4.0))) + 311
	var face := xf.basis * Basis(Vector3.UP, PI)  # asset +Z (out of the wall) -> house -Z (the street)
	var painted: Array = _painted_lamp(shop)
	if not painted.is_empty():  # a Galata row house: the 3D lantern hangs over the one in its picture (x mirrored: +X of xf is the viewer's left)
		_put("galata_lantern_wall", xf, face, Vector3(-(float(painted[0]) - 0.5) * w, (1.0 - float(painted[1])) * float(shop.get("h", h)), 0.0), Vector3.ONE)
	if rng.randf() < 0.8 and painted.is_empty():  # lantern by the door, 2.9 m up (0.5 left the near street dark between the lamps; concept 02_Galata)
		var lx: float = rng.randf_range(-1.0, 1.0) * (w * 0.5 - 0.6)
		_put("galata_lantern_wall", xf, face, Vector3(lx, 2.9, 0.0), Vector3.ONE)
		if not low_preset:  # ivy at the door, either side of the lantern, so the lamp light lands on the leaves
			var side: float = 1.0 if lx < 0.0 else -1.0
			for y: float in [1.4, 2.4]:
				_put("galata_vine_card", xf, face, Vector3(lx + side * 0.9, y, 0.0), Vector3.ONE * VINE_SCALE)
	if rng.randf() < 0.35 and painted.is_empty():  # awning over the shopfront (Low leaves the kind out in _build); a Galata row house has its own
		var s: float = clampf(w, 3.0, 4.6) / AWNING_W_M
		_put("galata_awning", xf, face, Vector3(0.0, 0.4, 0.0), Vector3(s, 1.0, 1.0))
	if h >= 9.0 and rng.randf() < 0.4:  # bougainvillea up the front from a pavement trunk, over the shop band (concept 02_Galata)
		# the blossom photo card pressed flat to the wall: the separate leaf cards read as confetti in daylight
		var x: float = rng.randf_range(-1.0, 1.0) * (w * 0.5 - 1.2)
		var k: float = rng.randf_range(0.8, 1.0)
		_put(BLOSSOM, xf, face, Vector3(x, 0.0, -BLOSSOM_OUT_M), Vector3(BLOSSOM_SCALE.x * k, BLOSSOM_SCALE.y * k, BLOSSOM_SCALE.z))


## (u, v) of the lantern painted on a Galata row house (galata_relief.json "lamps", per house of the picture), or [].
static var _lamps: Dictionary = {}


static func _painted_lamp(shop: Dictionary) -> Array:
	var atlas: String = String(shop.get("atlas", ""))
	if not atlas.begins_with(GalataDecor.GALATA_ROW):
		return []
	if _lamps.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(GalataFronts.RELIEF))
		_lamps = parsed if parsed is Dictionary else {"": {}}
	var houses: Array = (_lamps.get(atlas, {}) as Dictionary).get("lamps", [])
	var i: int = int(shop.get("house", -1))
	return houses[i] if i >= 0 and i < houses.size() else []


## Chevron barriers on both kerbs: the board faces the road, the long side follows the centre line tangent.
func _place_barriers() -> void:
	var mesh: Mesh = GalataDecor._mesh_of(DIR + "galata_barrier_chevron.glb")
	if mesh == null:
		return
	var bounds: AABB = mesh.get_aabb()
	# local +Z is the board face (toward the road): the origin sits the face's own depth further out than kerb + clearance
	barrier_offset_m = BARRIER_KERB_M + BARRIER_CLEAR_M + bounds.end.z
	_box_size = bounds.size
	var centre: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CENTRE_PATH))
	var samples: Array = centre["samples"]
	for i: int in range(0, samples.size(), BARRIER_EVERY_SAMPLES):
		var s: Dictionary = samples[i]
		var p: Array = s["pos"]
		var t: Array = s["tangent"]
		var r: Array = s["right"]
		var tangent := Vector3(float(t[0]), 0.0, float(t[2])).normalized()
		var right := Vector3(float(r[0]), 0.0, float(r[2])).normalized()
		for side: float in [-1.0, 1.0]:
			var at := Vector3(float(p[0]), float(p[1]), float(p[2])) + right * side * barrier_offset_m
			var z: Vector3 = -right * side  # local +Z is the board face: toward the road centre
			var y: Vector3 = z.cross(tangent)
			var basis := Basis(tangent, y, z)
			_put_world("galata_barrier_chevron", Transform3D(basis, at))
			var box_at: Vector3 = at + basis * bounds.get_center()
			var cell := Vector2i(floori(box_at.x / CELL_M), floori(box_at.z / CELL_M))
			if not _boxes.has(cell):
				_boxes[cell] = []
			(_boxes[cell] as Array).append(Transform3D(basis, box_at))


func _put(kind: String, xf: Transform3D, face: Basis, local: Vector3, scale: Vector3) -> void:
	_put_world(kind, Transform3D(face * Basis.from_scale(scale), xf * local))


func _put_world(kind: String, world: Transform3D) -> void:
	var at: Vector3 = world.origin
	var cell := Vector2i(floori(at.x / CELL_M), floori(at.z / CELL_M))
	if not _cells.has(cell):
		_cells[cell] = {}
	var by: Dictionary = _cells[cell]
	if not by.has(kind):
		by[kind] = []
	(by[kind] as Array).append(world)
	placed[kind] = int(placed.get(kind, 0)) + 1


## The lantern glass glows only at sunset and night: the mesh copy carries the glass material with the emission scaled
## (day: off). Shared by every lantern instance of the track.
static func _lantern_mesh(glow: float) -> Mesh:
	var base: Mesh = GalataDecor._mesh_of(DIR + "galata_lantern_wall.glb")
	if base == null or base.get_surface_count() < 2:
		return base
	var src := base.surface_get_material(1) as StandardMaterial3D
	if src == null:
		return base
	var m: ArrayMesh = (base as ArrayMesh).duplicate()
	var glass: StandardMaterial3D = src.duplicate()
	glass.emission_enabled = glow > 0.0
	glass.emission_energy_multiplier = glass.emission_energy_multiplier * glow
	m.surface_set_material(1, glass)
	return m


func _build(low_preset: bool, time_of_day_id: String) -> void:
	var meshes: Dictionary = {}
	for cell: Vector2i in _cells:
		var by: Dictionary = _cells[cell]
		var centre := Vector3((float(cell.x) + 0.5) * CELL_M, 0.0, (float(cell.y) + 0.5) * CELL_M)
		for kind: String in by:
			if low_preset and kind == "galata_awning":  # the door ivy is not placed on Low at all
				continue
			if not meshes.has(kind):
				if kind == BLOSSOM:
					meshes[kind] = Greenery._photo_mesh("judas")
				else:
					meshes[kind] = _lantern_mesh(float(LANTERN_GLOW.get(time_of_day_id, 0.0))) if kind == "galata_lantern_wall" else GalataDecor._mesh_of(DIR + kind + ".glb")
			var mesh: Mesh = meshes[kind]
			if mesh == null:
				continue
			var items: Array = by[kind]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = kind == BLOSSOM  # tree_photo reads the atlas half from INSTANCE_CUSTOM (judas: one tree, 0)
			mm.mesh = mesh
			mm.instance_count = items.size()
			for j: int in items.size():
				var xf: Transform3D = items[j]
				xf.origin -= centre
				mm.set_instance_transform(j, xf)
				if mm.use_custom_data:
					mm.set_instance_custom_data(j, Color(0.0, 0.0, 0.0, 0.0))
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "Props_%s_%d_%d" % [kind, cell.x, cell.y]
			mmi.multimesh = mm
			if kind == BLOSSOM:
				mmi.material_override = _blossom_material()
			mmi.position = centre
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.custom_aabb = AABB(Vector3(-CELL_M, -2.0, -CELL_M), Vector3(2.0 * CELL_M, 50.0, 2.0 * CELL_M))
			mmi.visibility_range_end = RANGE_LOW_M if low_preset else RANGE_HIGH_M
			mmi.visibility_range_end_margin = 12.0
			mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			add_child(mmi)
	_build_colliders()


## One StaticBody3D per cell with a box per barrier (default world layer, which the car body mask includes): no draws.
func _build_colliders() -> void:
	for cell: Vector2i in _boxes:
		var centre := Vector3((float(cell.x) + 0.5) * CELL_M, 0.0, (float(cell.y) + 0.5) * CELL_M)
		var body := StaticBody3D.new()
		body.name = "BarrierColliders_%d_%d" % [cell.x, cell.y]
		body.position = centre
		for xf: Transform3D in _boxes[cell]:
			var shape := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = _box_size
			shape.shape = box
			var local := xf
			local.origin -= centre
			shape.transform = local
			body.add_child(shape)
		add_child(body)


static func _blossom_material() -> ShaderMaterial:
	var m: ShaderMaterial = Greenery.tinted_photo_material("judas", BLOSSOM_TINT)
	m.set_shader_parameter("night_tex", m.get_shader_parameter("albedo_tex"))
	m.set_shader_parameter("night_glow", BLOSSOM_NIGHT_GLOW)
	m.set_shader_parameter("night_dim", BLOSSOM_NIGHT_DIM)
	m.set_shader_parameter("night_deep", 1.0)
	return m

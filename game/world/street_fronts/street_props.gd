class_name StreetProps
extends Node3D
## Street life in front of the photo rows (PhotoFronts) on every track: cafe tables outside some shops, planters by
## the doors, and kerb-side bins, hydrants, utility boxes, crates and bags. The props are CC0 Poly Haven models
## (game/assets/world/props_cc0/, processed by assets_src/third_party/process_polyhaven_props.py; ASSET_MANIFEST.json).
## Placement is seeded per shop, so a street always looks the same, and every prop keeps clear of the race corridor.
## Drawn as MultiMeshes in CELL_M cells out to LOD1_END_M (the meshes carry Godot's automatic LODs), nothing beyond.

const DIR: String = "res://assets/world/props_cc0/"
const KERB_M: float = 7.0  ## the kerbs are 7 m from the centre line (StreetFronts)
const KERB_PROP_GAP_M: float = 0.4  ## a kerb prop is about 0.8 m wide
const CLEAR_M: float = 7.6  ## props stay this far from the centre line
const CELL_M: float = 60.0
const LOD0_END_M: float = 45.0
const LOD1_END_M: float = 80.0  ## measured: 120 m cost Neon Wharf night +63 draws and 468k primitives
const FADE_M: float = 6.0
const TREE_MIN_PAVEMENT_M: float = 1.6
const TREE_GAP_M: float = 24.0  ## one plane per this much of shop row (15 m read as a wall of crowns over the best facades, round 2 2026-12-11; a seeded 0.3 share left a single tree)
const TREE_SETBACK_M: float = 1.4  ## trunk this far out from the shop front: toward the party wall, so a crown hides less of the facade down the street
const TREE_START_CLEAR_M: float = 60.0  ## no plane this far past the start line: the grid and the first straight show the shop fronts
const TREE_SQUARE_M: Vector2 = Vector2(380.0, 445.0)  ## m past the start: the open Ortakoy square before the mosque, no planes (the GO + 10 s chase view looks down it at its cafe fronts)
const TREE_SIGN_CLEAR_M: float = 3.2  ## trunk this far from a hanging shop sign (crown about 2.8 m each way): one stood in the crown beside the first start
const TREE_TRUNK_CLEAR_M: float = 1.3  ## trunk this far behind the kerb; the crown may lean over the gutter above car height
## Pavement planes: the photo plane (Greenery "plane" atlas) on a high-crown card, _street_tree_mesh: the trunk part of the
## photo is drawn TREE_TRUNK_M tall and the crown TREE_CROWN_M above it, so the leaves start over the shop fronts at the
## first-floor sill (as pruned street planes do) instead of at head height. Per atlas tree: the width scale of the 11.5 m
## card that gives a crown about 2.8 m each way.
const TREE_SPECIES: String = "plane"  ## was "judas": the blossom cards read as pink toy trees on the GPU frames (2026-12-10)
const TREE_WIDTH_SCALE: Array[float] = [0.66, 0.53]  ## 0.62/0.5 read as a poplar on the high-crown card, 0.78/0.62 hid the upper floors again
const TREE_HEIGHT_SCALE: Vector2 = Vector2(0.92, 1.08)  ## on the whole card: crown base 4.0 to 4.6 m, top 8.8 to 10.3 m
const TREE_TRUNK_M: float = 4.3
const TREE_CROWN_M: float = 5.2
const TREE_SPLIT: float = 0.17  ## share of the photo height under the crown (atlas trees: leaves from 15 and 22 %)
const TREE_ROOT_V: float = 0.955  ## photo v where the trunk starts: below it the root flare, stretched 4 m tall it read as a baobab foot
const TREE_TONES: Array[Color] = [Color(0.68, 0.6, 0.6), Color(0.6, 0.58, 0.5)]  ## day tint per tree, alternating: Greenery.PLANE_TINT_BOGAZ and a drier olive
const TREE_END_M: float = 260.0
const TREE_CELL_M: float = 120.0
## Bogaz cafe terrace ("terrace" flavour): modules baked here from the low-poly Bogaz kit, one vertex-coloured surface
## each, so a cell of terraces is one draw. They have no LODs, so they end nearer than the CC0 props.
const KIT: String = "res://assets/world/props_real/bogaz/"
const TERRACE_END_M: float = 40.0
const TERRACE_MIN_W_M: float = 5.2  ## a module is 5.1 m wide
const TERRACE_KERB_Z_M: float = 2.95  ## flower box and lantern line, from the shop front (the Bogaz pavement is 3.8 m)
const LANTERN_X_M: float = 0.9
const SHADE_STRENGTH: float = 0.5
const PARASOL_R_M: float = 1.1
const PARASOL_H_M: float = 2.25  ## canopy rim: the chase camera sees the shop windows under it
const PARASOL_CANVAS: Array[Color] = [Color(0.45, 0.07, 0.07), Color(0.8, 0.74, 0.62)]  ## terrace_a burgundy, terrace_b cream
const GLOW_GAIN: float = 1.6  ## on the cafe light pool texture: at 1.0 the lantern pool did not read from the race camera
## Kit colours as baked (material name -> factor): the pale stone box read as a white block and the shrub as mint
## green in the sun and under the lamps (GPU frames 2026-12-11).
## M_Lamp: the terrace lantern glass (1, 0.62, 0.25) read as a white blob by day; dimmed to amber, the night halo is additive on top.
## M_Leaf: 0.5 left the shrub near black and the boxes read as empty crates, 0.85 and 0.6 were lime toy blobs in the sun (2026-12-11).
const KIT_TINT: Dictionary = {"M_Lamp": Color(0.55, 0.55, 0.6), "M_Stone": Color(0.4, 0.4, 0.42), "M_Leaf": Color(0.4, 0.4, 0.33), "M_Bloom": Color(0.8, 0.62, 0.68), "M_Bloom_White": Color(0.72, 0.72, 0.68)}
## Per track flavour (each kind costs a draw per surface per cell: kept to the props that read at speed): share of shops
## with tables outside, planters, and the kerb-side props that fit the district (a waterfront promenade gets benches and
## potted plants, the Galata market crates, a corporate plaza utility boxes and a bench, never more than one per shop).
const FLAVOUR: Dictionary = {
	"istanbul_bogaz": {"trees": true, "terrace": true, "cafe": 0.8, "planter": 0.2, "kerb": ["trash_can", "fire_hydrant", "potted_plant", "wooden_bench"]},
	"istanbul_galata": {"cafe": 0.3, "planter": 0.3, "kerb": ["trash_can", "wooden_crate", "wooden_bench", "fire_hydrant", "potted_plant"]},
	"istanbul_maslak": {"cafe": 0.12, "planter": 0.55, "behind_kerb": true, "kerb": ["trash_can", "utility_box_b", "plastic_crate", "wooden_bench"]},  # the Maslak kerb lines swing wider than the generic 7 m
	"city_01": {"cafe": 0.25, "planter": 0.25, "kerb": ["trash_can", "wooden_crate", "utility_box", "fire_hydrant"]},
}

var placed: Dictionary = {}  ## prop name -> instance count (tests, metrics)
var trees: Array[Transform3D] = []  ## plane tree photo cards on the Bogaz pavements
var signs: Array[Vector3] = []  ## where the blade signs of the fronts hang, at street height
var _tree_variant: PackedInt32Array = PackedInt32Array()  ## atlas tree (0 or 1) of each entry in trees
var _cells: Dictionary = {}  ## Vector2i cell -> {prop name -> Array[Transform3D]}
static var _shipped: Dictionary = {}  ## prop -> the glb exists (checked once, not per placement)
var pause: Callable = Callable()  ## spread load: a coroutine `() -> bool` that gives the frame back once the slice is used up (true: the node left the tree); PhotoFronts sets it
var _custom: Dictionary = {}  ## prop name -> Mesh built here instead of loaded from DIR (terrace modules, their glow and shade)


## shops: Array of {"xf": Transform3D (house space: street face at z 0 facing -Z), "w": width in metres}.
func setup(track: Track, shops: Array, low_preset: bool = false) -> void:  # a coroutine when `pause` is set: `await props.setup(...)`
	var flavour: Dictionary = {}
	for key: String in FLAVOUR:
		if track.scene_file_path.contains(key):
			flavour = FLAVOUR[key]
	if flavour.is_empty() or shops.is_empty() or "--no-street-props" in OS.get_cmdline_user_args():  # A/B cost runs
		return
	var tod: String = tod_of(self)
	if flavour.get("terrace", false):
		_bake_terraces(tod)
	var rng := RandomNumberGenerator.new()
	var terrace_rng := RandomNumberGenerator.new()
	for shop: Dictionary in shops:
		if float(shop.get("blade", 0.0)) != 0.0:
			signs.append((shop["xf"] as Transform3D) * Vector3(float(shop["blade"]) * float(shop["w"]) / 2.0, 0.0, -Storefront.BLADE_OFF - Storefront.BLADE_M / 2.0))
	for i: int in shops.size():
		if pause.is_valid() and await pause.call():
			return
		var shop: Dictionary = shops[i]
		var xf: Transform3D = shop["xf"]
		var w: float = float(shop["w"])
		rng.seed = hash(Vector3i(roundi(xf.origin.x * 4.0), roundi(xf.origin.y * 4.0), roundi(xf.origin.z * 4.0)))
		var lat: float = absf(track.get_lateral_offset(xf.origin))
		var pavement: float = lat - KERB_M
		if pavement < 1.2:
			continue
		var r: float = rng.randf()
		if pavement >= 3.0 and r < float(flavour["cafe"]) and w >= TERRACE_MIN_W_M and _custom.has("terrace_a"):
			# Keep each pair, lantern and light together, inside the original terrace footprint.
			terrace_rng.seed = hash(rng.seed)
			var width := terrace_rng.randf_range(0.86, 1.0)
			var size := Vector3(width, terrace_rng.randf_range(0.95, 1.08), lerpf(width, 1.0, 0.5))
			var slack := TERRACE_MIN_W_M * (1.0 - width) * 0.5
			var shift := Vector3(terrace_rng.randf_range(-slack, slack), 0.0, 0.0)
			_put(track, "terrace_a" if rng.randf() < 0.5 else "terrace_b", xf, shift, 0.0, size)
			_put(track, "terrace_glow", xf, shift, 0.0, size)  # night only
			_put(track, "shade", xf, shift + Vector3(0.0, 0.03, -1.3 * size.z), 0.0, Vector3(TERRACE_MIN_W_M * width, 1.0, 3.0 * size.z))  # day only
		elif pavement >= 3.0 and r < float(flavour["cafe"]) and w >= 3.5:
			var n: int = 1 if w < 6.0 else 2
			for k: int in n:
				var x: float = lerpf(-w * 0.3, w * 0.3, (float(k) + 0.5) / float(n)) + rng.randf_range(-0.3, 0.3)
				_put(track, "cafe_set", xf, Vector3(x, 0.0, -1.5), rng.randf_range(-0.3, 0.3))
		elif r < float(flavour["cafe"]) + float(flavour["planter"]):
			# Bogaz: the kit's stone box with a shrub; the CC0 planter boxes are empty wooden crates
			var kind: String = "flower_box" if _custom.has("flower_box") else ("planter_box" if rng.randf() < 0.6 else "planter_box_b")
			for s: float in [1.0, -1.0]:
				_put(track, kind, xf, Vector3(s * (w / 2.0 - 0.8), 0.0, -0.45), 0.0 if _custom.has(kind) else PI / 2.0)
		if w >= 3.5:
			_put(track, "spill", xf, Vector3(0.0, 0.03, -pavement * 0.5), 0.0, Vector3(w + 1.0, 1.0, pavement))  # night only
		if flavour.get("trees", false) and pavement >= TREE_MIN_PAVEMENT_M:
			# on the party-wall line between two houses, so the crown frames the shops instead of hiding a door
			var first: float = 1.0 if rng.randf() < 0.5 else -1.0
			for edge: float in [first, -first]:  # on a bend one end of the straight house front is too near the kerb, the other is not
				# trunk near the kerb: the crown fills the pavement. 0.25 m slack: a house row is straight and the kerb bends, so
				# with 0.05 m the clearance test below refused every tree outside the dead-straight stretches
				var tat: Vector3 = xf * Vector3(edge * w / 2.0, 0.0, -minf(TREE_SETBACK_M, pavement - TREE_TRUNK_CLEAR_M - 0.25))
				var past_start: float = fposmod(track.get_progress(tat) - track.finish_offset_m, track.length)
				if absf(track.get_lateral_offset(tat)) >= KERB_M + TREE_TRUNK_CLEAR_M and past_start > TREE_START_CLEAR_M and (past_start < TREE_SQUARE_M.x or past_start > TREE_SQUARE_M.y) and _tree_gap_ok(tat):
					var variant: int = rng.randi() % 2
					var wide: float = TREE_WIDTH_SCALE[variant] * rng.randf_range(0.92, 1.08)
					trees.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(wide, rng.randf_range(TREE_HEIGHT_SCALE.x, TREE_HEIGHT_SCALE.y), wide)), tat))
					_tree_variant.append(variant)
					_put(track, "shade", Transform3D(Basis(), tat), Vector3(0.0, 0.03, 0.0), 0.0, Vector3.ONE * 10.0 * wide)
					break
		if rng.randf() < 0.35:  # kerb side: one district prop, its back to the road
			var kerb: Array = flavour["kerb"]
			var kname: String = kerb[rng.randi() % kerb.size()]
			var klocal := Vector3(rng.randf_range(-w * 0.35, w * 0.35), 0.0, -(pavement - 0.55))
			if not flavour.get("behind_kerb", false) or _behind_kerb(track, xf * klocal):
				_put(track, kname, xf, klocal, rng.randf_range(-0.2, 0.2))
	await _build(low_preset)
	await _build_trees(low_preset)


## True when p stands outside the real kerb line of its side (get_kerb_span) with room for the prop's own half width.
static func _behind_kerb(track: Track, p: Vector3) -> bool:
	var lat: float = track.get_lateral_offset(p)
	var span: Vector2 = track.get_kerb_span(track.get_progress(p))
	return lat <= span.x - KERB_PROP_GAP_M or lat >= span.y + KERB_PROP_GAP_M


## An even row: no plane nearer than TREE_GAP_M to one already standing.
func _tree_gap_ok(at: Vector3) -> bool:
	if signs.any(func(p: Vector3) -> bool: return Vector2(p.x - at.x, p.z - at.z).length() < TREE_SIGN_CLEAR_M):
		return false
	for t: Transform3D in trees:
		if t.origin.distance_to(at) < TREE_GAP_M:
			return false
	return true


func _put(track: Track, prop: String, xf: Transform3D, local: Vector3, yaw: float, size: Vector3 = Vector3.ONE) -> void:
	if not _custom.has(prop):
		if not _shipped.has(prop):
			_shipped[prop] = ResourceLoader.exists(DIR + prop + ".glb")
		if not _shipped[prop]:
			return
	var at: Vector3 = xf * local
	if absf(track.get_lateral_offset(at)) < CLEAR_M:
		return
	var basis := Basis(Vector3.UP, atan2(-xf.basis.z.x, -xf.basis.z.z) + yaw) * Basis.from_scale(size)
	var cell := Vector2i(floori(at.x / CELL_M), floori(at.z / CELL_M))
	if not _cells.has(cell):
		_cells[cell] = {}
	var by: Dictionary = _cells[cell]
	if not by.has(prop):
		by[prop] = []
	(by[prop] as Array).append(Transform3D(basis, at))
	placed[prop] = int(placed.get(prop, 0)) + 1


func _build(low_preset: bool) -> void:
	var meshes: Dictionary = {}
	for cell: Vector2i in _cells:
		if pause.is_valid() and await pause.call():
			return
		var by: Dictionary = _cells[cell]
		for prop: String in by:
			for lod: int in [0]:  # the GLB mesh carries its own automatic LODs (Godot import)
				var key: String = prop
				if not meshes.has(key):
					meshes[key] = _custom[key] if _custom.has(key) else _mesh_of(DIR + key + ".glb")
				var mesh: Mesh = meshes[key]
				if mesh == null:
					continue
				var xfs: Array = by[prop]
				# the node sits at the cell centre: visibility ranges are measured to the node, and one node at the world
				# origin hid every prop of a track far from it (Bogaz)
				var centre := Vector3((float(cell.x) + 0.5) * CELL_M, (xfs[0] as Transform3D).origin.y, (float(cell.y) + 0.5) * CELL_M)
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.mesh = mesh
				mm.instance_count = xfs.size()
				for j: int in xfs.size():
					mm.set_instance_transform(j, (xfs[j] as Transform3D).translated(-centre))
				var mmi := MultiMeshInstance3D.new()
				mmi.name = "%s_%d_%d" % [key, cell.x, cell.y]
				mmi.multimesh = mm
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # shadow casters doubled the draws; small props read fine unshadowed
				mmi.visibility_range_begin = 0.0 if (lod == 0 or low_preset) else LOD0_END_M
				mmi.visibility_range_begin_margin = 0.0 if (lod == 0 or low_preset) else FADE_M
				mmi.visibility_range_end = (TERRACE_END_M if _custom.has(key) else LOD1_END_M) + CELL_M * 0.71  # plus the half diagonal of the cell
				mmi.visibility_range_end_margin = FADE_M
				mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
				add_child(mmi)
				mmi.position = centre


func _build_trees(low_preset: bool) -> void:
	if trees.is_empty():
		return
	var by_cell: Dictionary = {}  # Vector3i (cell x, cell z, tone) -> indices into trees
	for i: int in trees.size():
		var c := Vector3i(floori(trees[i].origin.x / TREE_CELL_M), floori(trees[i].origin.z / TREE_CELL_M), i % TREE_TONES.size())
		if not by_cell.has(c):
			by_cell[c] = []
		(by_cell[c] as Array).append(i)
	var card: Mesh = _street_tree_mesh()
	for c: Vector3i in by_cell:
		if pause.is_valid() and await pause.call():
			return
		var group: Array = by_cell[c]  # indices into trees
		var centre := Vector3((float(c.x) + 0.5) * TREE_CELL_M, trees[int(group[0])].origin.y, (float(c.y) + 0.5) * TREE_CELL_M)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = card
		mm.instance_count = group.size()
		for i: int in group.size():
			mm.set_instance_transform(i, trees[int(group[i])].translated(-centre))
			mm.set_instance_custom_data(i, Color(0.5 * float(_tree_variant[int(group[i])]), 0.0, 0.0, 0.0))  # atlas half, as Greenery
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Plane_%d_%d_%d" % [c.x, c.y, c.z]
		mmi.multimesh = mm
		mmi.material_override = Greenery.tinted_photo_material(TREE_SPECIES, TREE_TONES[c.z])
		mmi.visibility_range_end = TREE_END_M + TREE_CELL_M * 0.71
		mmi.visibility_range_end_margin = FADE_M
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if low_preset else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(mmi)
		mmi.position = centre


## Greenery's three crossed photo cards (60 degree steps), each in parts: the bottom TREE_SPLIT of the photo (trunk, from TREE_ROOT_V)
## stretched to TREE_TRUNK_M, the rest (crown) TREE_CROWN_M above it. Card width as Greenery's, so the width scale holds.
static func _street_tree_mesh() -> Mesh:
	var w: float = float(Greenery.PHOTO[TREE_SPECIES].h_m) * float(Greenery.PHOTO[TREE_SPECIES].w_ratio)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: int in 3:
		var b := Basis(Vector3.UP, float(k) * PI / 3.0)
		st.set_normal((b * Vector3(0.0, 0.3, 1.0)).normalized())  # tilted up: crowns read lit from above, as Greenery
		# trunk in one run of the bark photo (a second run that started 3 % lower in the photo cut every trunk in half), then the crown
		for part: Vector4 in [Vector4(0.0, TREE_TRUNK_M, TREE_ROOT_V, 1.0 - TREE_SPLIT), Vector4(TREE_TRUNK_M, TREE_TRUNK_M + TREE_CROWN_M, 1.0 - TREE_SPLIT, 0.0)]:
			for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				st.set_uv(Vector2(c.x, lerpf(part.z, part.w, c.y)))
				st.add_vertex(b * Vector3((c.x - 0.5) * w, lerpf(part.x, part.y, c.y), 0.0))
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, Greenery._photo_material(TREE_SPECIES))
	return mesh


static func _mesh_of(path: String) -> Mesh:
	if not ResourceLoader.exists(path):
		return null
	var root: Node = (load(path) as PackedScene).instantiate()
	var found: Array[Node] = root.find_children("*", "MeshInstance3D", true, false)
	var mesh: Mesh = (found[0] as MeshInstance3D).mesh if not found.is_empty() else null
	root.free()
	return mesh

## Time of day of the race above node (RaceScene.config), "day" without one (tests), as BogazWaterfront reads it.
static func tod_of(node: Node) -> String:
	var n: Node = node.get_parent()
	while n != null:
		var cfg: Variant = n.get("config")
		if cfg != null and cfg is Object and (cfg as Object).get("time_of_day") != null:
			return String((cfg as Object).get("time_of_day"))
		n = n.get_parent()
	return "day"


## Terrace modules in prop space (origin on the shop front line, +Z to the road): two bistro sets along the front, each
## under a parasol (the road's edge barrier hides everything lower from the race camera), and a lantern post at the kerb
## side; terrace_b adds a flower box. By day a soft shade patch lies under each terrace and each tree ("shade", the tree
## blob shader); after dark every terrace gets additive warm light ("terrace_glow"): a glow under each parasol and a
## halo at the lantern, and every shop front "spill", its window light on the paving.
func _bake_terraces(tod: String) -> void:
	var bistro: Mesh = _mesh_of(KIT + "bogaz_cafe_set.glb")
	var box: Mesh = _mesh_of(KIT + "bogaz_flower_box.glb")
	var lantern: Mesh = _mesh_of(KIT + "bogaz_lantern_post.glb")
	if bistro == null or box == null or lantern == null:
		return
	var along := Basis(Vector3.UP, PI * 0.5)  # the kit set runs along its Z: turned to stand along the shop front
	var sets: Array = [[bistro, Transform3D(along, Vector3(-1.5, 0.0, 1.05))], [bistro, Transform3D(along.rotated(Vector3.UP, 0.14), Vector3(1.5, 0.0, 1.15))],
		[lantern, Transform3D(Basis(), Vector3(LANTERN_X_M, 0.0, TERRACE_KERB_Z_M))]]
	_custom["terrace_a"] = _flat(sets + _parasol(-1.5, PARASOL_CANVAS[0]) + _parasol(1.5, PARASOL_CANVAS[0]))
	_custom["terrace_b"] = _flat(sets + _parasol(-1.5, PARASOL_CANVAS[1]) + _parasol(1.5, PARASOL_CANVAS[1]) + [[box, Transform3D(Basis(), Vector3(-1.4, 0.0, TERRACE_KERB_Z_M))]])
	_custom["flower_box"] = _flat([[box, Transform3D()]])
	if tod == "day":
		var shade := QuadMesh.new()
		shade.orientation = PlaneMesh.FACE_Y
		var sm := ShaderMaterial.new()
		sm.shader = Greenery.BLOB_SHADER
		sm.set_shader_parameter("strength", SHADE_STRENGTH)
		shade.material = sm
		_custom["shade"] = shade
	else:
		_custom["terrace_glow"] = _glow_mesh()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_color(Color.WHITE)
		_quad(st, Vector3.ZERO, Vector3(0.5, 0.0, 0.0), Vector3(0.0, 0.0, 0.5))
		_custom["spill"] = st.commit()
		(_custom["spill"] as ArrayMesh).surface_set_material(0, (_custom["terrace_glow"] as ArrayMesh).surface_get_material(0))


## Cafe parasol over the bistro set at x: a canvas cone on an iron pole, as [mesh, Transform3D] parts for _flat.
static func _parasol(x: float, canvas: Color) -> Array:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = PARASOL_R_M
	cone.height = 0.42
	cone.radial_segments = 8
	cone.rings = 0
	cone.material = StandardMaterial3D.new()
	(cone.material as StandardMaterial3D).albedo_color = canvas
	var pole := CylinderMesh.new()
	pole.top_radius = 0.025
	pole.bottom_radius = 0.025
	pole.height = PARASOL_H_M
	pole.radial_segments = 4
	pole.rings = 0
	pole.cap_top = false
	pole.cap_bottom = false
	pole.material = StandardMaterial3D.new()
	(pole.material as StandardMaterial3D).albedo_color = Color(0.05, 0.05, 0.055)
	return [[cone, Transform3D(Basis(), Vector3(x, PARASOL_H_M + 0.21, 1.15))], [pole, Transform3D(Basis(), Vector3(x, PARASOL_H_M * 0.5, 1.15))]]


## One vertex-coloured surface from kit meshes ([mesh, Transform3D] pairs): every surface keeps its material's albedo.
static func _flat(parts: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: Array in parts:
		var mesh: Mesh = part[0]
		var xf: Transform3D = part[1]
		for si: int in mesh.get_surface_count():
			var mat: BaseMaterial3D = mesh.surface_get_material(si) as BaseMaterial3D
			var arr: Array = mesh.surface_get_arrays(si)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var index: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(verts.size()))
			st.set_color((mat.albedo_color if mat != null else Color(0.3, 0.3, 0.3)) * (KIT_TINT.get(mat.resource_name, Color.WHITE) as Color if mat != null else Color.WHITE))
			for i: int in index:
				st.set_normal((xf.basis * normals[i]).normalized())
				st.add_vertex(xf * verts[i])
	var out: ArrayMesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.7
	out.surface_set_material(0, m)
	return out


## Warm light of a terrace after dark, additive (no light, no shadow): a flat pool under each parasol and a crossed
## halo at the lantern. Every shop also gets "spill", the window light on its paving (a unit quad sized per shop).
static func _glow_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# the lantern head is a crossed halo; each parasol's light lies flat on the paving (a crossed glow at table height was a
	# yellow ball round a bare pole from the race camera, first_minute 32 s 2026-12-15)
	st.set_color(Color.WHITE)
	for axis: Vector3 in [Vector3(0.5, 0.0, 0.0), Vector3(0.0, 0.0, 0.5)]:
		_quad(st, Vector3(LANTERN_X_M, 2.7, TERRACE_KERB_Z_M), axis, Vector3(0.0, 0.4, 0.0))
	st.set_color(Color(0.4, 0.4, 0.4))
	for x: float in [-1.5, 1.5]:
		_quad(st, Vector3(x, 0.04, 1.15), Vector3(1.1, 0.0, 0.0), Vector3(0.0, 0.0, 1.1))
	var out: ArrayMesh = st.commit()
	var m: StandardMaterial3D = (EventDressing._pool_quad() as QuadMesh).material.duplicate() as StandardMaterial3D  # the cafe light pool: additive, unshaded, two-sided
	m.albedo_color = Color(GLOW_GAIN, GLOW_GAIN, GLOW_GAIN)
	m.vertex_color_use_as_albedo = true  # per-quad strength
	out.surface_set_material(0, m)
	return out


static func _quad(st: SurfaceTool, centre: Vector3, u: Vector3, v: Vector3) -> void:
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		st.set_uv(c * 0.5 + Vector2(0.5, 0.5))
		st.add_vertex(centre + u * c.x + v * c.y)

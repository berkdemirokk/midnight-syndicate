class_name MaterialLibrary
extends RefCounted
## One shared material per material name from the three city_01 materials.json files. Bind by name on
## any imported node tree with MaterialLibrary.apply(root, building_id). Shared materials are the same
## instance everywhere (instancing friendly). The impostor atlas is the exception: one per building id.
## Unknown names get a magenta debug material and are listed by report_unbound().
## All state is static: there is no instance to create.

const MATERIAL_JSON: Array[String] = [
	"res://assets/world/city_01/road/materials.json",
	"res://assets/world/kits/buildings/materials.json",
	"res://assets/world/kits/props/materials.json",
	"res://assets/world/kits/istanbul/materials.json",
	"res://assets/world/yildirim/kit/materials.json",
	"res://assets/world/yildirim/details/materials.json",
	"res://assets/world/istanbul_bogaz/road/materials.json",
	"res://assets/world/kits/barcelona/materials.json",  ## city pack kit (cities/barcelona)
]
const CC0_ROOT: String = "res://assets/textures/cc0/"
const BUILDING_TEX: String = "res://assets/world/kits/buildings/textures/"
const PROP_TEX: String = "res://assets/world/kits/props/"
const ASPHALT_SHADER: String = "res://shaders/wet_asphalt.gdshader"
const PAVING_SHADER: String = "res://shaders/paving.gdshader"
const NEON_SHADER: String = "res://shaders/neon.gdshader"
const TUNNEL_SHADER: String = "res://shaders/tunnel_light.gdshader"
const WATER_SHADER: String = "res://world/materials/water.gdshader"
const WINDOW_SHADER: String = "res://world/materials/window_atlas.gdshader"
const FACADE_SHADER: String = "res://shaders/wet_facade.gdshader"
## Wall materials that get wet_facade.gdshader (only when the CC0 set has all three maps).
const FACADE_PREFIXES: Array[String] = ["M_Brick_", "M_Concrete_", "M_Plaster_", "M_Facade_Tile"]
## CC0 set used for names whose JSON entry carries no texture of its own.
const CC0_SETS: Dictionary = {
	"M_Curb": "brushed_concrete_03",
	"M_Paving": "concrete_pavers_02",
	"M_Ground": "concrete_pavement_03",
	"M_Concrete_Wall": "concrete_wall_006",
	"M_Stone_Plinth": "sandstone_blocks_08",
}
const ASPHALT_SET: String = "asphalt_02"
const COVER_TEX: String = "res://assets/world/materials/manhole_cover.png"
const COVER_NORMAL: String = "res://assets/world/materials/manhole_cover_n.png"
const GRATE_TEX: String = "res://assets/world/materials/gully_grate.png"
const GRATE_TILE_M: float = 0.2
## Round 2 CC0 PBR sets that replace the texture of a recipe (JSON untouched): set id and metres per repeat = real size of the scan
## (Poly Haven lists it: granite setts 2.0 m, pan tiles 2.6 m, limestone blocks 3.0 m, worn brick 1.8 m, lime plaster 2.2 m).
const CC0_OVERRIDES: Dictionary = {
	"M_Cobble": ["cobblestone_floor_08", 1.2],  # 2.0 until 2026-12-14: 28 cm stones made the road stand still at 150 km/h; 17 cm now (Taksim 1.04)
	"M_Roof_Tile": ["clay_roof_tiles_03", 2.6],
	"M_Stone_Plinth": ["large_sandstone_blocks_01", 3.0],
	"M_Brick_Painted": ["painted_worn_brick", 1.8],
	"M_Plaster_Butter": ["plastered_wall_02", 2.2],
	"M_Plaster_Rose": ["plastered_wall_02", 2.2],
	"M_Plaster_Sky": ["plastered_wall_02", 2.2],
	"M_Plaster_Sage": ["plastered_wall_02", 2.2],
	"M_Plaster_Cream": ["plastered_wall_02", 2.2],
	# Barcelona kit: lime plaster like the Istanbul plasters (the kit JSON points at the beige wall set, which made
	# the whitewashed coast houses read tan).
	"M_Plaster_White": ["plastered_wall_02", 2.2],
	"M_Plaster_Sand": ["plastered_wall_02", 2.2],
	"M_Plaster_Blush": ["plastered_wall_02", 2.2],
}
## Container terminal (wharf_port.gd): painted and corrugated steel instead of flat colour, projected in world metres.
const PORT_OVERRIDES: Dictionary = {
	"M_Shed_Cream": ["corrugated_iron_03", 2.4], "M_Shed_Blue": ["corrugated_iron_03", 2.4],
	"M_Shed_RoofGreen": ["corrugated_iron_03", 2.4], "M_Shed_RoofGrey": ["corrugated_iron_03", 2.4],
	"M_Crane_Blue": ["corrugated_iron", 3.0], "M_Port_Yellow": ["corrugated_iron", 3.0], "M_Port_Steel": ["corrugated_iron", 3.0],
	"M_Port_Grey": ["corrugated_iron", 3.0], "M_Crane_Orange": ["corrugated_iron", 3.0], "M_Door_Orange": ["corrugated_iron_03", 2.0],
	"M_Container_Base": ["corrugated_iron", 3.0],
}
const WATER_TEX: String = "res://assets/world/water/"  ## tools/gen_water_textures.py
## Names rendered unshaded with neon.gdshader (HDR colour that feeds the glow).
const NEON_PREFIXES: Array[String] = ["M_Neon_", "M_Bulb_", "M_Lamp_", "M_Signal_Red", "M_CeilingStrip", "M_TunnelLight", "M_Aircraft_Red"]

static var tuning: WorldMaterialTuning = WorldMaterialTuning.new()
static var _recipes: Dictionary = {}          # name -> recipe Dictionary (from the JSON files)
static var _shared: Dictionary = {}           # name -> Material (shared instance)
static var _per_building: Dictionary = {}     # "name|building_id" -> Material
static var _unbound: Dictionary = {}          # name -> hits that fell back to magenta
static var _textures_used: Dictionary = {}    # res:// path -> true
static var _debug: StandardMaterial3D


## Drops the built materials (and with them their textures) so a track left behind does not stay resident; recipes and tuning stay.
## RaceScene calls it on exit: texture memory rose by one track per new track without it. Materials are rebuilt on demand.
static func clear_cache() -> void:
	_shared.clear()
	_per_building.clear()
	_textures_used.clear()


## True when the name has a recipe in one of the materials.json files.
const APT_LIFT: float = 1.7  ## Yildirim apartman renders (Poly Haven stucco sets, mean albedo 0.55 to 0.68) read brown in the lit street without a lift
## M_Ground with its CC0 concrete scan (mean sRGB 75): the recipe's flat #2B2F36 times the scan left an albedo near 0.0015,
## so lots between the blocks rendered pure black in shade by day and everywhere at night (Taksim, Nisantasi). The scan
## carries the colour; the tint only cools it a little.
const GROUND_TINT: Color = Color(0.80, 0.82, 0.86)
const WOOD_LIFT: float = 2.6  ## dark timber photo set times a dark tint rendered the wooden houses black
## Kerb: this share of the tuned kerb lift (1.8), so the stripe along the road reads as concrete, not white paint.
## This is the night value (the kerb catches lamp light); TimeOfDay.KERB_TONE lowers it by day and at sunset.
const KERB_TONE: float = 0.7
## Materials of the road GLB: its vertex colours carry asphalt shader data (wear, lanes), so they must not be read as AO.
const ROAD_VERTEX_DATA: PackedStringArray = ["M_Asphalt", "M_Cobble", "M_Concrete_Wall", "M_Curb", "M_Grate", "M_Ground", "M_Manhole", "M_Paving", "M_Rail", "M_RoadPaint", "M_Stone_Plinth", "M_Water"]


static func is_bound(mat_name: String) -> bool:
	_ensure_loaded()
	return _recipes.has(mat_name)


static func known_names() -> PackedStringArray:
	_ensure_loaded()
	return PackedStringArray(_recipes.keys())


## Material for one name. Unknown names return the magenta debug material and are counted.
static func get_material(mat_name: String, building_id: String = "") -> Material:
	_ensure_loaded()
	if not _recipes.has(mat_name):
		_unbound[mat_name] = int(_unbound.get(mat_name, 0)) + 1
		return _magenta()
	if mat_name == "M_ImpostorAtlas" and building_id != "":
		var key: String = mat_name + "|" + building_id
		if not _per_building.has(key):
			_per_building[key] = _impostor(building_id)
		return _per_building[key]
	if not _shared.has(mat_name):
		_shared[mat_name] = _build(mat_name)
	return _shared[mat_name]


## Binds every mesh surface under root to its library material. Returns the number of surfaces bound.
static func apply(root: Node, building_id: String = "") -> int:
	var bound: int = 0
	for mi: MeshInstance3D in _meshes(root):
		var mesh: Mesh = mi.mesh
		if mesh == null:
			continue
		if mesh is ArrayMesh:
			mesh = map_cover_uvs(mesh as ArrayMesh)
			mi.mesh = mesh
		for s: int in mesh.get_surface_count():
			var src: Material = mesh.surface_get_material(s)
			var mat_name: String = src.resource_name if src != null else ""
			mi.set_surface_override_material(s, get_material(mat_name, building_id))
			bound += 1
		_set_lod_range(mi)
	return bound


## The road GLB and the kit decal give the manhole discs no UVs (every vertex at 0,1), so the cover texture cannot sit on them.
## Every M_Manhole surface is cut into its discs (triangle fans around a centre, found by proximity) and mapped with the
## centre at (0.5, 0.5) and the rim at radius 0.5. Returns the same mesh when it has no manhole, else a rebuilt copy.
## The custom channel formats of a surface (CUSTOM0..3, 3 bits each): add_surface_from_arrays needs them again, or it
## reads a float custom channel (a glTF TEXCOORD_2+) as RGBA8 and refuses the surface (career-bot log, Barcelona).
const _CUSTOM_FORMATS: int = (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) \
		| (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) \
		| (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT) \
		| (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT)


static func map_cover_uvs(mesh: ArrayMesh) -> ArrayMesh:
	var cover: PackedInt32Array = PackedInt32Array()
	for s: int in mesh.get_surface_count():
		var sm: Material = mesh.surface_get_material(s)
		if sm != null and sm.resource_name == "M_Manhole":
			cover.append(s)
	if cover.is_empty():
		return mesh
	var out := ArrayMesh.new()
	out.resource_name = mesh.resource_name
	for s: int in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(s)
		if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null:
			return mesh  # the dummy renderer of the tests keeps no vertex data
		if cover.has(s):
			arrays[Mesh.ARRAY_TEX_UV] = _disc_uvs(arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array, arrays[Mesh.ARRAY_INDEX] as PackedInt32Array if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array())
		var before: int = out.get_surface_count()
		out.add_surface_from_arrays(mesh.surface_get_primitive_type(s), arrays, [], {}, mesh.surface_get_format(s) & _CUSTOM_FORMATS)
		if out.get_surface_count() == before:
			return mesh  # a surface that will not rebuild: keep the whole original rather than a mesh with a hole
		out.surface_set_material(out.get_surface_count() - 1, mesh.surface_get_material(s))
		out.surface_set_name(out.get_surface_count() - 1, mesh.surface_get_name(s))
	return out


static func _disc_uvs(v: PackedVector3Array, index: PackedInt32Array) -> PackedVector2Array:
	var tri: PackedInt32Array = index
	if tri.is_empty():
		tri = PackedInt32Array()
		tri.resize(v.size())
		for i: int in v.size():
			tri[i] = i
	var sums: Array[Vector3] = []
	var counts: Array[int] = []
	var owner: PackedInt32Array = PackedInt32Array()  # per triangle: its disc
	for t: int in range(0, tri.size() - 2, 3):
		var c: Vector3 = (v[tri[t]] + v[tri[t + 1]] + v[tri[t + 2]]) / 3.0
		var found: int = -1
		for d: int in sums.size():
			if c.distance_to(sums[d] / float(counts[d])) < 0.5:
				found = d
				break
		if found < 0:
			sums.append(Vector3.ZERO)
			counts.append(0)
			found = sums.size() - 1
		sums[found] += c
		counts[found] += 1
		owner.append(found)
	var radius: PackedFloat32Array = PackedFloat32Array()
	radius.resize(sums.size())
	for t: int in owner.size():
		var centre: Vector3 = sums[owner[t]] / float(counts[owner[t]])
		for k: int in 3:
			var p: Vector3 = v[tri[t * 3 + k]]
			radius[owner[t]] = maxf(radius[owner[t]], Vector2(p.x - centre.x, p.z - centre.z).length())
	var uv := PackedVector2Array()
	uv.resize(v.size())
	for t: int in owner.size():
		var centre: Vector3 = sums[owner[t]] / float(counts[owner[t]])
		var r: float = maxf(radius[owner[t]], 0.05)
		for k: int in 3:
			var vi: int = tri[t * 3 + k]
			uv[vi] = Vector2(0.5 + 0.5 * (v[vi].x - centre.x) / r, 0.5 + 0.5 * (v[vi].z - centre.z) / r)
	return uv


## Building GLBs ship LOD0, LOD1 and LOD2 as sibling nodes. Godot keeps all three visible unless a
## visibility range is set, and the LOD2 impostor box would cover the facade, so each LOD gets a range.
static func _set_lod_range(mi: MeshInstance3D) -> void:
	var lod: int = -1
	var n: Node = mi
	while n != null and lod < 0:
		var nm: String = n.name
		if nm.length() == 4 and nm.begins_with("LOD") and nm.substr(3, 1).is_valid_int():
			lod = nm.substr(3, 1).to_int()
		n = n.get_parent()
	if lod < 0:
		return
	mi.visibility_range_begin = 0.0 if lod == 0 else (tuning.lod0_end_m if lod == 1 else tuning.lod1_end_m)
	mi.visibility_range_end = tuning.lod0_end_m if lod == 0 else (tuning.lod1_end_m if lod == 1 else 0.0)


## Names that fell back to magenta since start, with hit counts. Empty means nothing is blank.
static func report_unbound() -> Dictionary:
	return _unbound.duplicate()


## Every res:// texture path handed to a material so far (tests check each one exists).
static func texture_paths_used() -> PackedStringArray:
	return PackedStringArray(_textures_used.keys())


static func _meshes(root: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if root is MeshInstance3D:
		out.append(root)
	for child: Node in root.get_children():
		out.append_array(_meshes(child))
	return out


static func _ensure_loaded() -> void:
	if not _recipes.is_empty():
		return
	for path: String in MATERIAL_JSON:
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not parsed is Dictionary:
			push_error("MaterialLibrary: cannot parse " + path)
			continue
		var mats: Variant = parsed.get("materials")
		var entries: Array = []
		if mats is Array:
			entries = mats  # road: list of dicts with "name"
		elif mats is Dictionary:
			for k: String in mats.keys():  # kits: dict keyed by name
				var e: Dictionary = mats[k]
				e["name"] = k
				entries.append(e)
		for e: Variant in entries:
			var d: Dictionary = e
			var n: String = d["name"]
			if _recipes.has(n):
				continue  # first file wins if a name repeats
			var rec: Dictionary = _recipe_from(d, path)
			if CC0_OVERRIDES.has(n):
				rec["textures"] = _cc0_set(CC0_OVERRIDES[n][0])
				rec["tile_m"] = float(CC0_OVERRIDES[n][1])
			if PORT_OVERRIDES.has(n):
				rec["textures"] = _cc0_set(PORT_OVERRIDES[n][0])
				rec["tile_m"] = float(PORT_OVERRIDES[n][1])
				rec["kit"] = false  # world-space triplanar (the kit UVs are not tiled for these)
			_recipes[n] = rec


static func _recipe_from(d: Dictionary, json_path: String) -> Dictionary:
	var colour: Color = _colour(d.get("base_colour_srgb", d.get("base_color")))
	var emit: Color = _colour(d.get("emissive_srgb", d.get("emission_color")))
	var tex: Dictionary = {}
	var from_kit: bool = json_path.contains("kits/props")
	if d.get("textures") is Dictionary:
		for k: String in d["textures"]:
			tex[k] = "res://" + String(d["textures"][k]).trim_prefix("game/")
	var texture: String = ""
	if d.get("texture") is String:
		texture = PROP_TEX + String(d["texture"])
	return {
		"colour": colour,
		"roughness": float(d.get("roughness", 0.5)),
		"metallic": float(d.get("metallic", 0.0)),
		"emit": emit,
		"emit_strength": float(d.get("emissive_strength", d.get("emission_strength", 0.0))),
		"textures": tex,
		"texture": texture,
		"tile_m": float(d.get("uv_tile_m", tuning.texture_tile_m)),
		"kit": from_kit,
	}


static func _colour(v: Variant) -> Color:
	if v is String:
		return Color.html(v) if String(v).begins_with("#") else Color.BLACK
	if v is Array and v.size() >= 3:
		return Color(float(v[0]), float(v[1]), float(v[2]))
	return Color.BLACK


static func _build(mat_name: String) -> Material:
	if IstanbulMaterials.handles(mat_name):
		return IstanbulMaterials.build(mat_name)
	var r: Dictionary = _recipes[mat_name]
	if mat_name == "M_Asphalt":
		return _asphalt()
	if mat_name == "M_Cobble" and tuning.wet_cobble:
		return _wet_cobble()
	if mat_name == "M_Paving" or mat_name == "M_Curb":
		return _paving(mat_name, r)
	if mat_name == "M_Water":
		return _water()
	if mat_name == "M_WindowAtlas":
		var w: ShaderMaterial = _emissive_atlas(mat_name, BUILDING_TEX + "window_atlas_basecolor.png", BUILDING_TEX + "window_atlas_emissive.png", tuning.window_energy_scale)
		# Panes are glass, not lit plaster: dark, glossy, reflective.
		w.set_shader_parameter("albedo_scale", tuning.pane_albedo_scale)
		w.set_shader_parameter("roughness_value", tuning.pane_roughness)
		w.set_shader_parameter("metallic_value", tuning.pane_metallic)
		w.set_shader_parameter("cell_size_m", tuning.pane_cell_size_m)
		w.set_shader_parameter("lit_fraction", tuning.pane_lit_fraction)
		# Rooms behind the glass and a faint night-sky reflection; TimeOfDay raises the reflection by day.
		w.set_shader_parameter("interior_strength", tuning.pane_interior_strength)
		w.set_shader_parameter("glass_reflect", tuning.pane_night_reflect)
		return w
	if mat_name == "M_ShopInterior":
		var shop: ShaderMaterial = _emissive_atlas(mat_name, BUILDING_TEX + "shop_interior_basecolor.png", BUILDING_TEX + "shop_interior_emissive.png", tuning.shop_energy_scale)
		# The whole shop is lit, not only the brightest goods: at the window threshold the back wall stayed black and
		# the shelf items glowed alone as loose magenta / green blocks (Yildirim night, GPU run 20261203_191912).
		# The blurred goods only shade how brightly each part of the shop is lit (a low, wide threshold: no loose blocks,
		# and at 0 every bay burnt to one cream slab); the room behind the glass (interior mapping, one room per shop
		# bay, ceiling lamp) gives the depth a lit shop has at night.
		shop.set_shader_parameter("glow_threshold", 0.05)
		shop.set_shader_parameter("glow_softness", 0.4)
		shop.set_shader_parameter("glow_energy", float(shop.get_shader_parameter("glow_energy")) * 0.75)
		# blur 4 / strength 1 turned every shop window into one amber slab (fx/visual review): a light blur keeps the
		# shelves legible, half strength keeps the room depth over them. TimeOfDay drops the room by day.
		shop.set_shader_parameter("emissive_blur", 1.5)
		shop.set_shader_parameter("interior_strength", 0.55)
		shop.set_shader_parameter("room_size_m", Vector2(4.0, 3.2))
		shop.set_shader_parameter("room_depth_m", 4.5)
		return shop
	if mat_name == "M_ShopGlass":
		return _glass(mat_name, r)
	if mat_name == "M_Skyline":
		return _skyline(r)
	if tuning.use_wet_facade and _is_facade(mat_name) and _wall_set(mat_name, r).size() == 3:
		return _facade(mat_name, r, _wall_set(mat_name, r))
	if mat_name == "M_TunnelLight":
		return _tunnel_light(r)
	if _is_neon(mat_name):
		return _neon(mat_name, r)
	return _standard(mat_name, r)


static func _tunnel_light(r: Dictionary) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.resource_name = "M_TunnelLight"
	sm.shader = load(TUNNEL_SHADER) as Shader
	sm.set_shader_parameter("base_color", r["emit"])
	sm.set_shader_parameter("energy", tuning.tunnel_light_energy)
	sm.set_shader_parameter("run_dir", tuning.tunnel_run_dir.normalized())
	sm.set_shader_parameter("lit_m", tuning.tunnel_light_lit_m)
	sm.set_shader_parameter("period_m", tuning.tunnel_light_period_m)
	return sm


static func _is_neon(mat_name: String) -> bool:
	for p: String in NEON_PREFIXES:
		if mat_name.begins_with(p) or mat_name == p:
			return true
	return false


static func _standard(mat_name: String, r: Dictionary) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = mat_name
	var tex: Dictionary = r["textures"]
	var kit_tex: bool = r["kit"]
	if tex.is_empty() and CC0_SETS.has(mat_name):
		tex = _cc0_set(CC0_SETS[mat_name])
	var wet: float = tuning.wetness if not tex.is_empty() else 0.0
	var c: Color = r["colour"]
	m.albedo_color = Color(c.r * (1.0 - 0.3 * wet), c.g * (1.0 - 0.3 * wet), c.b * (1.0 - 0.3 * wet))
	m.roughness = clampf(float(r["roughness"]) * (1.0 - 0.5 * wet), 0.08, 1.0)
	m.metallic = float(r["metallic"])
	m.vertex_color_use_as_albedo = not ROAD_VERTEX_DATA.has(mat_name) and mat_name != "M_SignBox"  # baked ambient occlusion from the kit builds; meshes without colours stay white. M_SignBox: the kit vertex colour is near black, plates drew black (CITY_TOD_AUDIT.md)
	if tex.has("basecolor"):
		m.albedo_texture = _tex(tex["basecolor"])
	if tex.has("normal"):
		m.normal_enabled = true
		m.normal_texture = _tex(tex["normal"])
	if tex.has("roughness"):
		m.roughness_texture = _tex(tex["roughness"])
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	if mat_name.begins_with("M_Brick") or mat_name.begins_with("M_Concrete") or mat_name == "M_Facade_Tile":
		m.albedo_color = _scale_rgb(m.albedo_color, tuning.wall_albedo_scale)  # facade walls: the building kit uses these
	if mat_name.begins_with("M_Wood"):
		m.albedo_color = _scale_rgb(m.albedo_color, WOOD_LIFT)
	if mat_name == "M_Ground" and not tex.is_empty():
		m.albedo_color = GROUND_TINT
	if not tex.is_empty() and not kit_tex:
		# Walls and ground have no UVs in metres, so project them in world space.
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE / float(r["tile_m"])
	if String(r["texture"]) != "":
		m.albedo_texture = _tex(r["texture"])
		m.emission_enabled = true
		m.emission_texture = m.albedo_texture
		m.emission = Color.WHITE
		m.emission_energy_multiplier = float(r["emit_strength"]) * (tuning.skyline_emission_scale if mat_name == "M_Skyline" else 1.0)
		return m
	var emit_strength: float = float(r["emit_strength"])
	if mat_name == "M_TunnelStripe":
		m.albedo_color = tuning.tunnel_stripe_colour
		m.roughness = tuning.tunnel_stripe_roughness
		return m
	if mat_name == "M_Roof_Bitumen":
		m.albedo_color = _scale_rgb(m.albedo_color, tuning.roof_albedo_scale)
	if mat_name == "M_Metal_Corrugated" or mat_name == "M_Metal_Painted":
		# Rooftop plant and fire-escape metal: neutral grey (the painted plate was saturated blue from 60 m).
		m.albedo_texture = null
		m.albedo_color = tuning.rooftop_plant_colour
		m.metallic = tuning.rooftop_metal_metallic
	if mat_name == "M_Rail":
		# Tram and parapet rails: worn steel. The kit value (0.49, 0.51, 0.56 at metallic 0.8) mirrored the blue sky and drew saturated blue strips.
		# Brighter worn steel (q85): at 0.30 the tram heads read as flat dark-blue strips in the Galata chase view.
		m.albedo_color = Color(0.50, 0.49, 0.47)
		m.metallic = 0.45
		m.roughness = 0.42
		m.metallic_specular = 0.45
	if mat_name == "M_SignBox":
		m.albedo_color = Color(0.38, 0.40, 0.46)  # 0.3 grey lit by dusk ambient only rendered pure black: blade signs read as holes in the street (CITY_TOD_AUDIT.md)
		m.emission_enabled = true  # faint self light (TimeOfDay scales it with the neon): the unprinted side of a blade stays dark metal at dusk, not black, and not a pale slab by day
		m.emission = Color(0.07, 0.075, 0.09)
	if mat_name == "M_Cobble":  # navy texture read as flat saturated colour, strong normal map aliased to moire (CITY_TOD_AUDIT.md)
		m.albedo_color = Color(0.9, 0.87, 0.83)  # granite setts (cobblestone_floor_08): only a slight warm lift now that the texture is real stone
		m.normal_scale = 0.5  # the old 1 m navy texture needed 0.35; the 2 m scan with anisotropic filtering holds 0.5
		m.metallic_specular = 0.3
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if mat_name == "M_Manhole":
		# Cast-iron cover drawn for the game (assets_src/world/manhole): a dark seat gap, a frame ring, a diamond tread and two
		# lifting slots, mapped per disc by map_cover_uvs. The old flat colour with the asphalt normal read as a brown
		# blob in daylight (Maslak, Yildirim). Neutral cool iron, a little darker than the asphalt, never a black hole.
		m.albedo_color = Color(0.75, 0.75, 0.76)
		m.albedo_texture = _tex(COVER_TEX)
		m.normal_enabled = true
		m.normal_texture = _tex(COVER_NORMAL)
		m.normal_scale = 0.8
		m.metallic = 0.0
		m.roughness = 0.62
		m.metallic_specular = 0.3
		m.uv1_triplanar = false
	elif mat_name == "M_Grate":
		# Cast iron, not a mirror: the untextured slate-blue discs (metallic 0.3/0.6) took the sun and sky and read as
		# pale beige, grey and blue blobs on the lane next to the car (ray pick, Taksim day, GPU run 20261204_032442).
		# Dark worn iron with the asphalt grain sits in the road like a real cover, day and night, High and Low.
		# 2026-12-15: bars and slots (assets_src/world/manhole/make_gully_grate.py); one flat colour was a black square by day.
		m.albedo_color = Color(0.85, 0.85, 0.86)
		m.albedo_texture = _tex(GRATE_TEX)
		m.metallic = 0.0
		m.roughness = 0.7
		m.metallic_specular = 0.3
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE / GRATE_TILE_M
	if mat_name == "M_Curb":
		m.albedo_color = _scale_rgb(m.albedo_color, tuning.kerb_albedo_scale)
	if mat_name == "M_Paving":
		m.albedo_color = _scale_rgb(m.albedo_color, tuning.sidewalk_albedo_scale)
	if mat_name == "M_RoadPaint":
		# Wet worn paint: grey-white, glossy, readable under lamps and headlights, never brighter
		# than the lit scene around it.
		m.albedo_color = Color(tuning.road_paint_albedo, tuning.road_paint_albedo, tuning.road_paint_albedo * 0.97)
		m.roughness = tuning.road_paint_roughness
		emit_strength = tuning.road_paint_glow
		# Paint lies on the asphalt grain: the asphalt normal map in world metres keeps the start squares and lines
		# from reading as flat stickers under the sun.
		var paint_set: Dictionary = _cc0_set(ASPHALT_SET)
		m.normal_enabled = true
		m.normal_texture = _tex(paint_set["normal"])
		m.normal_scale = 0.8
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		var k: float = 1.0 / maxf(tuning.asphalt_tile_m, 0.5)
		m.uv1_scale = Vector3(k, k, k)
	if emit_strength > 0.0:
		m.emission_enabled = true
		m.emission = r["emit"]
		m.emission_energy_multiplier = emit_strength
	return m


static func _is_facade(mat_name: String) -> bool:
	for p: String in FACADE_PREFIXES:
		if mat_name.begins_with(p):
			return true
	return false


## The three CC0 maps for a wall name (JSON textures, or the CC0_SETS fallback). Empty when there are none.
static func _wall_set(mat_name: String, r: Dictionary) -> Dictionary:
	var tex: Dictionary = r["textures"]
	if tex.is_empty() and CC0_SETS.has(mat_name):
		tex = _cc0_set(CC0_SETS[mat_name])
	if tex.has("basecolor") and tex.has("normal") and tex.has("roughness"):
		return tex
	return {}


## Wall with the wet look. Albedo and roughness get the same wetness and wall scaling as _standard(),
## then the shader adds the wet band, rain streaks and grime (tuning facade_*).
static func _facade(mat_name: String, r: Dictionary, tex: Dictionary) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.resource_name = mat_name
	sm.shader = load(FACADE_SHADER) as Shader
	var wet: float = tuning.wetness
	var c: Color = r["colour"]
	var scaled: bool = mat_name.begins_with("M_Brick") or mat_name.begins_with("M_Concrete") or mat_name == "M_Facade_Tile"
	var lift: float = tuning.wall_albedo_scale if scaled else (WOOD_LIFT if mat_name.begins_with("M_Wood") else (APT_LIFT if mat_name.begins_with("M_Plaster_Apt_") else 1.0))
	var tint: Vector3 = Vector3(c.r, c.g, c.b) * (1.0 - 0.3 * wet) * lift
	sm.set_shader_parameter("albedo_tex", _tex(tex["basecolor"]))
	sm.set_shader_parameter("normal_tex", _tex(tex["normal"]))
	sm.set_shader_parameter("roughness_tex", _tex(tex["roughness"]))
	sm.set_shader_parameter("tile_m", float(r["tile_m"]))
	sm.set_shader_parameter("albedo_tint", tint)
	sm.set_shader_parameter("roughness_base", clampf(float(r["roughness"]) * (1.0 - 0.5 * wet), 0.08, 1.0))
	sm.set_shader_parameter("wall_darken", tuning.facade_wall_darken)
	sm.set_shader_parameter("wall_gloss", tuning.facade_wall_gloss)
	sm.set_shader_parameter("wet_band_m", tuning.facade_wet_band_m)
	sm.set_shader_parameter("wet_soft_m", tuning.facade_wet_soft_m)
	sm.set_shader_parameter("wet_darken", tuning.facade_wet_darken)
	sm.set_shader_parameter("wet_gloss", tuning.facade_wet_gloss)
	sm.set_shader_parameter("storey_m", tuning.facade_storey_m)
	sm.set_shader_parameter("streak_density", tuning.facade_streak_density)
	sm.set_shader_parameter("streak_stretch", tuning.facade_streak_stretch)
	sm.set_shader_parameter("streak_threshold", tuning.facade_streak_threshold)
	sm.set_shader_parameter("streak_darken", tuning.facade_streak_darken)
	sm.set_shader_parameter("streak_gloss", tuning.facade_streak_gloss)
	sm.set_shader_parameter("sill_boost", tuning.facade_sill_boost)
	sm.set_shader_parameter("grime", tuning.facade_grime)
	if ROAD_VERTEX_DATA.has(mat_name):
		sm.set_shader_parameter("ao_strength", 0.0)  # the road mesh keeps shader data in its vertex colours, not AO
	if mat_name.begins_with("M_Plaster_Apt_") and Settings.get_preset_id() == "low":
		sm.set_shader_parameter("normal_strength", 0.35)  # no MSAA on Low: the stucco normal map sparkled white along the edges
		sm.set_shader_parameter("roughness_base", maxf(float(sm.get_shader_parameter("roughness_base")), 0.9))
	return sm


static func _neon(mat_name: String, r: Dictionary) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.resource_name = mat_name
	sm.shader = load(NEON_SHADER) as Shader
	var colour: Color = r["emit"] if r["emit"] != Color.BLACK else r["colour"]
	sm.set_shader_parameter("base_color", colour)
	var energy: float = float(r["emit_strength"]) * tuning.neon_energy_scale
	if mat_name.begins_with("M_CeilingStrip"):
		energy *= tuning.ceiling_energy_scale
	sm.set_shader_parameter("energy", clampf(energy, 0.0, 16.0))
	return sm


static func _scale_rgb(c: Color, s: float) -> Color:
	return Color(c.r * s, c.g * s, c.b * s, c.a)


## Binds the road's baked contact AO to every wet asphalt surface under root. Called per track, after apply().
## ao_path is the legacy UV2 atlas PNG (<road>_ao.png). A world-space map (<road>_ao_world.png + .json, written by
## assets_src/pipeline/bake_road_ao_world.py) next to it wins: the shader samples it from the world position.
static func bind_road_ao(root: Node, ao_path: String, world_base: String = "") -> int:
	var bound: int = 0
	# M_Asphalt is one shared material: a road without a map clears the previous track's (white = no AO).
	var ao: Texture2D = null
	var rect: Vector4 = road_ao_world_rect(world_base, root)
	if rect.z > 0.0:
		ao = _tex(world_base + ".png")
	elif ResourceLoader.exists(ao_path):
		ao = _tex(ao_path)
	if ao == null:
		rect = Vector4.ZERO
	for mi: MeshInstance3D in _meshes(root):
		for s: int in mi.get_surface_override_material_count():
			var m: ShaderMaterial = mi.get_surface_override_material(s) as ShaderMaterial
			if m != null and m.resource_name == "M_Asphalt":
				m.set_shader_parameter("ao_tex", ao)
				m.set_shader_parameter("ao_world_rect", rect)
				bound += 1 if ao != null else 0
	return bound


## (x0, z0, 1/size_x, 1/size_z) of a world-space road AO map in the world, or zero when there is none. The JSON rect is
## in the road GLB's space; root's transform (translation and yaw only for roads) moves it into the world.
static func road_ao_world_rect(world_base: String, root: Node = null) -> Vector4:
	if world_base.is_empty() or not ResourceLoader.exists(world_base + ".png") or not FileAccess.file_exists(world_base + ".json"):
		return Vector4.ZERO
	var meta: Variant = JSON.parse_string(FileAccess.get_file_as_string(world_base + ".json"))
	if not (meta is Dictionary) or float((meta as Dictionary).get("size_x", 0.0)) <= 0.0 or float((meta as Dictionary).get("size_z", 0.0)) <= 0.0:
		push_warning("MaterialLibrary: bad road AO rect in %s.json" % world_base)
		return Vector4.ZERO
	var d: Dictionary = meta
	var origin := Vector3(float(d["x0"]), 0.0, float(d["z0"]))
	var r := root as Node3D
	if r != null:
		if not r.transform.basis.is_equal_approx(Basis.IDENTITY):
			push_warning("MaterialLibrary: road AO map needs an unrotated road root, using the legacy atlas")
			return Vector4.ZERO
		origin += r.transform.origin
	return Vector4(origin.x, origin.z, 1.0 / float(d["size_x"]), 1.0 / float(d["size_z"]))


static func _asphalt() -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.resource_name = "M_Asphalt"
	sm.shader = load(ASPHALT_SHADER) as Shader
	var set_tex: Dictionary = _cc0_set(ASPHALT_SET)
	sm.set_shader_parameter("albedo_tex", _tex(set_tex["basecolor"]))
	sm.set_shader_parameter("normal_tex", _tex(set_tex["normal"]))
	sm.set_shader_parameter("roughness_tex", _tex(set_tex["roughness"]))
	sm.set_shader_parameter("tile_metres", tuning.asphalt_tile_m)
	sm.set_shader_parameter("wetness", 1.0)
	sm.set_shader_parameter("puddle_level", tuning.asphalt_puddle_level)
	sm.set_shader_parameter("rain_intensity", tuning.asphalt_rain)
	sm.set_shader_parameter("specular_scale", 1.0)  # authored, so TimeOfDay can scale it per hour
	return sm


## Granite setts on the wet asphalt shader (Galata, Ortakoy plaza): a wet night street of setts darkens, holds puddles
## and mirrors the shop lights like the asphalt roads (owner quality bar 2026-12-07: "wet reflective paving"). Same
## world-XZ projection and tile as the StandardMaterial it replaces; no procedural asphalt wear and no rotated second read.
static func _wet_cobble() -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.resource_name = "M_Cobble"
	sm.shader = load(ASPHALT_SHADER) as Shader
	var set_tex: Dictionary = _cc0_set(CC0_OVERRIDES["M_Cobble"][0])
	sm.set_shader_parameter("albedo_tex", _tex(set_tex["basecolor"]))
	sm.set_shader_parameter("normal_tex", _tex(set_tex["normal"]))
	sm.set_shader_parameter("roughness_tex", _tex(set_tex["roughness"]))
	sm.set_shader_parameter("tile_metres", float(CC0_OVERRIDES["M_Cobble"][1]))
	sm.set_shader_parameter("tint", Color(0.9, 0.87, 0.83))  # the warm lift of the StandardMaterial setts
	sm.set_shader_parameter("dry_detail", 0.0)  # no repair patches, drain grates or oil bands on setts
	sm.set_shader_parameter("anti_tile", 0.0)
	sm.set_shader_parameter("wetness", 1.0)
	sm.set_shader_parameter("puddle_level", tuning.asphalt_puddle_level)
	sm.set_shader_parameter("rain_intensity", tuning.asphalt_rain)
	sm.set_shader_parameter("specular_scale", 1.0)
	return sm


## Sidewalk slabs and kerb stones: the recipe colour, lifted like the old StandardMaterial, with the stone shader.
static func _paving(mat_name: String, r: Dictionary) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.resource_name = mat_name
	sm.shader = load(PAVING_SHADER) as Shader
	var kerb: bool = mat_name == "M_Curb"
	var c: Color = r["colour"]
	if not kerb:  # recipe #5D6168 read blue-grey in day frames (round 2 review): same lightness, neutral warm stone
		var l: float = c.get_luminance()
		c = Color(l * 1.03, l, l * 0.95)
	var s: float = tuning.kerb_albedo_scale * KERB_TONE if kerb else tuning.sidewalk_albedo_scale
	sm.set_shader_parameter("base_colour", Color(c.r * s, c.g * s, c.b * s, 1.0))
	sm.set_shader_parameter("stone_m", 1.0 if kerb else 0.4)
	sm.set_shader_parameter("joints", 0.0 if kerb else 1.0)
	sm.set_shader_parameter("roughness_value", float(r["roughness"]))
	sm.set_shader_parameter("specular_scale", 1.0)  # authored values: TimeOfDay scales both per hour
	sm.set_shader_parameter("wetness", 0.8)
	return sm


static func _water() -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.resource_name = "M_Water"
	sm.shader = load(WATER_SHADER) as Shader
	sm.set_shader_parameter("swell_tex", _tex(WATER_TEX + "water_swell.png"))
	sm.set_shader_parameter("chop_tex", _tex(WATER_TEX + "water_chop.png"))
	sm.set_shader_parameter("swell_scroll", tuning.water_scroll)
	sm.set_shader_parameter("chop_scroll", -tuning.water_scroll * 2.5)  # chop runs against the swell
	return sm


## Window and shop atlases glow only above a threshold (window_atlas.gdshader), see the shader header.
static func _emissive_atlas(mat_name: String, base_path: String, emit_path: String, scale: float) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.resource_name = mat_name
	sm.shader = load(WINDOW_SHADER) as Shader
	var r: Dictionary = _recipes[mat_name]
	sm.set_shader_parameter("albedo_tex", _tex(base_path))
	sm.set_shader_parameter("emissive_tex", _tex(emit_path))
	var facade: Color = r["colour"] * tuning.facade_albedo_scale
	sm.set_shader_parameter("tint", Color(facade.r, facade.g, facade.b))
	sm.set_shader_parameter("glow_tint", Vector3(tuning.window_glow_tint.r, tuning.window_glow_tint.g, tuning.window_glow_tint.b))
	sm.set_shader_parameter("glow_energy", float(r["emit_strength"]) * scale)
	sm.set_shader_parameter("glow_threshold", tuning.window_glow_threshold)
	sm.set_shader_parameter("glow_saturation", tuning.window_glow_saturation)
	return sm


## Far bay skyline card: dark silhouette, only the lit windows above the threshold emit (was a white slab).
static func _skyline(r: Dictionary) -> ShaderMaterial:
	var sm: ShaderMaterial = _emissive_atlas("M_Skyline", r["texture"], r["texture"], tuning.skyline_window_energy)
	sm.set_shader_parameter("tint", tuning.skyline_tint)
	sm.set_shader_parameter("albedo_scale", 1.0)
	sm.set_shader_parameter("roughness_value", 0.9)
	sm.set_shader_parameter("skyline_towers", tuning.skyline_towers)
	return sm


static func _glass(mat_name: String, r: Dictionary) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = mat_name
	m.albedo_color = Color(r["colour"].r, r["colour"].g, r["colour"].b, tuning.glass_alpha)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.05
	m.metallic_specular = 0.8
	return m


## Far buildings. The impostor emissive texture is grey across the whole facade, so it goes through
## the same threshold as the window atlas; without it a far tower renders as a white slab.
static func _impostor(building_id: String) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.resource_name = "M_ImpostorAtlas"
	sm.shader = load(WINDOW_SHADER) as Shader
	sm.set_shader_parameter("albedo_tex", _tex(BUILDING_TEX + "impostor_%s_basecolor.png" % building_id))
	sm.set_shader_parameter("emissive_tex", _tex(BUILDING_TEX + "impostor_%s_emissive.png" % building_id))
	sm.set_shader_parameter("tint", Color.WHITE)
	sm.set_shader_parameter("albedo_scale", tuning.impostor_albedo_scale)
	sm.set_shader_parameter("roughness_value", 0.8)
	sm.set_shader_parameter("glow_tint", Vector3(tuning.window_glow_tint.r, tuning.window_glow_tint.g, tuning.window_glow_tint.b))
	sm.set_shader_parameter("glow_energy", float(_recipes["M_ImpostorAtlas"]["emit_strength"]) * tuning.window_energy_scale)
	sm.set_shader_parameter("glow_threshold", tuning.window_glow_threshold)
	sm.set_shader_parameter("glow_saturation", tuning.window_glow_saturation)
	sm.set_shader_parameter("far_coverage", 1.0)  # the impostor textures carry mips: see window_atlas.gdshader
	return sm


static func _cc0_set(set_id: String) -> Dictionary:
	var root: String = CC0_ROOT + set_id + "/"
	return {"basecolor": root + "basecolor.jpg", "normal": root + "normal.jpg", "roughness": root + "roughness.jpg"}


static func _tex(path: String) -> Texture2D:
	_textures_used[path] = true
	var t: Texture2D = load(path) as Texture2D
	if t == null:
		push_error("MaterialLibrary: missing texture " + path)
	return t


static func _magenta() -> StandardMaterial3D:
	if _debug == null:
		_debug = StandardMaterial3D.new()
		_debug.resource_name = "M_Unbound_Debug"
		_debug.albedo_color = Color(1.0, 0.0, 1.0)
		_debug.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _debug

## The ground plane between the pavements and the houses drew the bare brown M_Ground (day frames 2026-12-15, black in
## shade): the pavement's own slabs (M_Paving, world-projected) cover it, so a gap between two houses reads as a yard.
## Returns the number of surfaces changed.
static func pave_ground(track: Node) -> int:
	var paving: Material = get_material("M_Paving", "")
	var n: int = 0
	for g: Node in track.find_children("ground*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = g as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for s: int in mi.mesh.get_surface_count():
			var m: Material = mi.get_surface_override_material(s)
			if m != null and m.resource_name == "M_Ground":
				mi.set_surface_override_material(s, paving)
				n += 1
	return n

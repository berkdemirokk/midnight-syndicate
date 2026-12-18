extends Node3D
## Nisantasi Belle Epoque blocks (assets_src/world/istanbul_nisantasi/belle_epoque, kit.json): after the CityBuilder has
## built the track, every old bld_ns_<v> block it placed (first row and the second-row impostor batches) is swapped for
## the kit block of the same footprint. The builder's colliders, occluders and corridor clearance stay as they are;
## only the meshes change. First row: LOD0 / LOD1 by visibility range (the builder's own LOD distances), beyond LOD1 the
## builder's far batches draw the impostor box. Second row: one MultiMesh of impostor boxes per variant. Materials are
## this district's ns_facade shader, by surface name, so the shared material library is untouched. l1 (Beyaz Konak) is kept;
## the showroom and apartman kinds take a kit block through `aliases` (set in the track scene).

const KIT_DIR: String = "res://assets/world/istanbul_nisantasi/kit/"
const TEX: String = KIT_DIR + "textures/"
const SHADER: Shader = preload("res://world/istanbul_nisantasi/ns_facade.gdshader")

@export var kit_json: String = KIT_DIR + "kit.json"   ## Taksim: kit/beyoglu/kit_beyoglu.json
@export var map_key: String = "variants"   ## old asset -> {"kit"} or {"parts": [{"kit", "x", "sx", "sz"}]}; Taksim: "taksim"
## Projecting blade signs of the old street fronts sit 4.3-6.1 m up, where the kit has balconies and oriels.
@export var hide_prop_prefixes: PackedStringArray = ["prop_sign_blade_"]
## Other old kinds that take a kit block of about the same width: old asset -> kit variant key (Nisantasi: the 2-storey
## car showroom and the plain apartman blocks read as another district on the Belle Epoque boulevard).
@export var aliases: Dictionary = {}
## Sunset: the trim stone in shade read brown next to the Bogaz fronts; lighter and a little cooler = pale limestone (not on Low: no sun shadows there, the fronts are sunlit).
const SUNSET_STONE: Vector3 = Vector3(1.2, 1.27, 1.38)
## Night look (ns_kit is shared with Taksim: its defaults are the old values, Nisantasi sets its own in the track scene).
@export var wash_strength: float = 0.5   ## in-ground uplight on the pier feet
@export var window_emission: float = 2.6
@export var shop_emission: float = 2.6
@export var shop_emission_day: float = 0.55
@export var shop_depth_m: float = 4.5   ## 3 m read as a card on the glass from the race camera (lane D 2026-12-08)
@export var night_stone_mul: Vector3 = Vector3(0.62, 0.6, 0.58)
@export var day_stone_mul: Vector3 = Vector3.ONE   ## Nisantasi: the pale palette clipped to one white in the sun
## Shop window room cards (2x2 atlas, any texture path; empty: the kit's own ns_boutique_cards.png) and their albedo
## factor: a photo card reads as itself through the emission, the sun on the albedo only washed it out.
@export var shop_cards: String = ""
@export var shop_albedo: float = 1.0
## > 0: the fascia lettering (M_SignText of LOD0) stays from the LOD0 end to here; LOD1 boards carry no text.
@export var sign_end_m: float = 0.0

## > 0: kit blocks go to the impostor from here, and the track's far-LOD switch with them (Taksim: every first-row
## building is a kit block, so the builder's lod1_end_m can follow; 100 m keeps its High start grid under 450k).
@export var lod1_end_cap_m: float = 0.0
## Shop windows as a parallax room (ns_facade shop_room): the Nisantasi kit lays one 2x2 card quadrant per window.
@export var shop_room: bool = false
## Window grid on the blank side walls where a block ends or steps past its neighbour (ns_facade side_windows).
@export var side_windows: bool = false
## Per-building stone tone (ns_facade stone_vary, 0 = off): a row of one pale cream read flat by day.
@export var stone_vary: float = 0.0
## Night uplight wash up the street fronts (ns_facade front_glow, 0 = off): the upper storeys read black over the boutiques.
@export var front_glow: float = 0.0
## Awning colour per kit block kind (cycled by kit id); empty: one burgundy for all.
@export var awning_palette: PackedColorArray = []

var replaced_first: int = 0   ## for the capture log and tests
var replaced_second: int = 0
var replaced_far: int = 0     ## far LOD batches of the builder that now draw the impostor box
var _mats: Dictionary = {}    ## surface name (+ variant for impostors) -> ShaderMaterial / StandardMaterial3D
var _night: float = 1.0
var _low: bool = false        ## Low preset: the photo layer reads one detail sample, no streaks
var _imp_near: float = 0.0   ## impostor near discard (m): the LOD1 end less a margin


func _ready() -> void:
	var track: Node = get_parent()
	var city: CityBuilder = track as CityBuilder
	if city != null and city.spread_build and not city.is_built:
		city.helper_holds += 1  # no helper starts before the kit is done: the Taksim dressing reads this kit's meshes (CityBuilder.when_due)
		await city.built
		await _build_kit(track)
		if is_instance_valid(city):
			city.helper_holds -= 1
			city.check_helpers_done()
		return
	if not track.is_node_ready():
		await track.ready
	await _build_kit(track)


## A spread build gives the frame back inside the loops (about 300 to 450 ms in one piece before); a plain one never suspends.
func _pause() -> bool:
	await CityBuilder.helper_pause(self)
	return not is_inside_tree()


func _build_kit(track: Node) -> void:
	var kit: Variant = JSON.parse_string(FileAccess.get_file_as_string(kit_json))
	if not kit is Dictionary or not (kit as Dictionary).has(map_key):
		push_warning("NisantasiKit: no %s in %s" % [map_key, kit_json])
		return
	var variants: Dictionary = (kit as Dictionary)[map_key]
	var tod: String = String(track.get("time_of_day"))
	_night = 1.0 if tod == "night" else (0.12 if tod == "sunset" else 0.0)  # sunset 0.4 until 2026-12-14: the uplight wash painted the stone amber
	var low: bool = Settings.get_preset_id() == "low"
	_low = low
	var night: bool = _night >= 1.0
	var e0: float = float(track.get("lod0_end_m"))
	# Primitive budget (High <= 450k, Low <= 230k with the Taksim crowd): the start grid sees a dozen kit blocks, and
	# two-variant blocks are ~16k at LOD0; LOD1 keeps the cornices, arches and balconies from there on.
	e0 = minf(e0, 25.0 if low else 22.0)
	var e1: float = float(track.get("lod1_end_m"))
	if lod1_end_cap_m > 0.0 and e1 > lod1_end_cap_m:
		e1 = lod1_end_cap_m
		track.set("lod1_end_m", e1)   # read live by CityBuilder.update_far_lod
	_imp_near = maxf(e1 - 15.0, 0.0)
	var meshes: Dictionary = {}  # asset -> {lod0, lod1, imp}
	for asset: String in variants.keys():
		var v: Dictionary = variants[asset]
		var parts: Array = v["parts"] if v.has("parts") else [{"kit": v["kit"]}]
		meshes[asset] = {}
		for lod: String in ["lod0", "lod1", "imp"]:
			if await _pause():
				return
			meshes[asset][lod] = _composed(parts, "_" + lod)
		meshes[asset]["sign"] = _only(meshes[asset]["lod0"], "M_SignText") if sign_end_m > e0 else null
	var first: Node = track.find_child("FirstRow", true, false)
	var second: Node = track.find_child("SecondRow", true, false)
	var far: Node = track.find_child("LOD2_Batches", true, false)
	if first != null:
		for b: Node in first.get_children():
			if await _pause():
				return
			var asset: String = _asset_of(String(b.name), variants)
			if asset == "" or not b is Node3D:
				continue
			for c: Node in b.find_children("*", "MeshInstance3D", true, false):
				(c as MeshInstance3D).visible = false   # the occluder and the builder's collider entry stay
			var xf: Transform3D = (b as Node3D).global_transform
			var m: Dictionary = meshes[asset]
			# LOD0 casts no shadow: a shadows-only LOD1 copy does (about a quarter of the triangles in the shadow pass).
			# At night only the street lights cast, and a facade's own shadow in them is not worth the omni shadow passes.
			_inst("%s_LOD0" % b.name, m["lod0"], xf, 0.0, e0, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
			if not night:
				_inst("%s_SHADOW" % b.name, m["lod1"], xf, 0.0, e0, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
			_inst("%s_LOD1" % b.name, m["lod1"], xf, e0, e1, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if low or night else GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
			if m["sign"] != null:
				_inst("%s_SIGN" % b.name, m["sign"], xf, e0, sign_end_m, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
			replaced_first += 1
	# Beyond LOD1 the builder's own far batches take over (one MultiMesh per asset and chunk, instances picked per
	# building by distance): their mesh becomes the impostor box, so the far row stays a handful of draws.
	if far != null:
		for mm: Node in far.get_children():
			if await _pause():
				return
			var asset: String = _asset_of(String(mm.name), variants)
			if asset == "" or not mm is MultiMeshInstance3D:
				continue
			var mmi: MultiMeshInstance3D = mm
			var lod2: Dictionary = track.call("_find_mesh", track.call("_prototype", track.call("_bld_path", asset), asset), "LOD2")
			var rel: Transform3D = lod2.get("xf", Transform3D.IDENTITY)
			mmi.multimesh.mesh = _far(_moved((meshes[asset] as Dictionary)["imp"], rel.affine_inverse()))
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			replaced_far += 1
	if second != null:
		var xfs: Dictionary = {}  # asset -> Array[Transform3D]
		for mm: Node in second.get_children():
			if await _pause():
				return
			var asset: String = _asset_of(String(mm.name), variants)
			if asset == "" or not mm is MultiMeshInstance3D:
				continue
			var mmi: MultiMeshInstance3D = mm
			mmi.visible = false
			if not xfs.has(asset):
				xfs[asset] = []
			for i: int in mmi.multimesh.instance_count:
				(xfs[asset] as Array).append(mmi.global_transform * mmi.multimesh.get_instance_transform(i))
				if (i & 511) == 511 and await _pause():
					return
		for asset: String in xfs.keys():
			if await _pause():
				return
			var arr: Array = xfs[asset]
			var mmesh := MultiMesh.new()
			mmesh.transform_format = MultiMesh.TRANSFORM_3D
			mmesh.mesh = (meshes[asset] as Dictionary)["imp"]
			mmesh.instance_count = arr.size()
			for i: int in arr.size():
				mmesh.set_instance_transform(i, arr[i])
				if (i & 511) == 511 and await _pause():
					return
			var node := MultiMeshInstance3D.new()
			node.name = "%s_SecondRow" % asset
			node.multimesh = mmesh
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(node)
			replaced_second += arr.size()
	var hidden_signs: int = 0
	var props: Node = track.find_child("Props", true, false)
	if props != null:
		for n: Node in props.get_children():
			for pre: String in hide_prop_prefixes:
				if String(n.name).begins_with(pre) and n is GeometryInstance3D:
					(n as GeometryInstance3D).visible = false
					hidden_signs += 1
	print("[NisantasiKit] %s: hidden sign batches %d" % [kit_json.get_file(), hidden_signs])
	print("[NisantasiKit] first row %d, far batches %d, second row %d, preset %s, LOD0 to %.0f m, LOD1 to %.0f m" % [replaced_first, replaced_far, replaced_second, Settings.get_preset_id(), e0, e1])


## "bld_ns_a1r_007" / "bld_ns_a1r_LOD2_03" / "bld_ns_a1r_LOD2" -> "bld_ns_a1r" when it is a kit variant. The Nisantasi
## layout places the plain kinds (bld_ns_a1 ...) since the lane D rebuild: they take their relief variant's kit block, else
## the old blocks with flat orange shop cards stayed on the whole lap (capture log "first row 0", 2026-12-11).
func _asset_of(node_name: String, variants: Dictionary) -> String:
	for asset: String in variants.keys():
		if node_name == asset or node_name.begins_with(asset + "_"):
			return asset
		var plain: String = asset.trim_suffix("r")
		if plain != asset and (node_name == plain or node_name.begins_with(plain + "_")):
			return asset
	for old: String in aliases.keys():
		if variants.has(aliases[old]) and (node_name == old or node_name.begins_with(old + "_")):
			return String(aliases[old])
	return ""


## The far batch instances carry the old LOD2 node's offset (building xf * rel); the impostor box is authored at the
## building origin, so it is moved by rel's inverse once (identity for the current GLBs: then the mesh is shared).
func _moved(mesh: Mesh, xf: Transform3D) -> Mesh:
	if xf.is_equal_approx(Transform3D.IDENTITY):
		return mesh
	var out := ArrayMesh.new()
	for i: int in mesh.get_surface_count():
		var mdt := MeshDataTool.new()
		mdt.create_from_surface(mesh as ArrayMesh, i)
		for v: int in mdt.get_vertex_count():
			mdt.set_vertex(v, xf * mdt.get_vertex(v))
			mdt.set_vertex_normal(v, (xf.basis * mdt.get_vertex_normal(v)).normalized())
		mdt.commit_to_surface(out)
		out.surface_set_material(i, mesh.surface_get_material(i))
	return out


## Far batch copy of an impostor mesh whose materials draw nothing nearer than _imp_near: the builder picks far
## instances on a throttle, so after a camera cut a near block can stay on its impostor for a beat (a flat lit box at
## arm's length on Low). The second row keeps the plain materials: it is meant to be seen up close.
func _far(mesh: Mesh) -> Mesh:
	var out: ArrayMesh = (mesh as ArrayMesh).duplicate(false)
	for i: int in out.get_surface_count():
		var mat: Material = out.surface_get_material(i)
		if mat is ShaderMaterial and _imp_near > 0.0:
			if not _mats.has(mat):
				var c: ShaderMaterial = mat.duplicate()
				c.set_shader_parameter("near_discard_m", _imp_near)
				_mats[mat] = c
			out.surface_set_material(i, _mats[mat])
	return out


func _inst(nm: String, mesh: Mesh, xf: Transform3D, begin: float, end: float, shadow: GeometryInstance3D.ShadowCastingSetting) -> void:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	mi.visibility_range_begin = begin
	mi.visibility_range_end = end
	mi.cast_shadow = shadow
	add_child(mi)
	mi.global_transform = xf


## The surfaces of a mesh that use one kit material (null if none): the fascia lettering on its own past LOD0.
func _only(mesh: Mesh, mat_name: String) -> Mesh:
	var out := ArrayMesh.new()
	for i: int in mesh.get_surface_count():
		if mesh.surface_get_material(i) == _mats.get(mat_name):
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(i))
			out.surface_set_material(out.get_surface_count() - 1, mesh.surface_get_material(i))
	out.custom_aabb = mesh.get_aabb()   # visibility range is measured to the AABB centre: the block's, so no gap after LOD0
	return out if out.get_surface_count() > 0 else null


## One mesh per LOD for an old block: a single kit block as is, or several side by side (x, scaled sx along the front
## and sz in depth to the old footprint), merged per material so a two-part block costs the draws of one.
func _composed(parts: Array, suffix: String) -> Mesh:
	var p0: Dictionary = parts[0]
	if parts.size() == 1 and not p0.has("sx"):
		return _mesh(String(p0["kit"]) + suffix, String(p0["kit"]).get_file())
	var groups: Dictionary = {}   # material -> SurfaceTool
	var order: Array = []
	for pi: int in parts.size():
		var p: Dictionary = parts[pi]
		var k: String = String(p["kit"])
		var src: Mesh = _mesh(k + suffix, k.get_file())
		var xf := Transform3D(Basis.from_scale(Vector3(float(p.get("sx", 1.0)), 1.0, float(p.get("sz", 1.0)))), Vector3(float(p.get("x", 0.0)), 0.0, 0.0))
		for i: int in src.get_surface_count():
			var mat: Material = src.surface_get_material(i)
			if not groups.has(mat):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				groups[mat] = st
				order.append(mat)
			# UV2.x = part index: ns_facade gives each part of a merged block its own plaster colour and dirt
			var arr: Array = src.surface_get_arrays(i)
			var uv2 := PackedVector2Array()
			uv2.resize((arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
			uv2.fill(Vector2(float(pi), 0.0))
			arr[Mesh.ARRAY_TEX_UV2] = uv2
			var one := ArrayMesh.new()
			one.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			(groups[mat] as SurfaceTool).append_from(one, 0, xf)
	var out := ArrayMesh.new()
	for mat: Material in order:
		(groups[mat] as SurfaceTool).commit(out)
		out.surface_set_material(out.get_surface_count() - 1, mat)
	return out


## First mesh of a kit GLB, its surfaces bound to this district's materials by name.
func _mesh(file: String, kit_id: String) -> Mesh:
	var scene: PackedScene = load(KIT_DIR + file + ".glb")
	var root: Node = scene.instantiate()
	var src: Mesh = null
	for n: Node in root.find_children("*", "MeshInstance3D", true, false):
		src = (n as MeshInstance3D).mesh
		break
	root.free()
	var mesh: ArrayMesh = src.duplicate(true) as ArrayMesh
	for s: int in mesh.get_surface_count():
		var nm: String = mesh.surface_get_material(s).resource_name if mesh.surface_get_material(s) != null else ""
		mesh.surface_set_material(s, _material(nm, kit_id))
		if side_windows and nm == "M_NS_Wall":   # its own wall material per kit block: flank windows stop under this eave
			(mesh.surface_get_material(s) as ShaderMaterial).set_shader_parameter("top_m", mesh.get_aabb().end.y)
	return mesh


func _tex(file: String) -> Texture2D:
	return load(TEX + file) as Texture2D


func _shader_mat(albedo: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("albedo_tex", _tex(albedo))
	m.set_shader_parameter("night", _night)
	m.set_shader_parameter("wash_strength", wash_strength)
	m.set_shader_parameter("side_windows", side_windows)
	m.set_shader_parameter("stone_vary", stone_vary)
	m.set_shader_parameter("front_glow", front_glow)
	return m


## Photo layer of ns_facade (1 stone trim, 2 plaster wall, 3 impostor): CC0 scans in kit/textures/photo.
func _photo(sm: ShaderMaterial, mode: int) -> void:
	sm.set_shader_parameter("photo_mode", mode)
	sm.set_shader_parameter("photo_low", _low)
	if mode < 3:
		sm.set_shader_parameter("detail_tex", _tex("photo/ns_photo_detail.png"))
		sm.set_shader_parameter("streak_tex", _tex("photo/ns_photo_streaks.png"))


func _material(nm: String, kit_id: String) -> Material:
	var per_kit: bool = nm == "M_NS_Impostor" or (nm == "M_NS_Awning" and not awning_palette.is_empty()) or (nm == "M_NS_Wall" and side_windows)
	var key: String = nm + ("|" + kit_id if per_kit else "")
	if _mats.has(key):
		return _mats[key]
	var m: Material
	match nm:
		"M_NS_Trim":
			var sm := _shader_mat("ns_trim_basecolor.png")
			sm.set_shader_parameter("normal_tex", _tex("ns_trim_normal.png"))
			sm.set_shader_parameter("orm_tex", _tex("ns_trim_orm.png"))
			sm.set_shader_parameter("use_normal", true)
			sm.set_shader_parameter("use_orm", true)
			sm.set_shader_parameter("use_vertex_colour", true)
			sm.set_shader_parameter("normal_depth", 1.6)
			sm.set_shader_parameter("albedo_mul", _stone_mul())
			_photo(sm, 1)
			m = sm
		"M_NS_Wall":
			var sm := _shader_mat("ns_wall_basecolor.png")
			sm.set_shader_parameter("normal_tex", _tex("ns_wall_normal.png"))
			sm.set_shader_parameter("use_normal", true)
			sm.set_shader_parameter("use_vertex_colour", true)
			sm.set_shader_parameter("normal_depth", 1.4)
			sm.set_shader_parameter("albedo_mul", _stone_mul())
			_photo(sm, 2)
			m = sm
		"M_WindowAtlas":
			var sm := _shader_mat("ns_window_atlas_basecolor.png")
			sm.set_shader_parameter("emission_tex", _tex("ns_window_atlas_emission.png"))
			sm.set_shader_parameter("emission_energy", window_emission)
			sm.set_shader_parameter("roughness", 0.12)
			sm.set_shader_parameter("albedo_mul", Vector3(0.55, 0.55, 0.6))
			m = sm
		"M_ShopInterior":
			var cards: Texture2D = load(shop_cards) as Texture2D if shop_cards != "" else _tex("ns_boutique_cards.png")
			var sm := _shader_mat("ns_boutique_cards.png")
			sm.set_shader_parameter("albedo_tex", cards)
			sm.set_shader_parameter("emission_tex", cards)
			sm.set_shader_parameter("albedo_mul", Vector3.ONE * shop_albedo)
			sm.set_shader_parameter("emission_energy", shop_emission)
			sm.set_shader_parameter("emission_day", shop_emission_day)
			sm.set_shader_parameter("roughness", 0.1)
			sm.set_shader_parameter("shop_room", shop_room)   # parallax room behind the glass (ns_facade)
			sm.set_shader_parameter("shop_warm", Vector3(1.08, 0.97, 0.84))   # ~3200 K boutique light
			sm.set_shader_parameter("shop_depth_m", shop_depth_m)
			m = sm
		"M_NS_Impostor":
			var sm := _shader_mat("%s_imp_basecolor.png" % kit_id)
			sm.set_shader_parameter("normal_tex", _tex("%s_imp_normal.png" % kit_id))
			sm.set_shader_parameter("emission_tex", _tex("%s_imp_emission.png" % kit_id))
			sm.set_shader_parameter("use_normal", true)
			sm.set_shader_parameter("emission_energy", 2.2)
			_photo(sm, 3)
			m = sm
		"M_NS_IronCard", "M_NS_Flowers":   # Beyoglu set: alpha-tested cards (scroll railing, planting)
			var st := StandardMaterial3D.new()
			st.albedo_texture = _tex("ns_iron_scroll.png" if nm == "M_NS_IronCard" else "ns_flowers.png")
			st.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			st.alpha_scissor_threshold = 0.5
			st.cull_mode = BaseMaterial3D.CULL_DISABLED
			st.roughness = 0.5 if nm == "M_NS_IronCard" else 0.8
			st.metallic = 0.6 if nm == "M_NS_IronCard" else 0.0
			m = st
		"M_NS_Roof":
			m = _std(Color(0.16, 0.17, 0.19), 0.45, 0.7)
		"M_NS_Awning":   # canvas lit through from the shop below at night: a deep red glow, not a sign
			var col: Color = Color(0.16, 0.025, 0.04)
			if not awning_palette.is_empty():   # one colour per kit kind: the concept mixes burgundy and black canvas
				var code: int = Array(kit_id.to_utf8_buffer()).reduce(func(acc: int, ch: int) -> int: return acc + ch, 0)   # a1..a4 run on
				col = awning_palette[code % awning_palette.size()]
			var black: bool = col.r < col.g * 2.0   # no red cast: black canvas
			var st := _std(col, 0.6 if black else 0.85, 0.0)
			st.emission_enabled = _night > 0.0
			# concept: deep burgundy, the shop light only warms its underside; black canvas keeps a dim warm sheen, not a cut-out
			st.emission = Color(0.36, 0.3, 0.26) if black else Color(0.55, 0.12, 0.16)
			st.emission_energy_multiplier = 0.12 * _night
			m = st
		"M_SignText":
			var st := _std(Color(0.75, 0.6, 0.38), 0.35, 1.0)
			st.emission_enabled = _night > 0.0
			st.emission = Color(1.0, 0.8, 0.5)
			st.emission_energy_multiplier = 0.6 * _night
			m = st
		_:
			m = _std(Color(0.02, 0.02, 0.022), 0.4, 0.5)   # M_Frame (with SignBand and Metal_Painted merged in)
	_mats[key] = m
	return m


# The district's shop and lamp lights were tuned for the dark old blocks: pale stone reads blown out under them at night.
func _stone_mul() -> Vector3:
	if _night >= 1.0:
		return night_stone_mul
	return day_stone_mul * SUNSET_STONE if _night > 0.0 and not _low else day_stone_mul


func _std(c: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

extends "res://tests/test_case.gd"
## Shared district tech (S1 wet road, S2 interior mapping): the shaders compile and keep their contracts, the High and
## Low paths keep their texture-read budgets, and the eight room atlases ship. Looks are checked by capture, not here.

const INTERIOR: String = "res://shaders/interior_mapping.gdshader"
const ROAD: String = "res://shaders/wet_asphalt.gdshader"
const ROOMS: Array[String] = ["cafe", "boutique", "bakery", "workshop", "office_lobby", "kiosk", "barber", "florist"]


func _source(path: String) -> String:
	var sh := load(path) as Shader
	return sh.code if sh != null else ""


func test_interior_shader_compiles() -> void:
	var sh := load(INTERIOR) as Shader
	check(sh != null, "interior_mapping.gdshader loads")
	if sh == null:
		return
	var names: PackedStringArray = []
	for u: Dictionary in sh.get_shader_uniform_list():
		names.append(String(u["name"]))
	for key: String in ["room_atlas", "room_depth_m", "parallax", "night", "lit", "mirror_strength"]:
		check(names.has(key), "interior_mapping has uniform %s" % key)


func test_interior_low_path_one_atlas_read() -> void:
	# Low (parallax 0) and High (parallax 1) both read the room atlas exactly once per fragment: no ray march, no loop.
	var code: String = _source(INTERIOR)
	var frag: String = code.substr(code.find("void fragment()"))
	check(frag.count("texture(room_atlas") == 1, "interior fragment has exactly one room atlas read")
	check(frag.contains("parallax > 0.5"), "parallax gate selects the ray path; Low takes the flat branch")
	check(not frag.contains("for ("), "interior fragment has no loop")


func test_room_camera_axes_match_blender() -> void:
	var code := _source(INTERIOR)
	check(code.contains("vec2(hit.y / size.y, depth01)"), "side camera projects height along image X")
	check(code.contains("off != OFF_SIDE"), "mirroring must not turn side shelves upside down")
	check(code.contains("r.y > 0.0 ? 1.0 - depth01 : depth01"), "floor and ceiling face opposite directions")


func test_road_planar_is_nine_vertical_taps() -> void:
	# High planar mirror: a 9-tap vertical kernel, taps at most 2 texels apart (vertical_streak > 0), the old 12-tap disk as the fallback (vertical_streak
	# <= 0), and the 3-tap light streak. Three texture() reads in the source.
	var code: String = _source(ROAD)
	var start: int = code.find("if (planar_enabled > 0.5)")
	var stop: int = code.find("} else if (sheen_strength")
	check(start >= 0 and stop > start, "planar block located")
	if start < 0 or stop <= start:
		return
	var planar: String = code.substr(start, stop - start)
	check(planar.contains("for (int i = -4; i <= 4; i++)"), "planar mirror samples 9 vertical taps, at most 2 texels apart")
	# The 12-tap disk must sit in the else branch of the vertical_streak test, not anywhere in the block.
	var gate: int = planar.find("if (vertical_streak > 0.0)")
	var fallback: int = planar.find("} else {")
	var disk: int = planar.find("i < 12")
	check(gate >= 0 and fallback > gate and disk > fallback, "12-tap disk is the else branch of vertical_streak > 0.0 (fallback)")
	check(planar.count("texture(planar_reflection") == 3, "planar block: 9-tap, 12-tap fallback and 3 streak reads in the source")
	check(planar.contains("mix(2.4, 0.45, puddle)"), "puddles get a short vertical kernel")


func test_road_low_path_has_no_new_fetch() -> void:
	# Low path = the road fragment outside the High planar mirror block. The roughness break-up is procedural (vnoise), so
	# the Low path reads albedo x2, normal x2 (the second, coarser read only on a Low wet night), roughness x2 and ao
	# (7 texture()); the 7-tap street picture lookup is gone (2026-12-11), so a Low wet night reads 6 textures fewer.
	var code: String = _source(ROAD)
	var frag: String = code.substr(code.find("void fragment()"))
	check(frag.contains("breakup"), "damp road has a world-space roughness break-up")
	var start: int = frag.find("if (planar_enabled > 0.5)")
	var stop: int = frag.find("} else if (sheen_strength")
	var low: String = frag
	if start >= 0 and stop > start:
		low = frag.substr(0, start) + frag.substr(stop)
	check(low.count("texture(") == 7, "Low path (outside the planar mirror) reads 7 texture()")
	check(low.count("textureLod(") == 0, "Low path reads no textureLod(): the street picture is not mirrored")


func test_room_atlases_ship() -> void:
	for room: String in ROOMS:
		check(FileAccess.file_exists("res://assets/world/interiors/%s.png" % room), "room atlas %s.png ships" % room)


func test_room_atlases_have_mipmaps() -> void:
	# The gutter (8 px) only protects mip levels up to 8 px when the imported texture actually has mipmaps.
	for room: String in ROOMS:
		var imp: String = FileAccess.get_file_as_string("res://assets/world/interiors/%s.png.import" % room)
		check(imp.contains("mipmaps/generate=true"), "room atlas %s.png.import generates mipmaps" % room)


func test_maslak_window_group_uses_room() -> void:
	var src: String = FileAccess.get_file_as_string("res://world/street_fronts/photo_fronts.gd")
	check(src.contains("\"room\": \"boutique\""), "Maslak shop windows use the boutique interior")
	check(src.contains("res://shaders/interior_mapping.gdshader"), "PhotoFronts loads the interior shader")

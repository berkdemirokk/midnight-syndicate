extends "res://tests/test_case.gd"
## Road look: the wet asphalt shader keeps its wet uniforms and gains the daylight detail uniform, and the
## road material built by MaterialLibrary binds it. The grain and patches are shader maths, checked by capture.

const SHADER: String = "res://shaders/wet_asphalt.gdshader"


func test_asphalt_shader_uniforms() -> void:
	var sh := load(SHADER) as Shader
	check(sh != null, "wet_asphalt shader loads")
	if sh == null:
		return
	var names: PackedStringArray = []
	for u: Dictionary in sh.get_shader_uniform_list():
		names.append(String(u["name"]))
	for key: String in ["wetness", "puddle_level", "rain_intensity", "tint", "planar_enabled", "planar_vp", "tile_metres", "dry_detail"]:
		check(names.has(key), "wet_asphalt keeps or gains uniform %s" % key)


func test_road_material_binds_daylight_detail() -> void:
	var m := MaterialLibrary.get_material("M_Asphalt") as ShaderMaterial
	check(m != null, "M_Asphalt builds a ShaderMaterial")
	if m == null:
		return
	check(m.shader != null and m.shader.resource_path == SHADER, "M_Asphalt uses wet_asphalt.gdshader")
	check(m.get_shader_parameter("albedo_tex") != null, "M_Asphalt has the albedo texture")
	check(m.get_shader_parameter("normal_tex") != null, "M_Asphalt has the normal texture")
	var dd: Variant = m.get_shader_parameter("dry_detail")
	# Unset means the shader default (1.0); when set it must stay in range.
	check(dd == null or (float(dd) >= 0.0 and float(dd) <= 1.0), "dry_detail within 0..1")


func test_wet_reflection_blur_follows_roughness() -> void:
	# The planar mirror is blurred by the road's own roughness (puddle sharp, damp asphalt soft), not by a fixed comb of
	# 7 vertical + 4 sideways taps, and only lights brighter than reflection_streak_threshold stretch into streaks.
	var sh := load(SHADER) as Shader
	if sh == null:
		check(false, "wet_asphalt shader loads")
		return
	# The headless rendering server reports no uniform defaults, so the default is read from the source.
	var re := RegEx.create_from_string("uniform float reflection_streak_threshold[^=]*= *([0-9.]+)")
	var m := re.search(sh.code)
	check(m != null and is_equal_approx(m.get_string(1).to_float(), 0.8), "reflection_streak_threshold exists, default 0.8 luminance")
	var code: String = sh.code
	var planar: String = code.substr(code.find("if (planar_enabled > 0.5)"), code.find("} else if (sheen_strength") - code.find("if (planar_enabled > 0.5)"))
	check(not planar.contains("for (int i = -3; i <= 3; i++)"), "planar block drops the fixed 7-tap vertical comb")
	check(planar.contains("blur_r") and planar.contains("rough"), "planar blur radius comes from roughness")
	check(planar.contains("reflection_streak_threshold"), "streak gated by the luminance threshold")


func test_speed_streak_feed() -> void:
	# The asphalt streaks along the road with speed: nothing up to 65 km/h, full at 162, never with reduced motion off. The
	# race writes the shared road materials in steps, not every frame, and leaves them at rest.
	var before: String = Settings.reduced_motion
	Settings.reduced_motion = "high"
	check(RaceScene.road_streak_for(0.0) == 0.0 and RaceScene.road_streak_for(60.0) == 0.0, "no streak up to 60 km/h")
	var mid: float = RaceScene.road_streak_for(130.0)
	check(mid > 0.55 and mid < 0.95, "about three quarters at 130 km/h (half of it until the evening of 2026-12-14), got %.2f" % mid)
	check(RaceScene.road_streak_for(200.0) == 1.0, "full at 200 km/h")
	check(RaceScene.road_streak_for(170.0) - RaceScene.road_streak_for(120.0) > 0.35, "120 and 170 km/h must not give the same road")
	check(RaceScene.road_streak_for(120.0, true) > RaceScene.road_streak_for(120.0) + 0.2, "burning nitro makes the road rush more")
	Settings.reduced_motion = "off"
	check(RaceScene.road_streak_for(200.0) == 0.0 and RaceScene.road_streak_for(200.0, true) == 0.0, "reduced motion off: no streak")
	Settings.reduced_motion = before
	var race := RaceScene.new()
	var road := ShaderMaterial.new()
	road.shader = load(SHADER) as Shader
	race._road_mats.append(road)
	race._set_road_streak(0.5)
	check(is_equal_approx(float(road.get_shader_parameter("speed_streak")), 0.5 * RaceScene.ROAD_STREAK_GAIN), "the road material gets the streak, at the calmer strength")
	race._set_road_streak(0.505)
	check(is_equal_approx(float(road.get_shader_parameter("speed_streak")), 0.5 * RaceScene.ROAD_STREAK_GAIN), "a change under the 2 % step is not written")
	race._set_road_streak(0.0)
	check(is_equal_approx(float(road.get_shader_parameter("speed_streak")), 0.0), "back to rest")
	race.free()

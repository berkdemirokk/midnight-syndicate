extends "res://tests/test_case.gd"
## Night road sheen (wet_asphalt.gdshader sheen_strength, TimeOfDay.road_sheen): the Low preset has no planar mirror,
## so the night road gets a cheap sky sheen instead of reading black. Day and sunset stay at 0, night restores it.

const ASPHALT_SHADER: String = "res://shaders/wet_asphalt.gdshader"


func _road() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.resource_name = "M_Asphalt"
	m.shader = load(ASPHALT_SHADER) as Shader
	m.set_shader_parameter("wetness", 1.0)
	return m


func test_sheen_per_hour() -> void:
	var road: ShaderMaterial = _road()
	TimeOfDay.preset("day").tune_material(road)
	check(float(road.get_shader_parameter("sheen_strength")) == 0.0, "day: no sheen")
	TimeOfDay.preset("sunset").tune_material(road)
	check(float(road.get_shader_parameter("sheen_strength")) == 0.0, "sunset: no sheen (orange water road)")
	TimeOfDay.preset("night").tune_material(road)
	check_range(float(road.get_shader_parameter("sheen_strength")), 0.3, 1.5, "night: sheen on")


func test_sheen_shader_has_no_texture_read() -> void:
	var f: FileAccess = FileAccess.open(ASPHALT_SHADER, FileAccess.READ)
	var src: String = f.get_as_text()
	var tail: String = src.substr(src.find("else if (sheen_strength"))
	check(tail.find("texture(") == -1, "sheen branch reads no texture (cheap path)")
	# The Low night baked reflection is the only read on that path: one panorama lookup (5 taps in a loop), no mirror.
	check(tail.count("textureLod(pano_reflection") == 1 and tail.count("textureLod(") == 1, "pano reflection: one lookup, nothing else")
	check(tail.find("planar_reflection") == -1, "no planar mirror read without the mirror")


## RaceScene binds the night street picture only on Low at night with a wet road (TimeOfDay.road_wetness).
func test_low_night_pano_binding() -> void:
	var src: String = FileAccess.get_file_as_string("res://race/race_scene.gd")
	check(src.contains("_apply_low_road_pano(preset_id == \"low\")"), "the no-mirror branch binds the pano on Low only")
	check(src.contains("on = on and tod.is_night() and tod.road_wetness > 0.0"), "night and wet only")

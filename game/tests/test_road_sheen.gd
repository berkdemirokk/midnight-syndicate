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

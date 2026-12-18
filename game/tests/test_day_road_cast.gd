extends "res://tests/test_case.gd"
## Warm sun on dry asphalt (TimeOfDay.dry_road_cast, sun_neutral). An albedo cast also multiplies the shade: the full 0.89/1.01/1.44
## cast turned building-shaded day asphalt navy, a weaker one left the sunlit road khaki (A/B 2026-12-11). By day the albedo only loses the scan's own
## olive tint and the sun's warmth is cancelled in the direct light only (wet_asphalt.gdshader light()); night and sunset keep the old cast.

const ASPHALT_SHADER: String = "res://shaders/wet_asphalt.gdshader"


func _road(hour: String, track: String = "") -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.resource_name = "M_Asphalt"
	m.shader = load(ASPHALT_SHADER) as Shader
	var t: TimeOfDay = TimeOfDay.preset(hour)
	if track != "":
		t = t.for_track("res://world/%s/%s.tscn" % [track, track])
	t.tune_material(m)
	return m


func test_night_and_sunset_keep_the_authored_cast() -> void:
	for id: String in ["sunset", "night"]:
		var m: ShaderMaterial = _road(id)
		check((m.get_shader_parameter("dry_cast") as Vector3) == TimeOfDay.DRY_CAST_NIGHT, id + " keeps the authored albedo cast")
		check(float(m.get_shader_parameter("sun_neutral")) == 0.0, id + " does not neutralise the sun")
		check((m.get_shader_parameter("bounce_fill") as Vector3) == Vector3.ZERO, id + " has no bounce fill")


func test_day_cancels_the_sun_in_the_direct_light_only() -> void:
	for track: String in ["", "istanbul_maslak", "istanbul_bogaz", "istanbul_galata", "istanbul_nisantasi", "istanbul_dolapdere", "istanbul_taksim"]:
		var m: ShaderMaterial = _road("day", track)
		var c: Vector3 = m.get_shader_parameter("dry_cast")
		check_range(c.x * 0.2126 + c.y * 0.7152 + c.z * 0.0722, 0.99, 1.01, track + ": the albedo cast keeps the brightness")
		check_range(c.z / c.x, 1.05, 1.26, track + ": albedo cast blue/red (the full 1.62 turned the shade navy, none left the scan's olive)")
		check_range(float(m.get_shader_parameter("sun_neutral")), 0.5, 1.0, track + ": sun_neutral")
		check_range((m.get_shader_parameter("bounce_fill") as Vector3).x, 0.2, 1.0, track + ": bounce fill lifts the shade")


func test_day_setts_are_rough_and_nothing_else_is() -> void:
	var setts := ShaderMaterial.new()
	setts.resource_name = "M_Cobble"
	setts.shader = load(ASPHALT_SHADER) as Shader
	TimeOfDay.preset("day").for_track(EventCatalog.TRACK_GALATA).tune_material(setts)
	check(float(setts.get_shader_parameter("sett_weathering")) > 0.0, "Galata breaks up the repeating stone scan")
	TimeOfDay.preset("night").tune_material(setts)
	check(float(setts.get_shader_parameter("sett_weathering")) == 0.0, "no weathering left after a track change")
	TimeOfDay.preset("day").for_track("res://world/istanbul_taksim/istanbul_taksim.tscn").tune_material(setts)
	check_range(float(setts.get_shader_parameter("dry_rough_min")), 0.5, 0.8, "dry day setts roughness floor (the sun glare was the smooth stone)")
	check(float(_road("day", "istanbul_taksim").get_shader_parameter("dry_rough_min")) == 0.0, "day asphalt keeps its own roughness")
	for id: String in ["sunset", "night"]:
		TimeOfDay.preset(id).tune_material(setts)
		check(float(setts.get_shader_parameter("dry_rough_min")) == 0.0, id + " setts keep the authored roughness")


func test_shader_declares_the_direct_light_pass() -> void:
	var sh: Shader = load(ASPHALT_SHADER) as Shader
	var names: Array[String] = []
	for p: Dictionary in sh.get_shader_uniform_list():
		names.append(String(p["name"]))
	check("sun_neutral" in names and "dry_cast" in names and "dry_rough_min" in names and "bounce_fill" in names, "wet_asphalt declares sun_neutral, dry_cast, dry_rough_min and bounce_fill")
	check(sh.code.contains("void light()"), "wet_asphalt has its own light() for the sun-only correction")

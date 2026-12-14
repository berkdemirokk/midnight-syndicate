extends "res://tests/test_case.gd"
## Road tone (TimeOfDay.ROAD_TONE, ROAD_PAINT, road_specular; wet_asphalt.gdshader albedo_scale; MaterialLibrary.KERB_TONE).
## The asphalt brightness is a linear float per hour, preset class and track. It used to be a multiplier written into the
## source_color `tint` uniform, which Godot converts from sRGB to linear: 1.2 became x1.52 and the day road read as pale
## concrete. Night must look exactly as it did, so the old formula is kept here as the reference.

const ASPHALT_SHADER: String = "res://shaders/wet_asphalt.gdshader"
const PAVING_SHADER: String = "res://shaders/paving.gdshader"
const ROAD_JSON: String = "res://assets/world/city_01/road/materials.json"
const HOURS: PackedStringArray = ["day", "sunset", "night"]
const PRESETS: PackedStringArray = ["low", "medium", "high"]
const TRACKS: PackedStringArray = [
	"res://world/city_01/city_01.tscn",
	"res://world/istanbul_bogaz/istanbul_bogaz.tscn",
	"res://world/istanbul_maslak/istanbul_maslak.tscn",
	"res://world/istanbul_galata/istanbul_galata.tscn",
	"res://world/istanbul_yildirim/istanbul_yildirim.tscn",
	"res://world/istanbul_dolapdere/istanbul_dolapdere.tscn",
	"res://world/istanbul_taksim/istanbul_taksim.tscn",
	"res://world/istanbul_nisantasi/istanbul_nisantasi.tscn",
	"res://world/barcelona_eixample/barcelona_eixample.tscn",
	"res://world/barcelona_montjuic/barcelona_montjuic.tscn",
	"res://world/barcelona_garraf/barcelona_garraf.tscn",
	"res://world/barcelona_sitges/barcelona_sitges.tscn",
]
## Mean linear albedo of the asphalt_02 scan (measured from basecolor.jpg) and the range of real asphalt.
const SCAN_ALBEDO: float = 0.114
const REAL_ASPHALT_MIN: float = 0.05
const REAL_ASPHALT_MAX: float = 0.12
## The values the table replaced (time_of_day.gd before it): hour brightness x per-track lift x Low night tint.
const OLD_BRIGHTNESS: Dictionary = {"day": 1.2, "sunset": 1.2, "night": 1.0}
const OLD_ROAD_LIFT: Dictionary = {"istanbul_maslak": {"day": 1.5, "sunset": 1.5}, "istanbul_taksim": {"day": 1.3}}
const OLD_LOW_NIGHT_ROAD: Dictionary = {"istanbul_bogaz": 0.6}
## Old asphalt specular: std_specular x road_specular.
const OLD_NIGHT_SPECULAR: float = 1.0 * 0.75
## Night road_specular of the tracks that set their own: Nisantasi full for the lamp glints on the wet film (round 3, 2c31e2ab),
## Taksim, Maslak and Dolapdere 0.4 with their own head lamp beam (c3cc57190, finding L1).
const NIGHT_SPECULAR: Dictionary = {"istanbul_nisantasi": 1.0, "istanbul_taksim": 0.4, "istanbul_maslak": 0.4, "istanbul_dolapdere": 0.4}
## Night rows that differ from the old tint on purpose, pinned by value: Bogaz (2026-12-11, the moonlit road), Nisantasi and Maslak
## Low (round 3, a darker binder under the doubled sheen), Maslak and Dolapdere Medium/High (c3cc57190, the black far road, finding L1).
const TUNED_NIGHT: Dictionary = {
	"istanbul_bogaz": {"low": 0.9, "high_medium": 2.5},
	"istanbul_nisantasi": {"low": 0.25, "high_medium": 2.5},
	"istanbul_maslak": {"low": 0.6, "high_medium": 4.0},
	"istanbul_dolapdere": {"low": 1.0, "high_medium": 3.0},
	"istanbul_yildirim": {"low": 1.0, "high_medium": 3.0},
}


func _road() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.resource_name = "M_Asphalt"
	m.shader = load(ASPHALT_SHADER) as Shader
	m.set_shader_parameter("wetness", 1.0)
	m.set_shader_parameter("specular_scale", 1.0)  # authored, as MaterialLibrary builds it
	return m


## A track root with one asphalt surface, the way TimeOfDay.apply_materials meets it.
func _track(scene_path: String, road: ShaderMaterial) -> Node3D:
	var root := Node3D.new()
	root.scene_file_path = scene_path
	var mi := MeshInstance3D.new()
	mi.mesh = BoxMesh.new()
	mi.set_surface_override_material(0, road)
	root.add_child(mi)
	return root


## The table read by hand, without TimeOfDay.road_tone.
func _table(hour: String, cls: String, scene_path: String) -> float:
	var row: Dictionary = TimeOfDay.ROAD_TONE[hour][cls]
	for part: String in row:
		if part != "default" and scene_path.contains(part):
			return float(row[part])
	return float(row["default"])


## The old code path: the product went into `tint` as a Color and Godot's sRGB to linear curve was applied to it
## (no clamp above 1). ROAD_LIFT was skipped on Low, LOW_NIGHT_ROAD needed Low and a wet night.
func _old_effective(hour: String, preset_id: String, scene_path: String, wet: bool) -> float:
	var lift: float = 1.0
	if preset_id != "low":
		for part: String in OLD_ROAD_LIFT:
			if scene_path.contains(part):
				lift = float((OLD_ROAD_LIFT[part] as Dictionary).get(hour, 1.0))
	var low_night: float = 1.0
	if hour == "night" and wet and preset_id == "low":
		for part: String in OLD_LOW_NIGHT_ROAD:
			if scene_path.contains(part):
				low_night = float(OLD_LOW_NIGHT_ROAD[part])
	var f: float = float(OLD_BRIGHTNESS[hour]) * lift * low_night
	return Color(f, f, f).srgb_to_linear().r


## What the shader multiplies the albedo by now: albedo_scale (linear) times the tint (converted like the renderer does).
func _effective(road: ShaderMaterial) -> float:
	var tint: Variant = road.get_shader_parameter("tint")
	var t: float = (tint as Color).srgb_to_linear().r if tint is Color else 1.0
	return float(road.get_shader_parameter("albedo_scale")) * t


func test_albedo_scale_is_a_plain_float_uniform() -> void:
	var sh := load(ASPHALT_SHADER) as Shader
	check(sh != null, "wet_asphalt shader loads")
	if sh == null:
		return
	var types: Dictionary = {}
	for u: Dictionary in sh.get_shader_uniform_list():
		types[String(u["name"])] = int(u["type"])
	check(types.has("albedo_scale"), "wet_asphalt has the albedo_scale uniform")
	check(int(types.get("albedo_scale", -1)) == TYPE_FLOAT, "albedo_scale is a float (a colour would be converted from sRGB)")
	check(types.has("tint"), "wet_asphalt keeps the tint uniform")
	var src: String = sh.code
	var line: String = src.substr(src.find("vec3 col = alb.rgb")).get_slice("\n", 0)
	check(line.contains("albedo_scale"), "the albedo is multiplied by albedo_scale: " + line)
	var built := MaterialLibrary.get_material("M_Asphalt") as ShaderMaterial
	check(built != null and built.shader == sh, "M_Asphalt uses the shader")


func test_table_shape_and_limits() -> void:
	for path: String in TRACKS:
		check(ResourceLoader.exists(path), "track scene exists: " + path)
	for hour: String in HOURS:
		check(TimeOfDay.ROAD_TONE.has(hour), "ROAD_TONE has " + hour)
		for cls: String in ["high_medium", "low"]:
			var row: Dictionary = (TimeOfDay.ROAD_TONE[hour] as Dictionary).get(cls, {})
			check(row.has("default"), "ROAD_TONE %s %s has a default" % [hour, cls])
			for part: String in row:
				var v: float = float(row[part])
				if part != "default":
					var hits: int = 0
					for path: String in TRACKS:
						hits += 1 if path.contains(part) else 0
					check(hits == 1, "ROAD_TONE %s %s: '%s' names exactly one track scene (%d)" % [hour, cls, part, hits])
				if hour == "day":
					check_range(SCAN_ALBEDO * v, REAL_ASPHALT_MIN, REAL_ASPHALT_MAX, "day %s %s road albedo is real asphalt" % [cls, part])
				elif hour == "sunset":
					check_range(v, 0.9, 1.2, "sunset %s %s: not a dark slab, not concrete" % [cls, part])


## Every hour, preset and track: the shader gets the table value, and the tint is left alone.
func test_table_values_reach_the_shader() -> void:
	var before: String = Settings.get_preset_id()
	var road: ShaderMaterial = _road()
	var combos: int = 0
	for preset_id: String in PRESETS:
		Settings.set_preset(preset_id)
		var cls: String = "low" if preset_id == "low" else "high_medium"
		for hour: String in HOURS:
			for path: String in TRACKS:
				var root: Node3D = _track(path, road)
				var tod: TimeOfDay = TimeOfDay.preset(hour).for_track(path)
				tod.apply_materials(root)
				var want: float = _table(hour, cls, path)
				var got: float = float(road.get_shader_parameter("albedo_scale"))
				check(is_equal_approx(got, want), "%s %s %s: albedo_scale %.4f, table %.4f" % [hour, preset_id, path.get_file(), got, want])
				check(is_equal_approx(tod.road_albedo_scale, want), "%s %s %s: road_albedo_scale after for_track" % [hour, preset_id, path.get_file()])
				var tint: Variant = road.get_shader_parameter("tint")
				check(tint == null or (tint as Color).is_equal_approx(Color.WHITE), "%s %s: the tint stays white" % [hour, preset_id])
				root.free()
				combos += 1
	# one entry read straight from the table, with no lookup helper in between
	Settings.set_preset("high")
	var day_row: Dictionary = TimeOfDay.ROAD_TONE["day"]["high_medium"]
	var taksim: Node3D = _track(TRACKS[6], road)
	TimeOfDay.preset("day").for_track(TRACKS[6]).apply_materials(taksim)
	check(is_equal_approx(float(road.get_shader_parameter("albedo_scale")), float(day_row.get("istanbul_taksim", day_row["default"]))), "Taksim day High gets its own table entry")
	taksim.free()
	Settings.set_preset(before)
	metric("combos", combos)


## Night is the shipped look: per track and preset, wet and dry, the multiplier equals the old sRGB tint within 1 %.
func test_night_matches_the_old_tint() -> void:
	var before: String = Settings.get_preset_id()
	var road: ShaderMaterial = _road()
	var worst: float = 0.0
	for preset_id: String in PRESETS:
		Settings.set_preset(preset_id)
		for weather: String in ["", "wet", "dry"]:
			for path: String in TRACKS:
				var root: Node3D = _track(path, road)
				var night: TimeOfDay = TimeOfDay.preset("night", weather).for_track(path)
				night.apply_materials(root)
				var old: float = _old_effective("night", preset_id, path, weather != "dry")
				# Galata night: darker wet cobble on purpose (concept 02_Galata, ROAD_TONE night row 0.8), not a regression
				if path.contains("istanbul_galata"):
					old *= 0.8
				var low_wet: bool = preset_id == "low" and weather != "dry"
				var tuned: Dictionary = TUNED_NIGHT.get(path.get_file().get_basename(), {})
				if not tuned.is_empty():
					old = float(tuned["low" if low_wet else "high_medium"])
				var now: float = _effective(road)
				worst = maxf(worst, absf(now - old) / old)
				check(absf(now - old) <= old * 0.01, "night %s '%s' %s: x%.4f, was x%.4f" % [preset_id, weather, path.get_file(), now, old])
				# the doubled Low sheen goes with a Low road darker than the Medium/High one
				var doubled: bool = low_wet and not tuned.is_empty() and float(tuned["low"]) < float(tuned["high_medium"])
				var sheen: float = night.road_sheen * (TimeOfDay.LOW_NIGHT_ROAD_SHEEN if doubled else 1.0)
				check(is_equal_approx(float(road.get_shader_parameter("sheen_strength")), sheen), "night %s '%s' %s: sheen %.3f" % [preset_id, weather, path.get_file(), sheen])
				var spec: float = float(NIGHT_SPECULAR.get(path.get_file().get_basename(), OLD_NIGHT_SPECULAR))
				check(is_equal_approx(float(road.get_shader_parameter("specular_scale")), spec), "night %s %s: asphalt specular %.2f" % [preset_id, path.get_file(), spec])
				root.free()
	metric("night_worst_relative_error", worst)
	# day and sunset are meant to change: the old and new linear multipliers, for the report
	Settings.set_preset("high")
	for key: String in ["city_01", "istanbul_bogaz", "istanbul_taksim", "istanbul_maslak"]:
		for path: String in TRACKS:
			if path.contains(key):
				metric("day_high_%s_old_new" % key, [snappedf(_old_effective("day", "high", path, false), 0.001), _table("day", "high_medium", path)])
				metric("day_low_%s_old_new" % key, [snappedf(_old_effective("day", "low", path, false), 0.001), _table("day", "low", path)])
				metric("sunset_high_%s_old_new" % key, [snappedf(_old_effective("sunset", "high", path, false), 0.001), _table("sunset", "high_medium", path)])
	Settings.set_preset(before)


## The dry day road has a specular response of its own; walls, kerbs and paving keep the wall value.
func test_day_road_specular_is_its_own_value() -> void:
	var road: ShaderMaterial = _road()
	var wall := StandardMaterial3D.new()
	wall.resource_name = "M_Test_Wall"
	wall.metallic_specular = 0.5
	var kerb := ShaderMaterial.new()
	kerb.resource_name = "M_Curb"
	kerb.shader = load(PAVING_SHADER) as Shader
	kerb.set_shader_parameter("specular_scale", 1.0)
	kerb.set_shader_parameter("wetness", 0.8)
	var day: TimeOfDay = TimeOfDay.preset("day")
	for m: Material in [road, wall, kerb]:
		day.tune_material(m)
	var road_spec: float = float(road.get_shader_parameter("specular_scale"))
	check(is_equal_approx(road_spec, day.road_specular), "day: the asphalt specular is road_specular")
	check_range(road_spec, 0.25, 0.4, "day asphalt specular_scale (0.75 mirrored the blue sky: gpu_verify 20261203_191912)")
	check(float(road.get_shader_parameter("scan_contrast")) > 1.0, "day: the asphalt scan contrast is lifted")
	check(is_equal_approx(day.std_specular, 0.3), "day: std_specular keeps its value")
	check(is_equal_approx(wall.metallic_specular, 0.5 * day.std_specular), "day: walls keep std_specular")
	check(is_equal_approx(float(kerb.get_shader_parameter("specular_scale")), day.std_specular), "day: kerbs keep std_specular")
	var sunset: TimeOfDay = TimeOfDay.preset("sunset")
	sunset.tune_material(road)
	check_range(float(road.get_shader_parameter("specular_scale")), sunset.std_specular - 0.001, 1.0, "sunset asphalt specular is not below the wall value")
	var night: TimeOfDay = TimeOfDay.preset("night")
	for m: Material in [road, wall, kerb]:
		night.tune_material(m)
	check(is_equal_approx(float(road.get_shader_parameter("specular_scale")), OLD_NIGHT_SPECULAR), "night asphalt specular unchanged")
	check(is_equal_approx(float(road.get_shader_parameter("scan_contrast")), 1.0), "night: the asphalt scan as it is")
	check(is_equal_approx(wall.metallic_specular, 0.5), "night restores the wall specular")


## Painted markings are brighter by day than at night; by day and at sunset the kerb is no longer lifted above its
## recipe colour, at night it stays as shipped.
func test_paint_per_hour_and_kerb() -> void:
	var paint := MaterialLibrary.get_material("M_RoadPaint") as StandardMaterial3D
	check(paint != null, "M_RoadPaint is a StandardMaterial3D")
	if paint == null:
		return
	var by_hour: Dictionary = {}
	for hour: String in ["night", "day", "sunset"]:
		TimeOfDay.preset(hour).tune_material(paint)
		by_hour[hour] = paint.albedo_color
		check(paint.albedo_color.b < paint.albedo_color.r, "%s: the paint stays slightly warm" % hour)
	var authored: float = MaterialLibrary.tuning.road_paint_albedo
	var night_c: Color = by_hour["night"]
	var day_c: Color = by_hour["day"]
	var sunset_c: Color = by_hour["sunset"]
	check(night_c.is_equal_approx(Color(authored, authored, authored * 0.97)), "night: the paint is the authored colour")
	check(is_equal_approx(day_c.r, float(TimeOfDay.ROAD_PAINT["day"])) and is_equal_approx(sunset_c.r, float(TimeOfDay.ROAD_PAINT["sunset"])), "day and sunset take ROAD_PAINT")
	# Day and sunset may be equal (day was lowered to 0.58 after the Bogaz A/B: 0.72 glared on the darker road).
	check(day_c.r >= sunset_c.r and sunset_c.r > night_c.r, "paint albedo: day %.2f >= sunset %.2f > night %.2f" % [day_c.r, sunset_c.r, night_c.r])
	check(not TimeOfDay.ROAD_PAINT.has("night"), "night paint is not retuned")
	TimeOfDay.preset("night").tune_material(paint)  # shared material: leave it as authored
	check(paint.albedo_color.is_equal_approx(night_c), "night restores the paint after a day race")
	# the glow is left as it was; these two numbers say what it amounts to
	metric("paint_emission_energy", paint.emission_energy_multiplier)
	metric("paint_emission_colour_luma", paint.emission.get_luminance())

	var kerb := MaterialLibrary.get_material("M_Curb") as ShaderMaterial
	check(kerb != null and kerb.shader != null and kerb.shader.resource_path == PAVING_SHADER, "M_Curb uses the paving shader")
	if kerb == null:
		return
	var recipe: Color = Color.BLACK
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROAD_JSON))
	for e: Dictionary in doc["materials"]:
		if String(e["name"]) == "M_Curb":
			recipe = Color.html(String(e["base_colour_srgb"]))
	check(recipe.r > 0.0, "M_Curb recipe colour found")
	var lift: float = MaterialLibrary.tuning.kerb_albedo_scale
	TimeOfDay.preset("night").tune_material(kerb)
	var night_k: Color = kerb.get_shader_parameter("base_colour")
	check(is_equal_approx(night_k.r / maxf(recipe.r, 0.001), lift * MaterialLibrary.KERB_TONE), "night: the kerb is the recipe x kerb_albedo_scale x MaterialLibrary.KERB_TONE, as shipped")
	check(not TimeOfDay.KERB_TONE.has("night"), "night kerb is not retuned")
	for hour: String in ["day", "sunset"]:
		TimeOfDay.preset(hour).tune_material(kerb)
		var base: Color = kerb.get_shader_parameter("base_colour")
		var scale: float = base.r / maxf(recipe.r, 0.001)
		check(is_equal_approx(scale, lift * float(TimeOfDay.KERB_TONE[hour])), "%s: the kerb is the recipe x kerb_albedo_scale x TimeOfDay.KERB_TONE" % hour)
		check_range(scale, 0.6, 1.05, "%s: kerb lift over its recipe colour (was 1.26: the brightest surface at street level)" % hour)
		check(maxf(base.r, maxf(base.g, base.b)) < float(TimeOfDay.ROAD_PAINT[hour]), "%s: the painted lines, not the kerb, are the brightest surface on the road" % hour)
		metric("kerb_scale_" + hour, snappedf(scale, 0.001))
	TimeOfDay.preset("night").tune_material(kerb)  # shared material: leave it as authored
	check((kerb.get_shader_parameter("base_colour") as Color).is_equal_approx(night_k), "night restores the kerb after a day race")

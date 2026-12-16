extends "res://tests/test_case.gd"
## Pins of the Bogaz / Ortakoy look (final production 2026-12-14): the per-track head lamp beam and its glare by hour, the
## defaults of the shader uniforms that look added (neutral, so every other track draws as before), and the values
## TimeOfDay writes to the asphalt of a track without its own row.

const BOGAZ: String = "res://world/istanbul_bogaz/istanbul_bogaz.tscn"
const TAKSIM: String = "res://world/istanbul_taksim/istanbul_taksim.tscn"
const GALATA: String = "res://world/istanbul_galata/istanbul_galata.tscn"
const MASLAK: String = "res://world/istanbul_maslak/istanbul_maslak.tscn"
const DOLAPDERE: String = "res://world/istanbul_dolapdere/istanbul_dolapdere.tscn"
const YILDIRIM: String = "res://world/istanbul_yildirim/istanbul_yildirim.tscn"
const NISANTASI: String = "res://world/istanbul_nisantasi/istanbul_nisantasi.tscn"
const ASPHALT: String = "res://shaders/wet_asphalt.gdshader"
## shader file -> {uniform: its default as written}. For the uniforms the look added this is the value at which they change
## nothing; the lamp_glow entries are the head lamp's own shape (small core, faint halo).
const DEFAULTS: Dictionary = {
	"res://shaders/wet_asphalt.gdshader": {"albedo_desat": "0.0", "damp_albedo": "0.3", "damp_rough": "0.2", "pool_bias": "0.0",
		"reflection_spread": "0.0", "lamp_glint": "1.0", "lamp_rough_min": "0.0", "damp_patchiness": "0.45", "dry_micro": "0.0"},
	"res://shaders/post_grade.gdshader": {"track_tone": "0.0", "track_shadow": "vec3(1.0)", "track_highlight": "vec3(1.0)", "track_saturation": "1.0"},
	"res://world/street_fronts/photo_facade.gdshader": {"emit_gain": "1.0", "emit_warmth": "1.0"},
	"res://world/street_fronts/storefront_glass.gdshader": {"emit_gain": "1.0", "emit_warmth": "1.0"},
	"res://world/landmarks/landmark.gdshader": {"lattice_m": "0.0", "flood_ao": "1.0", "bounce": "vec3(0.0)", "bounce_level": "0.0"},
	"res://world/istanbul_bogaz/bogaz_waterfront.gdshader": {"bounce": "vec3(0.0)"},
	"res://world/time_of_day/day_sky.gdshader": {"sunside_amount": "0.0", "glow_energy": "0.0", "cloud_sun_add": "0.5"},
	"res://vehicles/lamp_glow.gdshader": {"front_size_m": "0.34", "front_core": "1.2", "front_halo": "0.07"},
}


func _check_row(track: String, energy: float, range_m: float, cone_deg: float, edge: float) -> void:
	var row: Dictionary = TimeOfDay.track_headlights(track, "night")
	check(is_equal_approx(float(row.get("energy", -1.0)), energy) and is_equal_approx(float(row.get("range_m", -1.0)), range_m)
			and is_equal_approx(float(row.get("cone_deg", -1.0)), cone_deg) and is_equal_approx(float(row.get("edge", -1.0)), edge)
			and (row.get("color", Color.BLACK) as Color).is_equal_approx(Color(1.0, 0.9, 0.74)),
			"%s night beam: %.2f / %.0f m / %.0f degrees / edge %.1f, warm white, got %s" % [track.get_file(), energy, range_m, cone_deg, edge, str(row)])


## Stand-in for RaceScene: Headlights reads `tod` and `config_used` off an ancestor.
class FakeRace:
	extends Node3D
	var tod: TimeOfDay
	var config_used: RaceConfig


func test_track_headlights_rows() -> void:
	var night: Dictionary = TimeOfDay.track_headlights(BOGAZ, "night")
	check(is_equal_approx(float(night.get("energy", -1.0)), 0.9), "Bogaz night beam: 90 % of the stock energy (R4-LIG-05: 35 % left the road ahead at ambient level)")
	check(is_equal_approx(float(night.get("range_m", -1.0)), 34.0), "Bogaz night beam: 34 m")
	check(is_equal_approx(float(night.get("cone_deg", -1.0)), 24.0), "Bogaz night beam: 24 degrees")
	check(is_equal_approx(float(night.get("edge", -1.0)), 1.6), "Bogaz night beam: edge 1.6")
	check((night.get("color", Color.BLACK) as Color).is_equal_approx(Color(1.0, 0.9, 0.74)), "Bogaz night beam: warm white")
	check(is_equal_approx(float(TimeOfDay.track_headlights(BOGAZ, "sunset").get("energy", -1.0)), 0.07), "Bogaz sunset beam: 7 %")
	check(TimeOfDay.track_headlights(BOGAZ, "day").is_empty(), "Bogaz day: the stock beam")
	var taksim: Dictionary = TimeOfDay.track_headlights(TAKSIM, "night")
	check(is_equal_approx(float(taksim.get("energy", -1.0)), 0.55) and is_equal_approx(float(taksim.get("cone_deg", -1.0)), 28.0), "Taksim night beam: 55 %, 28 degrees")
	var galata: Dictionary = TimeOfDay.track_headlights(GALATA, "night")
	check(is_equal_approx(float(galata.get("energy", -1.0)), 0.45) and is_equal_approx(float(galata.get("cone_deg", -1.0)), 26.0), "Galata night beam: 45 %, 26 degrees")
	# Maslak and Dolapdere carry their own night beam since c3cc57190 (finding L1: the far road was black under the stock one).
	_check_row(MASLAK, 0.55, 30.0, 24.0, 1.6)
	_check_row(DOLAPDERE, 0.45, 24.0, 26.0, 1.6)
	_check_row(YILDIRIM, 0.45, 24.0, 26.0, 1.6)  # the stock beam burned a white rival ahead to a blank sheet (review of 2026-12-14)
	check(is_equal_approx(float(TimeOfDay.track_headlights(MASLAK, "sunset").get("energy", -1.0)), 0.07), "Maslak sunset beam: 7 %, as on Bogaz")
	check(is_equal_approx(float(TimeOfDay.track_headlights(TAKSIM, "sunset").get("energy", -1.0)), 0.07), "Taksim sunset beam: 7 %, as on Bogaz")
	check(TimeOfDay.track_headlights("res://devtools/dev_track.tscn", "night").is_empty(), "an unknown track: the stock beam")


## [energy, range, angle, lens gain] of the player's beam in a race on this track at this hour ("" = no race above it).
func _beam(track: String, hour: String) -> Array:
	var race := FakeRace.new()
	var root: Node3D = race
	if track != "":
		race.tod = TimeOfDay.preset(hour)
		race.config_used = RaceConfig.new()
		race.config_used.track_scene = track
	var lamps := Headlights.new()
	root.add_child(lamps)
	add(root)
	var spot: SpotLight3D = null
	for c: Node in lamps.get_children():
		if c is SpotLight3D:
			spot = c
	var out: Array = [spot.light_energy, spot.spot_range, spot.spot_angle, lamps.lens_gain] if spot != null else []
	root.free()  # at once: the runner counts the nodes a test leaves in the tree
	return out


func test_beam_per_track() -> void:
	var stock: Array = _beam("", "night")
	check(stock.size() == 4 and is_equal_approx(stock[0], 80.0) and is_equal_approx(stock[1], 22.0) and is_equal_approx(stock[2], 40.0), "no race: the stock merged beam 80 / 22 m / 40 degrees, got %s" % str(stock))
	var night: Array = _beam(BOGAZ, "night")
	check(night.size() == 4 and is_equal_approx(night[0], 72.0) and is_equal_approx(night[1], 34.0) and is_equal_approx(night[2], 30.0), "Bogaz night: 72 / 34 m / 30 degrees, got %s" % str(night))
	var sunset: Array = _beam(BOGAZ, "sunset")
	check(sunset.size() == 4 and is_equal_approx(sunset[0], 5.6), "Bogaz sunset: 5.6, got %s" % str(sunset))
	var maslak: Array = _beam(MASLAK, "night")
	check(maslak.size() == 4 and is_equal_approx(maslak[0], 44.0) and is_equal_approx(maslak[1], 30.0) and is_equal_approx(maslak[2], 30.0), "Maslak night: 44 / 30 m / 30 degrees, got %s" % str(maslak))
	var dolapdere: Array = _beam(DOLAPDERE, "night")
	check(dolapdere.size() == 4 and is_equal_approx(dolapdere[0], 36.0) and is_equal_approx(dolapdere[1], 24.0) and is_equal_approx(dolapdere[2], 32.5), "Dolapdere night: 36 / 24 m / 32.5 degrees, got %s" % str(dolapdere))
	var yildirim: Array = _beam(YILDIRIM, "night")
	check(yildirim.size() == 4 and is_equal_approx(yildirim[0], 36.0) and is_equal_approx(yildirim[1], 24.0) and is_equal_approx(yildirim[2], 32.5), "Yildirim night: 36 / 24 m / 32.5 degrees, got %s" % str(yildirim))
	var taksim: Array = _beam(TAKSIM, "night")
	check(taksim.size() == 4 and is_equal_approx(taksim[0], 44.0) and is_equal_approx(taksim[2], 35.0), "Taksim night: 44 / 35 degrees, got %s" % str(taksim))


func test_lens_glare_by_hour() -> void:
	check(is_equal_approx(float(_beam("", "night")[3]), 1.0), "no race: full lens glare")
	check(is_equal_approx(float(_beam(BOGAZ, "night")[3]), 1.0), "night: full lens glare")
	check(is_equal_approx(float(_beam(BOGAZ, "sunset")[3]), 0.45), "sunset: 45 % of the night's lens glare")
	check(is_equal_approx(float(_beam(TAKSIM, "sunset")[3]), 0.45), "Taksim sunset: 45 % of the night's lens glare")
	check(is_equal_approx(float(_beam(MASLAK, "sunset")[3]), 0.45), "sunset on a track without a beam row: the same 45 %")
	var src: String = FileAccess.get_file_as_string("res://vehicles/car_visual.gd")
	check(src.contains("set_gains(_headlights.lens_gain,"), "CarVisual drives the head lamp halo with the hour's lens gain")


## The default a shader file gives a uniform, as written ("" when the uniform is missing).
func _default_of(src: String, uniform_name: String) -> String:
	for line: String in src.split("\n"):
		if not line.begins_with("uniform "):
			continue
		var decl: String = line.get_slice(";", 0)
		var head: String = decl.get_slice("=", 0).get_slice(":", 0).strip_edges()
		if head.get_slice(" ", head.get_slice_count(" ") - 1) == uniform_name and decl.contains("="):
			return decl.get_slice("=", 1).strip_edges()
	return ""


func test_uniform_defaults() -> void:
	for path: String in DEFAULTS:
		var src: String = FileAccess.get_file_as_string(path)
		check(src != "", "%s is readable" % path)
		for u: String in DEFAULTS[path]:
			check(_default_of(src, u) == String(DEFAULTS[path][u]), "%s: %s defaults to %s, got '%s'" % [path.get_file(), u, DEFAULTS[path][u], _default_of(src, u)])


func test_other_tracks_keep_the_plain_road() -> void:
	for track: String in [NISANTASI, MASLAK, "res://world/city_01/city_01.tscn"]:
		for hour: String in TimeOfDay.IDS:
			var t: TimeOfDay = TimeOfDay.preset(hour).for_track(track)
			check(is_equal_approx(t.road_damp_patchiness, 0.45) and is_equal_approx(t.road_dry_micro, 0.0), "%s %s: plain dry patches" % [track.get_file(), hour])
			# Nisantasi night: the lamps' highlight cut to the Bogaz value since 2026-12-14 (white blobs on a black mirror)
			var glint: float = 0.3 if track == NISANTASI and hour == "night" else 1.0
			var rough_min: float = 0.4 if glint < 1.0 else 0.0
			check(is_equal_approx(t.road_lamp_glint, glint) and is_equal_approx(t.road_lamp_rough_min, rough_min) and is_equal_approx(t.road_pool_bias, 0.0), "%s %s: lamp highlight %.1f and plain pools" % [track.get_file(), hour, glint])
			var sm := ShaderMaterial.new()
			sm.shader = load(ASPHALT) as Shader
			t.tune_material(sm)
			check(is_equal_approx(float(sm.get_shader_parameter("damp_patchiness")), 0.45), "%s %s: the asphalt gets the shader's own patchiness" % [track.get_file(), hour])
			check(is_equal_approx(float(sm.get_shader_parameter("dry_micro")), 0.0), "%s %s: the asphalt gets no extra dry grain" % [track.get_file(), hour])
			check(is_equal_approx(float(sm.get_shader_parameter("lamp_glint")), glint), "%s %s: the asphalt gets the lamp highlight %.1f" % [track.get_file(), hour, glint])
	var bogaz: TimeOfDay = TimeOfDay.preset("night").for_track(BOGAZ)
	check(is_equal_approx(bogaz.road_damp_patchiness, 0.62) and is_equal_approx(bogaz.road_dry_micro, 0.4), "Bogaz night: drier, grainier dry patches (0.62 / 0.4)")
	var asphalt := ShaderMaterial.new()
	asphalt.shader = load(ASPHALT) as Shader
	bogaz.tune_material(asphalt)
	check(asphalt.get_shader_parameter("broken_film") == true, "night asphalt scatters the reflected light")
	TimeOfDay.preset("day").for_track(BOGAZ).tune_material(asphalt)
	check(asphalt.get_shader_parameter("broken_film") == false, "day resets the night film on reused asphalt")
	check(is_equal_approx(bogaz.road_lamp_glint, 0.3) and is_equal_approx(bogaz.road_damp_rough, 0.4) and is_equal_approx(bogaz.road_reflection, 0.8), "Bogaz night: the damp road of the look pass (glint 0.3, film roughness 0.4, mirror 0.8)")


func test_sunset_bounce_only_at_sunset() -> void:
	var lm := Landmarks.new()
	for pair: Array in [[0.0, 0.0], [0.3, 1.0], [0.6, 0.0], [1.0, 0.0]]:
		lm.set_night(float(pair[0]))
		check(is_equal_approx(lm.bounce_level(), float(pair[1])), "landmark bounce at night level %s is %s, got %s" % [pair[0], pair[1], lm.bounce_level()])
	lm.free()


## The player's soft beam quad on the road: one at night, none by day or outside a race.
func test_beam_pool_at_night_only() -> void:
	for c: Array in [["night", 1], ["day", 0], ["sunset", 0]]:
		var race := FakeRace.new()
		race.tod = TimeOfDay.preset(c[0])
		race.config_used = RaceConfig.new()
		race.config_used.track_scene = BOGAZ
		var lamps := Headlights.new()
		race.add_child(lamps)
		add(race)
		var n: int = lamps.find_children("BeamPool", "MeshInstance3D", true, false).size()
		check(n == int(c[1]), "%s: %d beam quads on the road, expected %d" % [c[0], n, c[1]])
		race.free()

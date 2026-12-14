extends "res://tests/test_case.gd"
## Race paint, final production 2026-12-14 (docs/art/review/final_production/racepaint/NOTES.md): by day the sun mirrored
## in a flat bonnet was one clipped white sheet, at night the street mirror laid the lamps' beige over it. The sun's
## highlight is compressed above a knee (car_paint.gdshader sun_glare, TimeOfDay.car_sun_glare) and the night mirror takes
## a share of the paint's hue (mirror_tint, CarMaterials.STREET_TINT). Both stay off wherever nobody asks for them.

const SCENE: String = "res://vehicles/noctra_sable/noctra_sable.tscn"


func _layered(car: Node) -> ShaderMaterial:
	for mi: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for s: int in mi.mesh.get_surface_count():
			var m: ShaderMaterial = mi.get_active_material(s) as ShaderMaterial
			if m != null and m.resource_name == "M_Paint":
				return m
	return null


func _painted(tint: float, sun_glare: float) -> CarLod:
	var car: CarLod = (load(SCENE) as PackedScene).instantiate() as CarLod
	CarMaterials.apply(car, Color(0.2, 0.1, 0.5))
	var tex := ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGB8))
	if tint < 0.0:
		CarMaterials.layer_paint(car, tex, 0.5)
	else:
		CarMaterials.layer_paint(car, tex, 0.5, 2.5, 0.0, 0.0, CarMaterials.STREET_STRIP, CarMaterials.STREET_ROAD_DAMP, CarMaterials.PAINT_DEPTH, CarMaterials.PAINT_FLAKE_STRENGTH, tint, sun_glare)
	return car


func test_day_and_sunset_compress_the_sun_and_night_keeps_the_plain_lobes() -> void:
	check(TimeOfDay.preset("day").car_sun_glare > 0.0, "day: the sun's highlight on the paint is not compressed")
	check(TimeOfDay.preset("sunset").car_sun_glare > 0.0, "sunset: the sun's highlight on the paint is not compressed")
	check(TimeOfDay.preset("night").car_sun_glare == 0.0, "night must keep the engine's lobes: the lamps' crisp highlights")
	check(CarMaterials.STREET_TINT > 0.0 and CarMaterials.STREET_TINT < 1.0, "night mirror tint %.2f: 0 is the beige bonnet, 1 loses the lamps' colour" % CarMaterials.STREET_TINT)


func test_layer_paint_passes_tint_and_glare_and_leaves_them_off_by_default() -> void:
	var plain: CarLod = _painted(-1.0, 0.0)
	var off: ShaderMaterial = _layered(plain)
	check(off != null, "no layered paint on the car")
	if off != null:
		check(float(off.get_shader_parameter("mirror_tint")) == 0.0, "mirror tint must be off unless the race asks for it")
		check(float(off.get_shader_parameter("sun_glare")) == 0.0, "sun glare knee must be off unless the race asks for it")
	plain.free()
	var raced: CarLod = _painted(CarMaterials.STREET_TINT, 0.5)
	var on: ShaderMaterial = _layered(raced)
	check(on != null, "no layered paint on the raced car")
	if on != null:
		check(is_equal_approx(float(on.get_shader_parameter("mirror_tint")), CarMaterials.STREET_TINT), "mirror tint not in the paint")
		check(is_equal_approx(float(on.get_shader_parameter("sun_glare")), 0.5), "sun glare knee not in the paint")
		check(is_equal_approx(float(on.get_shader_parameter("mirror_max")), CarMaterials.MIRROR_MAX), "mirror cap lost")
	raced.free()


func test_the_shader_defaults_mean_off() -> void:
	# Read from the source: the headless renderer compiles no shader, so it has no defaults to ask for.
	var code: String = (load("res://shaders/car_paint.gdshader") as Shader).code
	check(code.contains("uniform float mirror_tint = 0.0;"), "mirror_tint must default to 0 (the plain street picture)")
	check(code.contains("uniform float sun_glare = 0.0;"), "sun_glare must default to 0 (the engine's plain lobes)")


func test_the_race_hands_both_to_its_car() -> void:
	# The wiring is the fix: a race that stops passing them brings the white and the beige bonnets back without a failing pin.
	for hour: String in ["day", "sunset", "night"]:
		var cfg := RaceConfig.new()
		cfg.autopilot = true
		cfg.opponent_count = 0
		cfg.track_scene = "res://does_not_exist/none.tscn"  # dev circuit: the paint does not depend on the track
		cfg.time_of_day = hour
		var scene: RaceScene = (load("res://race/race_scene.tscn") as PackedScene).instantiate() as RaceScene
		scene.config = cfg
		add(scene)
		await frames(2)
		var m: ShaderMaterial = _layered(scene.player)
		check(m != null, "%s: the raced car has no layered paint" % hour)
		if m != null:
			check(is_equal_approx(float(m.get_shader_parameter("sun_glare")), TimeOfDay.preset(hour).car_sun_glare), "%s: the race did not pass the hour's sun glare knee" % hour)
			check(is_equal_approx(float(m.get_shader_parameter("mirror_tint")), CarMaterials.STREET_TINT if hour == "night" else 0.0), "%s: wrong street mirror tint in the raced car" % hour)
		await cleanup([scene])

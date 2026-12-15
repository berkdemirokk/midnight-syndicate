extends "res://tests/test_case.gd"
## Time of day (world/time_of_day/time_of_day.gd): presets, the night no-op, environment, lights, material scaling and restore,
## RaceConfig field, and a real city race at day (sun with one shadow, no rain, no headlights, no lamps).

const CITY_PATH: String = "res://world/city_01/city_01.tscn"
const SCENE_PATH: String = "res://race/race_scene.tscn"
const WINDOW_SHADER: String = "res://world/materials/window_atlas.gdshader"
const NEON_SHADER: String = "res://shaders/neon.gdshader"
const ASPHALT_SHADER: String = "res://shaders/wet_asphalt.gdshader"
const EPS: float = 0.0001


func _shader_mat(path: String, res_name: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.resource_name = res_name
	m.shader = load(path) as Shader
	return m


func test_presets() -> void:
	var day: TimeOfDay = TimeOfDay.preset("day")
	var sunset: TimeOfDay = TimeOfDay.preset("sunset")
	var night: TimeOfDay = TimeOfDay.preset("night")
	check(day.id == "day" and sunset.id == "sunset" and night.id == "night", "preset ids")
	check(TimeOfDay.preset("nonsense").is_night(), "an unknown id is night")
	check(TimeOfDay.is_valid("day") and not TimeOfDay.is_valid("noon"), "is_valid")
	# day: strong sun, dim signs, glass windows, no lamps, dry road, no rain, no headlights
	check(day.sun_energy > sunset.sun_energy * 0.9 and day.sun_elevation_deg > 30.0, "day sun is high and strong")  # afternoon sun 34 deg since 2026-11-28
	check(not day.lamps_on and day.window_scale == 0.0 and day.neon_scale < 0.3, "day: lamps off, windows not emissive, neon dim")
	check(day.road_wetness < 0.3 and not day.rain and not day.headlights_on, "day: dry road, no rain, no headlights")
	# sunset: low warm sun, lamps and headlights on, no rain
	check(sunset.sun_elevation_deg < 15.0 and sunset.sun_color.r > sunset.sun_color.b, "sunset: low warm sun")
	check(sunset.lamps_on and sunset.headlights_on and not sunset.rain, "sunset: lamps and headlights on, no rain")
	# night is the shipped look
	check(night.lamps_on and night.headlights_on and night.rain and night.window_scale == 1.0 and night.neon_scale == 0.65, "night defaults")
	check(day.sun_shadows and day.shadow_max_distance_m >= 60.0 and day.shadow_max_distance_m <= 80.0, "day shadow distance 60 to 80 m")
	# the sun vector follows elevation
	check_range(day.sun_vector().y, sin(deg_to_rad(day.sun_elevation_deg)) - EPS, sin(deg_to_rad(day.sun_elevation_deg)) + EPS, "sun vector height")
	# heading rotates the azimuth: dead ahead at 0 offset
	var ahead := TimeOfDay.new()
	ahead.sun_elevation_deg = 0.0
	ahead.sun_azimuth_deg = 0.0
	var v: Vector3 = ahead.sun_vector(90.0)
	check(v.x > 0.99, "sun_azimuth 0 stands in the heading direction")


func test_night_environment_untouched() -> void:
	var env := Environment.new()
	env.ambient_light_energy = 1.2
	env.tonemap_exposure = 1.0
	var sky := Sky.new()
	env.sky = sky
	var sun := DirectionalLight3D.new()
	sun.light_energy = 0.25
	sun.shadow_enabled = false
	sun.name = "Moon"
	TimeOfDay.preset("night").apply_environment(env, sun, 33.0)
	check(env.sky == sky and is_equal_approx(env.ambient_light_energy, 1.2), "night leaves the environment")
	check(sun.name == "Moon" and not sun.shadow_enabled and is_equal_approx(sun.light_energy, 0.25), "night leaves the moon")
	var env2 := Environment.new()
	env2.glow_intensity = 0.8
	TimeOfDay.preset("night").apply_after_settings(env2)
	check(is_equal_approx(env2.glow_intensity, 0.8), "night leaves the glow")
	sun.free()


## A night_env track (Bogaz) writes its moonlit night; a plain night on the same nodes afterwards restores the lamps.
func test_night_env_track() -> void:
	var bogaz: TimeOfDay = TimeOfDay.preset("night").for_track("res://world/istanbul_bogaz/istanbul_bogaz.tscn")
	check(bogaz.night_env and not TimeOfDay.preset("night").for_track(CITY_PATH).night_env, "only a listed track takes the night look")
	var env := Environment.new()
	env.ambient_light_energy = 1.4
	env.glow_bloom = 0.14
	var built_sky := Sky.new()
	env.sky = built_sky
	var moon := DirectionalLight3D.new()
	bogaz.apply_environment(env, moon, 33.0)
	var mat: ShaderMaterial = env.sky.sky_material as ShaderMaterial
	check(env.sky == built_sky and mat != null and mat.shader == TimeOfDay.MOON_SKY, "the built sky object takes the moon sky material")
	var md: Vector3 = mat.get_shader_parameter("moon_dir")
	check(md.y > 0.1 and md.distance_to(bogaz.sun_vector(33.0)) < EPS, "the moon stands above the horizon where the preset puts it")
	check(env.ambient_light_color.b > env.ambient_light_color.r * 1.5, "night ambient is cool")
	check(env.glow_bloom < 0.05 and env.tonemap_white > 1.0, "no bloom veil over the frame, lit walls do not clip")
	check(moon.light_color.b > moon.light_color.r and (-moon.basis.z).y < -0.3, "cool moon light from above")
	moon.free()
	var root := Node3D.new()
	var lamp := SpotLight3D.new()
	lamp.name = "lamp_head_001"
	lamp.light_energy = 2.0
	lamp.spot_range = 18.0
	root.add_child(lamp)
	# CityBuilder's baked pool under the lamps: a MultiMesh with the glow_pool material as override
	var pools := MultiMeshInstance3D.new()
	pools.name = "LampPools_warm"
	var pool_mat := ShaderMaterial.new()
	pool_mat.shader = load("res://shaders/glow_pool.gdshader") as Shader
	pool_mat.set_shader_parameter("strength", 0.17)
	pool_mat.set_shader_parameter("radius_m", 10.0)
	pools.material_override = pool_mat
	root.add_child(pools)
	bogaz.apply_lights(root)
	bogaz.apply_materials(root)
	check(is_equal_approx(lamp.spot_attenuation, bogaz.lamp_attenuation) and is_equal_approx(lamp.light_energy, 2.0 * bogaz.lamp_energy_scale), "lamp heads take the pool decay and energy")
	check(bogaz.lamp_range_scale < 1.0 and is_equal_approx(lamp.spot_range, 18.0 * bogaz.lamp_range_scale), "lamp heads take the shorter range")
	check(is_equal_approx(float(pool_mat.get_shader_parameter("strength")), 0.17 * bogaz.lamp_pool_scale)
		and is_equal_approx(float(pool_mat.get_shader_parameter("radius_m")), bogaz.lamp_pool_radius_m), "the baked lamp pools take the smaller, dimmer pool")
	var plain: TimeOfDay = TimeOfDay.preset("night")
	plain.apply_lights(root)
	plain.apply_materials(root)
	check(is_equal_approx(lamp.spot_attenuation, 1.0) and is_equal_approx(lamp.light_energy, 2.0) and is_equal_approx(lamp.spot_range, 18.0), "a plain night restores the built lamp")
	check(is_equal_approx(float(pool_mat.get_shader_parameter("strength")), 0.17) and is_equal_approx(float(pool_mat.get_shader_parameter("radius_m")), 10.0), "a plain night restores the built pools")
	root.free()


func test_day_environment() -> void:
	var env := Environment.new()
	var sun := DirectionalLight3D.new()
	var day: TimeOfDay = TimeOfDay.preset("day")
	day.apply_environment(env, sun, 40.0)
	check(env.sky != null and env.sky.sky_material is ShaderMaterial, "day sets a sky shader")
	var sm: ShaderMaterial = env.sky.sky_material as ShaderMaterial
	check(sm.shader.resource_path.ends_with("day_sky.gdshader"), "day sky shader")
	var sd: Vector3 = sm.get_shader_parameter("sun_dir")
	check(sd.distance_to(day.sun_vector(40.0)) < EPS, "the sky sun disk sits where the light comes from")
	check(env.ambient_light_source == Environment.AMBIENT_SOURCE_SKY, "day ambient comes from the sky")
	check(sun.name == "Sun" and is_equal_approx(sun.light_energy, day.sun_energy), "the directional light becomes the sun")
	var dir: Vector3 = -sun.global_transform.basis.z if sun.is_inside_tree() else -sun.basis.z
	check(dir.distance_to(-day.sun_vector(40.0)) < 0.001, "the sun shines from the sun vector toward the ground")
	var low: bool = Settings.get_preset_id() == "low"
	check(sun.shadow_enabled == not low, "one directional shadow, none on Low")
	check(sun.directional_shadow_max_distance <= 80.0 and sun.directional_shadow_max_distance >= 60.0, "shadow distance 60 to 80 m")
	var env2 := Environment.new()
	env2.glow_intensity = 0.8
	day.apply_after_settings(env2)
	check(env2.glow_intensity < 0.8, "day pulls the glow back")
	sun.free()


func test_material_scaling_and_restore() -> void:
	var win: ShaderMaterial = _shader_mat(WINDOW_SHADER, "M_WindowAtlas")
	win.set_shader_parameter("glow_energy", 3.0)
	win.set_shader_parameter("albedo_scale", 0.22)
	win.set_shader_parameter("metallic_value", 0.55)
	var sky: ShaderMaterial = _shader_mat(WINDOW_SHADER, "M_Skyline_Asia")
	sky.set_shader_parameter("glow_energy", 2.2)
	sky.set_shader_parameter("tint", Vector3(0.4, 0.4, 0.5))
	var neon: ShaderMaterial = _shader_mat(NEON_SHADER, "M_Neon_Cyan")
	neon.set_shader_parameter("energy", 4.0)
	var strip: ShaderMaterial = _shader_mat(NEON_SHADER, "M_CeilingStrip")
	strip.set_shader_parameter("energy", 0.3)
	var road: ShaderMaterial = _shader_mat(ASPHALT_SHADER, "M_Asphalt")
	road.set_shader_parameter("wetness", 1.0)
	road.set_shader_parameter("puddle_level", 0.6)
	road.set_shader_parameter("rain_intensity", 0.2)
	var post := StandardMaterial3D.new()
	post.resource_name = "M_Poster_01"
	post.emission_enabled = true
	post.emission_energy_multiplier = 2.2
	var paint := StandardMaterial3D.new()
	paint.resource_name = "M_RoadPaint"
	paint.emission_enabled = true
	paint.emission_energy_multiplier = 0.05
	var day: TimeOfDay = TimeOfDay.preset("day")
	for m: Material in [win, sky, neon, strip, road, post, paint]:
		day.tune_material(m)
	check(float(win.get_shader_parameter("glow_energy")) == 0.0, "day: window glow off")
	check(float(win.get_shader_parameter("albedo_scale")) > 0.22, "day: pane glass lighter")
	check(float(sky.get_shader_parameter("glow_energy")) == 0.0, "day: skyline glow off")
	check((sky.get_shader_parameter("tint") as Vector3).x > 0.4, "day: skyline cards paler")
	check_range(float(neon.get_shader_parameter("energy")), 0.1, 1.0, "day neon energy")
	check(is_equal_approx(float(strip.get_shader_parameter("energy")), 0.3), "tunnel ceiling strip keeps its light at day")
	check(float(road.get_shader_parameter("wetness")) < 0.3 and float(road.get_shader_parameter("puddle_level")) == 0.0, "day: dry road")
	check(post.emission_energy_multiplier < 1.0, "day: poster emission dimmed")
	check(is_equal_approx(paint.emission_energy_multiplier, 0.05), "road paint keeps its emission")
	# sunset then night restores the authored values exactly
	var sunset: TimeOfDay = TimeOfDay.preset("sunset")
	for m: Material in [win, sky, neon, strip, road, post, paint]:
		sunset.tune_material(m)
	check_range(float(win.get_shader_parameter("glow_energy")), 0.5, 2.9, "sunset window glow")  # blue hour: windows almost at night strength (was capped at 2.5 for the pink sunset)
	var night: TimeOfDay = TimeOfDay.preset("night")
	for m: Material in [win, sky, neon, strip, road, post, paint]:
		night.tune_material(m)
	check(is_equal_approx(float(win.get_shader_parameter("glow_energy")), 3.0), "night restores window glow")
	check(is_equal_approx(float(win.get_shader_parameter("albedo_scale")), 0.22), "night restores pane albedo")
	check(is_equal_approx(float(win.get_shader_parameter("metallic_value")), 0.55), "night restores pane metallic")
	check(is_equal_approx(float(sky.get_shader_parameter("glow_energy")), 2.2), "night restores skyline glow")
	check((sky.get_shader_parameter("tint") as Vector3).distance_to(Vector3(0.4, 0.4, 0.5)) < EPS, "night restores skyline tint")
	check(is_equal_approx(float(neon.get_shader_parameter("energy")), 4.0 * 0.65), "night neon is the authored value times 0.65")
	check(is_equal_approx(float(road.get_shader_parameter("wetness")), 1.0), "night restores wetness")
	check(is_equal_approx(float(road.get_shader_parameter("puddle_level")), 0.6), "night restores puddles")
	check(is_equal_approx(float(road.get_shader_parameter("rain_intensity")), 0.2), "night restores rain ripples")
	# wet-road mirror: night keeps the 5beffe7b strength and streaks, sunset the softer round-3 values
	check(is_equal_approx(float(road.get_shader_parameter("reflection_strength")), 2.4) and is_equal_approx(float(road.get_shader_parameter("damp_reflectivity")), 0.55), "night road mirror at the 5beffe7b strength")
	sunset.tune_material(road)
	check(float(road.get_shader_parameter("reflection_strength")) < 2.0 and float(road.get_shader_parameter("reflection_smear")) < 0.01, "sunset road mirror softer")
	night.tune_material(road)
	check(is_equal_approx(post.emission_energy_multiplier, 2.2 * 0.65), "night poster emission is the authored value times 0.65")


func test_lights_toggle() -> void:
	var root := Node3D.new()
	var names: PackedStringArray = ["lamp_head_001", "floodlight_002", "string_light_003", "neon_fill_004", "tunnel_strip_005", "traffic_light_red_006"]
	for n: String in names:
		var o := OmniLight3D.new()
		o.name = n
		o.light_energy = 2.0
		root.add_child(o)
	var day: TimeOfDay = TimeOfDay.preset("day")
	day.apply_lights(root)
	check(not (root.get_node("lamp_head_001") as Light3D).visible, "day: street lamp off")
	check(not (root.get_node("floodlight_002") as Light3D).visible, "day: floodlight off")
	check(not (root.get_node("string_light_003") as Light3D).visible, "day: string light off")
	check(not (root.get_node("neon_fill_004") as Light3D).visible or (root.get_node("neon_fill_004") as Light3D).light_energy < 0.5, "day: neon fill off or dim")
	check((root.get_node("tunnel_strip_005") as Light3D).visible, "tunnel strip stays on at day")
	check((root.get_node("traffic_light_red_006") as Light3D).visible, "traffic light stays on at day")
	TimeOfDay.preset("sunset").apply_lights(root)
	check((root.get_node("lamp_head_001") as Light3D).visible, "sunset: street lamp on")
	TimeOfDay.preset("night").apply_lights(root)
	check((root.get_node("lamp_head_001") as Light3D).visible and is_equal_approx((root.get_node("neon_fill_004") as Light3D).light_energy, 2.0 * 0.3), "night restores lamps and neon fills (night fill scale 0.3, r3 lighting: magenta wash on the road)")
	root.free()


func test_race_config_field() -> void:
	var c := RaceConfig.new()
	check(c.time_of_day == "night", "RaceConfig defaults to night (the shipped look)")
	check(c.weather == "", "RaceConfig weather defaults to the preset")


## A weather override moves rain and the road, walls and audio together, and "" keeps the preset.
func test_weather_override() -> void:
	var dry_night: TimeOfDay = TimeOfDay.preset("night", "dry")
	check(not dry_night.rain and dry_night.road_wetness == 0.0 and dry_night.road_puddles == 0.0 and not dry_night.road_mirror, "dry night keeps a wet road")
	check(dry_night.wall_wet < 0.5 and dry_night.audio_wetness < 0.5, "dry night keeps wet walls or audio")
	var wet_sunset: TimeOfDay = TimeOfDay.preset("sunset", "wet")
	check(wet_sunset.rain and is_equal_approx(wet_sunset.road_wetness, 1.0) and is_equal_approx(wet_sunset.wall_wet, 1.0), "wet sunset has a dry road under the rain")
	check(not wet_sunset.road_mirror, "wet sunset must not get the planar mirror (pink sky channel)")
	check(TimeOfDay.preset("night").rain and TimeOfDay.preset("sunset", "").rain == false, "empty weather keeps the preset rain")
	check(TimeOfDay.preset("night", "wet").road_mirror, "wet night keeps the mirror")


## One real city race at day: sun with its shadow, no rain, no headlights, no street lamp spot visible.
func test_city_race_at_day() -> void:
	RaceScene.release_on_exit = false  # this test is the restore of the SHARED materials between two races: they must stay cached (changed 2026-12-15: leaving a race releases them by default)
	var cfg := RaceConfig.new()
	cfg.autopilot = true
	cfg.opponent_count = 1
	cfg.track_scene = CITY_PATH
	cfg.time_of_day = "day"
	var scene: RaceScene = (load(SCENE_PATH) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	add(scene)
	await frames(5)
	check(scene.tod.id == "day", "the race scene uses the day preset")
	var sun: DirectionalLight3D = scene.track.find_child("Sun", true, false) as DirectionalLight3D
	check(sun != null, "the city has a Sun")
	if sun != null:
		check(sun.shadow_enabled == (Settings.get_preset_id() != "low"), "sun shadow follows the preset")
		check(sun.light_energy > 1.0, "sun energy")
	check(scene.track.find_child("Moon", true, false) == null, "no moon at day")
	check(scene.track.find_child("DayBounce", true, false) != null, "day has the ground shade and warm fill (DayBounce)")
	check(scene.find_children("*", "RainFx", true, false).is_empty(), "no rain at day")
	var lit_spots: int = 0
	for n: Node in scene.track.find_children("lamp_head_*", "Light3D", true, false):
		if (n as Light3D).visible:
			lit_spots += 1
	check(lit_spots == 0, "street lamps are off at day, %d are on" % lit_spots)
	var head_on: int = 0
	for n: Node in scene.player.find_children("*", "SpotLight3D", true, false):
		if (n as SpotLight3D).visible:
			head_on += 1
	check(head_on == 0, "headlights are off at day")
	var fill: Light3D = scene.camera.get_node_or_null(RaceScene.FILL_LIGHT_NAME) as Light3D
	check(fill != null and fill.light_energy < cfg.car_fill_energy, "car fill is tuned down at day")
	var proxy: Node = scene.player.find_child(RaceScene.SHADOW_PROXY_NAME, true, false)
	check((proxy != null) == (Settings.get_preset_id() != "low"), "cars cast the sun shadow from a LOD2 proxy (not on Low)")
	if proxy != null:
		var casters: int = 0
		for n: Node in proxy.find_children("*", "MeshInstance3D", true, false):
			var mi: MeshInstance3D = n as MeshInstance3D
			if mi.is_queued_for_deletion() or not mi.visible:
				continue
			casters += 1
			# The renderer drops a directional shadow caster that the drawing camera's cull mask leaves out.
			check((mi.layers & scene.camera.cull_mask) != 0, "%s is on a layer the race camera leaves out: the car casts no sun shadow" % mi.name)
		check(casters > 0, "the sun shadow proxy has nothing that casts")
	# The real build, not a stand-in root: the shared road materials carry this hour's ROAD_TONE and ROAD_PAINT values.
	var low_preset: bool = Settings.get_preset_id() == "low"
	var road := MaterialLibrary.get_material("M_Asphalt") as ShaderMaterial
	var paint := MaterialLibrary.get_material("M_RoadPaint") as StandardMaterial3D
	var day_tone: Variant = road.get_shader_parameter("albedo_scale")
	check(day_tone != null and is_equal_approx(float(day_tone), TimeOfDay.road_tone("day", low_preset, CITY_PATH)), "day: the built road has its ROAD_TONE value (%s)" % str(day_tone))
	check(is_equal_approx(paint.albedo_color.r, float(TimeOfDay.ROAD_PAINT["day"])), "day: the built markings have the day paint (%.2f)" % paint.albedo_color.r)
	scene.queue_free()
	await frames(2)
	# the shared materials come back for a night race in the same process
	var night_cfg := RaceConfig.new()
	night_cfg.autopilot = true
	night_cfg.opponent_count = 1
	night_cfg.track_scene = CITY_PATH
	var night_scene: RaceScene = (load(SCENE_PATH) as PackedScene).instantiate() as RaceScene
	night_scene.config = night_cfg
	add(night_scene)
	await frames(5)
	check(night_scene.tod.is_night(), "default race is night")
	check(night_scene.track.find_child("Moon", true, false) != null and night_scene.track.find_child("Sun", true, false) == null, "night keeps the moon")
	var lamps_on_night: int = 0
	for n: Node in night_scene.track.find_children("lamp_head_*", "Light3D", true, false):
		if (n as Light3D).visible:
			lamps_on_night += 1
	check(lamps_on_night > 0, "street lamps are on at night")
	var win: ShaderMaterial = MaterialLibrary.get_material("M_WindowAtlas") as ShaderMaterial
	check(float(win.get_shader_parameter("glow_energy")) > 0.5, "window glow is back at night")
	var night_tone: Variant = road.get_shader_parameter("albedo_scale")
	check(night_tone != null and is_equal_approx(float(night_tone), TimeOfDay.road_tone("night", low_preset, CITY_PATH)), "night: the built road is back at its night tone (%s)" % str(night_tone))
	check(is_equal_approx(paint.albedo_color.r, MaterialLibrary.tuning.road_paint_albedo), "night: the built markings are the authored grey again (%.2f)" % paint.albedo_color.r)
	night_scene.queue_free()
	await frames(2)
	RaceScene.release_on_exit = true


func test_props_crowns_and_restore() -> void:
	var crown_mat := StandardMaterial3D.new()
	crown_mat.emission_enabled = true
	crown_mat.emission_energy_multiplier = 3.0
	var box := BoxMesh.new()
	box.material = crown_mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = box
	mm.instance_count = 1
	var crowns := MultiMeshInstance3D.new()
	crowns.name = "LedCrowns"
	crowns.multimesh = mm
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.2, 0.1, 0.1)
	paint.metallic = 0.7
	var parked := MultiMeshInstance3D.new()
	parked.name = "Parked_paint_red_lod0"
	parked.multimesh = mm
	parked.material_override = paint
	var cont := StandardMaterial3D.new()
	cont.resource_name = "M_Container_Red"
	cont.albedo_color = Color(0.45, 0.07, 0.05)
	var pane := StandardMaterial3D.new()
	pane.resource_name = "M_WindowAtlas"
	pane.albedo_color = Color(0.12, 0.15, 0.22)
	var imp: ShaderMaterial = _shader_mat(WINDOW_SHADER, "M_ImpostorAtlas")
	imp.set_shader_parameter("tint", Color(1.0, 0.2, 0.1))
	imp.set_shader_parameter("glow_energy", 2.0)
	var root := Node3D.new()
	root.add_child(crowns)
	root.add_child(parked)
	var day: TimeOfDay = TimeOfDay.preset("day")
	day.apply_materials(root)
	for m: Material in [cont, pane, imp]:
		day.tune_material(m)
	check(not crowns.visible, "day: LED crowns hidden")
	check(paint.albedo_color.r > 0.2 and paint.metallic < 0.7, "day: parked paint lighter and less metallic")
	check(cont.albedo_color.r < 0.45, "day: container paint darker")
	var tint: Color = imp.get_shader_parameter("tint")
	check(tint.r - tint.g < 0.8, "day: impostor tint desaturated")
	var night: TimeOfDay = TimeOfDay.preset("night")
	night.apply_materials(root)
	for m: Material in [cont, pane, imp]:
		night.tune_material(m)
	check(crowns.visible and is_equal_approx(crown_mat.emission_energy_multiplier, 3.0), "night: LED crowns back at full strength")
	check(paint.albedo_color.is_equal_approx(Color(0.2, 0.1, 0.1)) and is_equal_approx(paint.metallic, 0.7), "night restores parked paint")
	check(cont.albedo_color.is_equal_approx(Color(0.45, 0.07, 0.05)), "night restores container paint")
	check(pane.albedo_color.is_equal_approx(Color(0.12, 0.15, 0.22)), "night restores Istanbul pane albedo")
	check((imp.get_shader_parameter("tint") as Color).is_equal_approx(Color(1.0, 0.2, 0.1)), "night restores impostor tint")
	var sunset: TimeOfDay = TimeOfDay.preset("sunset")
	sunset.apply_materials(root)
	check(not crowns.visible and (sunset.pane_std_albedo > 1.0), "sunset: crowns hidden, Istanbul panes lighter")
	var g_night: float = float(imp.get_shader_parameter("glow_energy"))
	sunset.tune_material(imp)
	var g_sun: float = float(imp.get_shader_parameter("glow_energy"))
	check(g_night > 0.0 and g_sun < g_night * 0.2, "sunset: far impostor windows nearly dark (%f vs night %f)" % [g_sun, g_night])
	root.scene_file_path = "res://world/istanbul_maslak/istanbul_maslak.tscn"
	sunset.apply_materials(root)
	# was road_track_lift 1.5: through the sRGB tint that was x3.87 linear, a near-white road. The lift is gone (ROAD_TONE).
	check_range(sunset.road_albedo_scale, 0.9, 1.1, "sunset: Maslak road at the scan's own tone, no lift")
	var preset_was: String = Settings.get_preset_id()
	Settings.set_preset("high")  # Low has its own wet-night row for Maslak (0.6, round 3); this fact is the Medium/High road
	night.apply_materials(root)
	check(is_equal_approx(night.road_albedo_scale, 4.0), "night: Maslak road lifted")  # was 1.0 (the black road, finding L1)
	Settings.set_preset(preset_was)
	var before: String = Settings.get_preset_id()
	Settings.set_preset("low")
	sunset.apply_materials(root)
	check_range(sunset.road_albedo_scale, 0.9, 1.1, "Low (no sun shadows): no road lift either")  # was road_track_lift 1.0: same fact, new field
	Settings.set_preset(before)
	root.free()



func test_low_night_road_tint() -> void:
	var before: String = Settings.get_preset_id()
	var bogaz := Node.new()
	bogaz.scene_file_path = "res://world/istanbul_bogaz/istanbul_bogaz.tscn"
	var other := Node.new()
	other.scene_file_path = "res://world/city_01/city_01.tscn"
	var night: TimeOfDay = TimeOfDay.preset("night")
	var day: TimeOfDay = TimeOfDay.preset("day")
	Settings.set_preset("low")
	night.apply_materials(bogaz)
	# was road_low_night_tint 0.59..0.61: that 0.6 was an sRGB tint, x0.3185 once converted. ROAD_TONE holds the linear value.
	check_range(night.road_albedo_scale, 0.85, 0.95, "Low + night + Bogaz: ROAD_TONE 0.9, under the Medium/High 2.5 (was 0.3185, the old 0.6 sRGB tint)")
	check(night.road_low_night, "Low + night + Bogaz doubles the sheen")
	night.apply_materials(other)
	check_range(night.road_albedo_scale, 0.99, 1.01, "Low + night elsewhere keeps the road")  # was road_low_night_tint: same fact, new field
	day.apply_materials(bogaz)
	check(not day.road_low_night, "Low + day: no night darkening")  # was tint 1.0: the day road now has its own ROAD_TONE value
	Settings.set_preset("high")
	night.apply_materials(bogaz)  # a preset switch is picked up by the next build, which re-runs apply_materials
	check_range(night.road_albedo_scale, 2.4, 2.6, "High + night + Bogaz: the moonlit road is lifted (ROAD_TONE 2.5), not darkened")
	check(not night.road_low_night, "High + night + Bogaz keeps the sheen")
	Settings.set_preset(before)
	bogaz.free()
	other.free()


## Final production, night road: Maslak and Dolapdere lift the black night road like Bogaz, with a beam of their own, and the
## day roads of the olive-scan districts lose the scan's hue (road_desat) like Bogaz.
func test_night_road_and_day_hue_per_track() -> void:
	for t: String in ["istanbul_maslak", "istanbul_dolapdere"]:
		var path: String = "res://world/%s/%s.tscn" % [t, t]
		check(TimeOfDay.road_tone("night", false, path) > 1.5, "%s: the Medium/High night road is lifted" % t)
		check(not TimeOfDay.track_headlights(path, "night").is_empty(), "%s: night has its own beam" % t)
	for t: String in ["istanbul_maslak", "istanbul_dolapdere", "istanbul_nisantasi", "istanbul_yildirim"]:
		var d: TimeOfDay = TimeOfDay.preset("day").for_track("res://world/%s/%s.tscn" % [t, t])
		check_range(d.road_desat, 0.8, 0.9, "%s: day road hue pulled to grey" % t)


## Evening streets (2026-12-14): the lamp heads burn at a tenth of their night energy at sunset, the covers in the road are worn steel
## instead of black holes, and night gets both back. Low (no sun shadows) takes its own, darker light.
func test_street_sunsets() -> void:
	var before: String = Settings.get_preset_id()
	for t: String in ["istanbul_taksim", "istanbul_yildirim", "istanbul_nisantasi", "istanbul_dolapdere", "istanbul_galata", "istanbul_maslak"]:
		var path: String = "res://world/%s/%s.tscn" % [t, t]
		Settings.set_preset("high")
		var high: TimeOfDay = TimeOfDay.preset("sunset").for_track(path)
		check(is_equal_approx(high.lamp_energy_scale, 0.1) and is_equal_approx(high.signal_light_scale, 0.2), "%s sunset: lamps at a tenth, signals at a fifth" % t)
		Settings.set_preset("low")
		var low: TimeOfDay = TimeOfDay.preset("sunset").for_track(path)
		check(is_equal_approx(low.ambient_energy, 1.1) and low.ambient_energy < high.ambient_energy and is_equal_approx(low.sun_energy, 2.6), "%s sunset Low: less fill and the Low sun" % t)
		check(is_equal_approx(low.sun_azimuth_deg, high.sun_azimuth_deg), "%s sunset Low: the same sun direction" % t)
	Settings.set_preset(before)
	var taksim: String = "res://world/istanbul_taksim/istanbul_taksim.tscn"
	var cover := StandardMaterial3D.new()
	cover.resource_name = "M_Manhole"
	cover.albedo_color = Color(0.17, 0.165, 0.16)
	TimeOfDay.preset("sunset").for_track(taksim).tune_material(cover)
	check_range(cover.albedo_color.r, 0.31, 0.32, "sunset: the cover is worn steel")
	for hour: String in ["day", "night"]:
		TimeOfDay.preset(hour).for_track(taksim).tune_material(cover)
		check(cover.albedo_color.is_equal_approx(Color(0.17, 0.165, 0.16)), "%s: the cover keeps its authored iron" % hour)
	var root := Node3D.new()
	var lamp := OmniLight3D.new()
	lamp.name = "lamp_head_001"
	lamp.light_energy = 20.0
	root.add_child(lamp)
	TimeOfDay.preset("sunset").for_track(taksim).apply_lights(root)
	check_range(lamp.light_energy, 1.99, 2.01, "sunset: a tenth of the lamp")
	TimeOfDay.preset("night").for_track(taksim).apply_lights(root)
	check_range(lamp.light_energy, 19.99, 20.01, "night: the full lamp again")
	root.free()

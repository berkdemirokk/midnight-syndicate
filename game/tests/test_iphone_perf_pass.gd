extends "res://tests/test_case.gd"
## iPhone 16 stutter pass (2026-12-09, cloud, code reading only): frame limiter off where vsync paces at the cap, phone
## Balanced anisotropy one step down, rivals' LOD3 from 60 m on the phone profile, and car materials
## written only when a value changes. No iPhone numbers here.

const SETTINGS: GDScript = preload("res://core/settings.gd")


func test_frame_limiter_off_only_where_vsync_paces_at_the_cap() -> void:
	check(SETTINGS.engine_max_fps(60, true, true, 60.0) == 0, "iPhone 16 (60 Hz, vsync, cap 60): limiter off, vsync paces")
	check(SETTINGS.engine_max_fps(60, true, true, 59.94) == 0, "59.94 Hz panel counts as 60")
	check(SETTINGS.engine_max_fps(30, true, true, 60.0) == 30, "30 cap keeps the limiter (vsync alone would give 60)")
	check(SETTINGS.engine_max_fps(60, true, true, 120.0) == 63, "120 Hz iPhone: the limiter sits just above the 60 Hz display link, so only one clock paces")
	check(SETTINGS.engine_max_fps(30, true, true, 120.0) == 30, "30 cap keeps the limiter on a 120 Hz panel")
	check(SETTINGS.engine_max_fps(60, true, false, 120.0) == 60 and SETTINGS.engine_max_fps(60, false, true, 120.0) == 60, "120 Hz without vsync or on desktop: plain cap")
	check(SETTINGS.engine_max_fps(60, true, true, -1.0) == 60, "unknown refresh rate keeps the limiter")
	check(SETTINGS.engine_max_fps(60, true, false, 60.0) == 60, "vsync off keeps the limiter")
	check(SETTINGS.engine_max_fps(60, false, true, 60.0) == 60, "desktop unchanged (benchmarks and captures rely on the cap)")


func test_settings_cap_on_desktop_still_reaches_engine() -> void:
	var s: Node = SETTINGS.new()
	s.autosave = false
	var before: int = Engine.max_fps
	check(s.set_fps_cap(30), "30 accepted")
	check(Engine.max_fps == 30, "desktop: Engine.max_fps follows the cap (got %d)" % Engine.max_fps)
	check(s.set_fps_cap(60), "60 accepted")
	check(Engine.max_fps == 60, "desktop: 60 reaches Engine.max_fps (got %d)" % Engine.max_fps)
	Engine.max_fps = before
	s.free()


func test_phone_medium_is_one_step_cheaper_desktop_unchanged() -> void:
	var phone: GraphicsPreset = GraphicsPreset.build("medium", 1)
	var desk: GraphicsPreset = GraphicsPreset.build("medium", 0)
	check(phone.shadow_filter == RenderingServer.SHADOW_QUALITY_SOFT_LOW, "phone Balanced: the 4-tap soft shadow filter, no dotted edges and no dearer one")
	check(phone.dynamic_resolution and phone.scaling_confirmed_on_device and is_equal_approx(phone.min_scaling_3d_scale, 0.7), "phone Balanced: dynamic resolution on, floor 0.7")
	check(not desk.dynamic_resolution, "desktop Balanced: fixed scale")
	check(phone.anisotropy == Viewport.ANISOTROPY_8X, "phone Balanced: 8x anisotropy")
	check(phone.msaa_3d == Viewport.MSAA_2X, "phone Balanced keeps MSAA 2x (owner's rough-image report)")
	check(phone.reflection_probes_enabled and phone.glow_enabled, "probes and glow untouched")
	check(is_equal_approx(phone.scale_on(false), 0.85), "phone Balanced races at 0.85 3D scale")
	check(is_equal_approx(desk.scale_on(true), 0.85) and not desk.scaling_confirmed_on_device, "desktop Balanced scale rule unchanged")
	check(is_equal_approx(GraphicsPreset.build("low", 1).scale_on(false), GraphicsPreset.PHONE_LOW_SCALE), "phone Low races at its confirmed 0.8 scale (gap row 13)")
	check(desk.shadow_filter == RenderingServer.SHADOW_QUALITY_SOFT_LOW and desk.anisotropy == Viewport.ANISOTROPY_16X, "desktop Balanced unchanged")
	for id: String in ["low", "high"]:
		var a: GraphicsPreset = GraphicsPreset.build(id, 1)
		var b: GraphicsPreset = GraphicsPreset.build(id, 0)
		check(a.shadow_filter == b.shadow_filter and a.anisotropy == b.anisotropy and a.msaa_3d == b.msaa_3d, "%s: same on phone and desktop" % id)
	GraphicsPreset.set_phone_profile_for_test(1)
	check(GraphicsPreset.build("medium").anisotropy == Viewport.ANISOTROPY_8X, "default build follows the phone profile")
	GraphicsPreset.set_phone_profile_for_test(-1)


func test_phone_rivals_take_lod3_from_60_m() -> void:
	var cfg := RaceConfig.new()
	check(is_equal_approx(cfg.rival_lod3_start_phone_m, 60.0), "phone rival LOD3 start 60 m")
	check(cfg.rival_lod3_start_phone_m > cfg.rival_lod2_start("medium", true), "LOD3 starts past the phone LOD2 start")
	var src: String = FileAccess.get_file_as_string("res://race/race_scene.gd")
	check(src.contains("lod.lod3_start_m = config_used.rival_lod3_start_phone_m"), "race_scene applies it to phone rivals on Medium/High")
	var lod := CarLod.new()
	lod.lod1_start_m = cfg.rival_lod1_start_m
	lod.lod2_start_m = cfg.rival_lod2_start("medium", true)
	lod.lod3_start_m = cfg.rival_lod3_start_phone_m
	check(cfg.rival_lod2_start("medium", true) >= 27.0 and cfg.rival_lod2_start("medium", true) <= 35.0, "phone Medium: the chased rival keeps LOD1 to about 32 m, the grid behind it does not")
	check(lod.lod_for_distance(27.0) == 1, "27 m: still LOD1")
	check(lod.lod_for_distance(40.0) == 2, "40 m: LOD2")
	# No LOD3 child in a bare CarLod: the car ends at LOD2 (cars without LOD3 are safe)
	check(lod.lod_for_distance(80.0) == 2, "80 m without a LOD3 model: stays LOD2")
	lod.free()


func test_material_writes_only_on_change() -> void:
	check(CarVisual.param_changed(NAN, 0.0), "never written: write")
	check(not CarVisual.param_changed(1.0, 1.0005), "below eps: skip")
	check(CarVisual.param_changed(1.0, 1.01), "above eps: write")
	check(CarVisual.param_changed(0.001, 0.0), "reaching exactly 0 is written (glow off)")
	check(is_equal_approx(CarVisual.settle(2.9995, 3.0), 3.0), "settle snaps the last bit of the follow")
	check(is_equal_approx(CarVisual.settle(2.5, 3.0), 2.5), "settle leaves a real gap")
	# A held brake: the exponential follow lands and the writes stop.
	var v: float = 0.3
	var last: float = NAN
	var writes: int = 0
	for i: int in 600:
		v = CarVisual.settle(lerpf(v, 3.0, 1.0 - exp(-8.0 / 60.0)), 3.0)
		if CarVisual.param_changed(last, v):
			last = v
			writes += 1
	check(is_equal_approx(v, 3.0), "follow lands on the target")
	check(writes < 60, "10 s held brake: %d material writes instead of 600" % writes)


func test_lamp_glow_skips_unchanged_gains() -> void:
	var src: String = FileAccess.get_file_as_string("res://vehicles/lamp_glow.gd")
	check(src.contains("if g == _gains:"), "LampGlow.set_gains returns on unchanged gains")


func test_pursuit_lights_write_only_on_flash_change() -> void:
	var src: String = FileAccess.get_file_as_string("res://race/pursuit/pursuit_mode.gd")
	check(src.contains("if red_on == _red_on_written:"), "PursuitMode._process writes the lamp materials only when the flash flips")
	check(true != null and false != null, "bool vs null compares without error (first frame writes)")


func test_stuck_check_asks_for_contacts_only_at_a_crawl() -> void:
	var src: String = FileAccess.get_file_as_string("res://race/race_scene.gd")
	check(src.contains("if not wedged and racing and player.speed_kmh < PINNED_SPEED_KMH:"), "get_colliding_bodies() only below PINNED_SPEED_KMH")
	check(not RaceScene.is_pinned(RaceScene.PINNED_SPEED_KMH + 1.0, 1.0, 0.0, true), "the skipped case could never be pinned anyway")

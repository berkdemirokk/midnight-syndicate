extends "res://tests/test_case.gd"
## Reduced motion: blur taps by preset and level; OFF leaves no blur, no speed shake and no nitro kick (gain 0).


func test_blur_taps_and_motion_gain() -> void:
	check(PostFx.blur_taps_for("low", "high") == 0, "low preset has no blur")
	# The speed blur is off since 2026-11-30; the taps serve the nitro-only blur (2026-12-09). OFF: none; LOW: at most 3.
	for preset: String in ["low", "medium", "high"]:
		check(PostFx.blur_taps_for(preset, "off") == 0, "no blur on %s with reduced motion off" % preset)
		check(PostFx.blur_taps_for(preset, "low") <= 3, "at most 3 taps on %s with reduced motion low" % preset)
	check(PostFx.blur_taps_for("medium", "high") == 0, "no blur taps since 2026-12-15, nitro included")
	check(ChaseCamera.motion_gain("off") == 0.0, "off gives zero shake and kick gain")
	check(ChaseCamera.motion_gain("low") == 0.5, "low gives half gain")
	check(ChaseCamera.motion_gain("high") == 1.0, "high gives full gain")


func test_off_gives_zero_blur_and_high_keeps_it() -> void:
	var prev_preset: String = Settings.get_preset_id()
	var prev_motion: String = Settings.reduced_motion
	var prev_autosave: bool = Settings.autosave
	Settings.autosave = false
	check(not Settings.set_reduced_motion("bogus"), "unknown level must be rejected")
	Settings.set_preset("high")
	Settings.set_reduced_motion("off")
	var fx := PostFx.new()
	add(fx)
	await frames(2)
	var mat: ShaderMaterial = fx._rect.material as ShaderMaterial
	fx.set_time_of_day("night")
	fx.set_speed(300.0, true)
	await frames(60)
	check(fx.get_blur() == 0.0, "OFF must give zero blur, got %.3f" % fx.get_blur())
	check(int(mat.get_shader_parameter("blur_taps")) == 0, "OFF must set blur_taps to 0")
	Settings.set_reduced_motion("high")
	fx.set_speed(300.0, false)
	await frames(60)
	check(fx.get_blur() == 0.0, "high must not bring the removed speed blur back, got %.2f" % fx.get_blur())
	check(int(mat.get_shader_parameter("blur_taps")) == 0, "no blur taps on High either (2026-12-15)")
	Settings.set_preset(prev_preset)
	Settings.set_reduced_motion(prev_motion)
	Settings.autosave = prev_autosave
	await cleanup([fx])


## Runs a ChaseCamera at speed_kmh with nitro on under a reduced_motion level.
## Returns [largest speed-shake offset, settled FOV, base FOV for the speed] (the base FOV has no kick).
func _motion_probe(level: String, speed_kmh: float) -> Array:
	Settings.set_reduced_motion(level)
	var cam := ChaseCamera.new()
	add(cam)
	var car := ArcadeCar.new()
	car.speed_kmh = speed_kmh
	car.nitro_active = true
	cam.target = car  # set after add(): snap() in _ready would read a car that is not in the tree
	var shake: float = 0.0
	for i: int in 12:
		cam._shake_clock += 0.0137
		shake = maxf(shake, cam._speed_shake_offset(Basis.IDENTITY).length())
	for i: int in 120:
		cam._update_lens(1.0 / 60.0)
	var result: Array = [shake, cam.fov, cam.compute_base_fov()]
	cam.target = null
	car.free()
	await cleanup([cam])
	return result


func test_reduced_motion_gates_speed_shake_and_nitro_kick() -> void:
	var prev_motion: String = Settings.reduced_motion
	var prev_shake: float = Settings.camera_shake
	var prev_autosave: bool = Settings.autosave
	Settings.autosave = false
	Settings.set_camera_shake(0.6)
	var off_shake: Array = await _motion_probe("off", 280.0)
	var low_shake: Array = await _motion_probe("low", 280.0)
	var high_shake: Array = await _motion_probe("high", 280.0)
	check(off_shake[0] == 0.0, "OFF must give zero speed shake, got %.5f" % off_shake[0])
	# No speed shake on any level since 2026-12-15 (owner: it tired the eyes); the nitro kick gate below still matters.
	check(high_shake[0] == 0.0 and low_shake[0] == 0.0, "no speed shake on HIGH or LOW, got %.5f / %.5f" % [high_shake[0], low_shake[0]])
	var off_fov: Array = await _motion_probe("off", 100.0)
	var high_fov: Array = await _motion_probe("high", 100.0)
	check(absf(off_fov[1] - off_fov[2]) < 0.05, "OFF must give no nitro kick: fov %.2f vs base %.2f" % [off_fov[1], off_fov[2]])
	check(absf(high_fov[1] - high_fov[2]) < 0.05, "no nitro kick on any level since 2026-12-15 (one lens): fov %.2f vs base %.2f" % [high_fov[1], high_fov[2]])
	Settings.set_reduced_motion(prev_motion)
	Settings.set_camera_shake(prev_shake)
	Settings.autosave = prev_autosave


## Corner lead and hit kick: gone with reduced motion off, leaning into the corner otherwise, and the kick dies within 1 s.
func test_corner_lead_and_hit_kick_follow_reduced_motion() -> void:
	var prev_motion: String = Settings.reduced_motion
	var prev_autosave: bool = Settings.autosave
	Settings.autosave = false
	var results: Array = []
	for level: String in ["off", "high"]:
		Settings.set_reduced_motion(level)
		var cam := ChaseCamera.new()
		add(cam)
		var car := add(ArcadeCar.new()) as ArcadeCar  # in the tree: the camera reads its interpolated transform
		car.speed_kmh = 100.0
		cam.target = car  # set after add(), like _motion_probe
		cam.snap()
		var base: Vector3 = cam._look_point(Transform3D.IDENTITY)
		car.steer_angle_rad = 0.35  # positive = right
		cam._on_car_hit(20000.0, Vector3.ZERO)
		for i: int in 30:
			cam._update_feel(1.0 / 60.0)
		var right: Vector3 = cam._dir.cross(Vector3.UP)
		results.append([cam.kick_back_m, (cam._look_point(Transform3D.IDENTITY) - base).dot(right)])
		for i: int in 60:
			cam._update_feel(1.0 / 60.0)
		results.append(cam.hit_kick)
		cam.target = null
		await cleanup([cam, car])
	check(absf(results[0][0]) < 0.01 and absf(results[0][1]) < 0.01, "OFF must give no hit kick and no corner lead: %s" % [results[0]])
	check(results[2][1] > 0.02, "high motion must lead the look point to the right on a right steer: %s" % [results[2]])
	check(results[3] < 0.05, "hit kick must decay below 0.05 within 1 s, got %.3f" % results[3])
	Settings.set_reduced_motion(prev_motion)
	Settings.autosave = prev_autosave


## OFF freezes the showroom: the slow path and the intro dolly do not move (needs a GPU, so skipped headless).
func test_reduced_motion_off_freezes_showroom_camera() -> void:
	if not MainMenu.showroom_enabled:
		return
	var prev_motion: String = Settings.reduced_motion
	var prev_autosave: bool = Settings.autosave
	Settings.autosave = false
	Settings.set_reduced_motion("off")
	var stage: Node3D = add((load(MainMenu.STAGE_SCRIPT) as Script).new()) as Node3D
	await frames(1)
	var yaw0: float = stage.call("camera_yaw_deg")
	var pos0: Vector3 = (stage.get("camera") as Camera3D).position
	await frames(30)
	check(is_equal_approx(stage.call("camera_yaw_deg"), yaw0), "OFF must hold the showroom yaw")
	check(((stage.get("camera") as Camera3D).position).is_equal_approx(pos0), "OFF must hold the showroom camera")
	Settings.set_reduced_motion(prev_motion)
	Settings.autosave = prev_autosave
	await cleanup([stage])


## The Settings screen shows the stored level and its selector writes Settings.reduced_motion.
func test_settings_motion_selector_writes_reduced_motion() -> void:
	var prev_motion: String = Settings.reduced_motion
	var prev_autosave: bool = Settings.autosave
	Settings.autosave = false
	Settings.set_reduced_motion("low")
	var menu: Node = add((load("res://ui/menus/settings_menu.tscn") as PackedScene).instantiate())
	await frames(2)
	var opt: OptionButton = menu.get("_motion_opt")
	check(opt.selected == Settings.REDUCED_MOTION_LEVELS.find("low"), "the selector shows the stored level")
	for i: int in Settings.REDUCED_MOTION_LEVELS.size():
		opt.select(i)
		opt.item_selected.emit(i)
		check(Settings.reduced_motion == Settings.REDUCED_MOTION_LEVELS[i], "selector index %d must set %s" % [i, Settings.REDUCED_MOTION_LEVELS[i]])
	Settings.set_reduced_motion(prev_motion)
	Settings.autosave = prev_autosave
	await cleanup([menu])

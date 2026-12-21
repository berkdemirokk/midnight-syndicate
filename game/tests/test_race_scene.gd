extends "res://tests/test_case.gd"
## Race scene assembly tests (race/race_scene.gd, race/race_config.gd, vehicles/car_factory.gd, car_visual.gd).
## Runs on the development circuit with the autopilot on. Run at --fixed-fps 60 so frames are physics ticks.

const SCENE_PATH: String = "res://race/race_scene.tscn"
const SPEC_PATH: String = "res://vehicles/specs/noctra_sable.tres"
const MISSING_PATH: String = "res://does_not_exist/none.tscn"
const CITY_TRACK_PATH: String = "res://world/city_01/city_01.tscn"
const GRID_WAIT_FRAMES: int = 60 * 6  ## 1.5 s grid beat plus 3 s countdown, with margin
const RACE_MAX_FRAMES: int = 60 * 240  ## a one-lap race on the dev circuit ends well inside this
const WHEEL_TOL_M: float = 0.001
const SAVE_TEST_PATH: String = "user://test_race_scene_save.json"

var _ticks: Array[int] = []
var _race_started_count: int = 0


func _cfg(autopilot: bool, laps: int, opponents: int) -> RaceConfig:
	var c := RaceConfig.new()
	c.autopilot = autopilot
	c.laps = laps
	c.opponent_count = opponents
	# These tests cover the dev fallbacks on purpose: force them, whatever real assets exist.
	c.track_scene = MISSING_PATH
	c.car_scene = MISSING_PATH
	return c


func _make_scene(cfg: RaceConfig) -> RaceScene:
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	var scene: RaceScene = packed.instantiate() as RaceScene
	scene.config = cfg
	add(scene)
	return scene


func _on_tick(n: int) -> void:
	_ticks.append(n)


func _on_started() -> void:
	_race_started_count += 1


func test_scene_instantiates_without_errors() -> void:
	var scene: RaceScene = _make_scene(_cfg(false, 1, 5))
	await frames(2)
	check(scene.race != null, "race manager was not created")
	check(scene.track != null and scene.track.length > 1000.0, "track length below 1 km: %s" % str(scene.track.length if scene.track != null else -1.0))
	check(scene.cars.size() == 6, "expected 6 cars, got %d" % scene.cars.size())
	check(scene.player == scene.cars[scene.cars.size() - 1], "player must take the last grid slot")
	check(scene.race != null and scene.race.state == RaceManager.State.GRID, "a new race must start at GRID")
	check(scene.hud != null and scene.pause_menu != null and scene.results_screen != null, "HUD, pause or results missing")
	check(not scene.results_screen.visible, "results screen must start hidden")
	await cleanup([scene])


func test_countdown_runs_and_race_starts() -> void:
	_ticks.clear()
	_race_started_count = 0
	var scene: RaceScene = _make_scene(_cfg(true, 1, 3))
	await frames(2)
	# the default view, not the one the user's profile saved (user://camera_view.cfg "bumper" puts GO in HOOD)
	scene.camera.view_store_path = "user://test_race_scene_camera_view.cfg"
	scene.camera.apply_view(ChaseCamera.DEFAULT_VIEW)
	scene.race.countdown_tick.connect(_on_tick)
	scene.race.race_started.connect(_on_started)
	await frames(GRID_WAIT_FRAMES)
	check(_ticks == [3, 2, 1, 0], "countdown ticks were %s, expected [3, 2, 1, 0]" % str(_ticks))
	check(_race_started_count == 1, "race_started fired %d times" % _race_started_count)
	check(scene.race.state == RaceManager.State.RACING, "race state after GO is %d, expected RACING" % scene.race.state)
	check(scene.camera.mode == ChaseCamera.Mode.CHASE, "camera must be in CHASE at GO")
	await cleanup([scene])


func test_autopilot_completes_one_lap_with_results() -> void:
	var prev_profile_path: String = GameState.save_path
	GameState.open_profile(SAVE_TEST_PATH)
	var scene: RaceScene = _make_scene(_cfg(true, 1, 3))
	var shown: bool = false
	for i: int in RACE_MAX_FRAMES:
		await frames(1)
		if scene.results_screen.visible:
			shown = true
			break
	check(shown, "results screen never appeared")
	check(scene.last_results.size() == 4, "results had %d rows, expected 4" % scene.last_results.size())
	var player_seen: bool = false
	for r: Dictionary in scene.last_results:
		if bool(r.get("is_player", false)):
			player_seen = true
			check(float(r.get("total_time", 0.0)) > 20.0, "player lap time implausibly short")
	check(player_seen, "player missing from results")
	var wm_layer: CanvasLayer = scene.find_child("DevWatermarkLayer", true, false) as CanvasLayer
	check(wm_layer != null and wm_layer.layer > RaceScene.OVERLAY_LAYER, "dev watermark must sit above the results overlay")
	metric("results_rows", scene.last_results.size())
	if scene.last_results.size() > 0:
		metric("winner_time_s", float(scene.last_results[0].get("total_time", 0.0)))
	GameState.open_profile(prev_profile_path)
	await cleanup([scene])


func test_results_bound_the_wait_for_unfinished_rivals() -> void:
	var race := RaceManager.new()
	race.finish_wait_s = 5.0  # pins the wait-then-extrapolate rule, independent of the tuned default
	var track := Track.new()
	track.length = 1000.0
	race._track = track
	race.total_laps = 1
	race.state = RaceManager.State.RACING
	var player_racer := RaceManager.Racer.new()
	player_racer.is_player = true
	var close_rival := RaceManager.Racer.new()
	var unfinished_rival := RaceManager.Racer.new()
	unfinished_rival.distance = 700.0
	race._racers.assign([player_racer, close_rival, unfinished_rival])
	var results: Array[Dictionary] = []
	race.race_finished.connect(func(rows: Array[Dictionary]) -> void: results.assign(rows))
	race.race_time = 60.0
	race._finish(player_racer)
	race.race_time = 62.0
	race._finish(close_rival)
	race._check_finish()
	check(results.is_empty(), "nearby rivals must still have time to finish")
	race.race_time = 65.0
	race._check_finish()
	check(results.size() == 3, "results must include all racers within five seconds of the player finishing")
	if results.size() == 3:
		check(results[0]["is_player"] and results[0]["total_time"] == 60.0, "player's recorded finish changed")
		check(results[1]["total_time"] == 62.0, "rival's recorded finish changed")
		check(is_equal_approx(float(results[2]["total_time"]), 65.0 * 1000.0 / 700.0),
			"unfinished rival must keep the progress-based estimate")
	race.free()
	track.free()


func test_pause_toggles_tree_paused() -> void:
	var scene: RaceScene = _make_scene(_cfg(true, 1, 2))
	await frames(2)
	scene.pause_menu.pause()
	check(scene.get_tree().paused, "pause() did not pause the tree")
	scene.pause_menu.resume()
	check(not scene.get_tree().paused, "resume() did not unpause the tree")
	await cleanup([scene])


func test_reset_car_puts_displaced_car_back_on_line() -> void:
	var scene: RaceScene = _make_scene(_cfg(true, 3, 2))
	for i: int in RACE_MAX_FRAMES:
		await frames(1)
		if scene.race.state == RaceManager.State.RACING:
			break
	await frames(120)
	var car: ArcadeCar = scene.player
	var flipped := Transform3D(Basis(Vector3(0.0, 0.0, 1.0), PI), car.global_position + Vector3(25.0, 6.0, 0.0))
	car.reset_to(flipped)
	await frames(30)
	# Sends the real reset_car action, so the wiring in RaceScene._unhandled_input is covered too.
	var ev := InputEventAction.new()
	ev.action = "reset_car"
	ev.pressed = true
	Input.parse_input_event(ev)
	await frames(1)
	check(car.linear_velocity.length() < 0.01, "reset car still moving: %.3f m/s" % car.linear_velocity.length())
	check(car.global_basis.y.dot(Vector3.UP) > 0.999, "reset car is not upright")
	var lateral: float = absf(scene.track.get_lateral_offset(car.global_position))
	check(lateral < 0.3, "reset car is %.3f m off the line" % lateral)
	var fwd: Vector3 = -car.global_basis.z
	var tangent: Vector3 = scene.track.get_tangent_at(scene.track.get_progress(car.global_position))
	check(fwd.dot(tangent) > 0.99, "reset car does not face forward")
	metric("reset_lateral_m", lateral)
	await cleanup([scene])


func test_retry_gives_fresh_race_at_grid() -> void:
	var scene: RaceScene = _make_scene(_cfg(true, 1, 2))
	for i: int in RACE_MAX_FRAMES:
		await frames(1)
		if scene.race.state == RaceManager.State.RACING:
			break
	var old_race: RaceManager = scene.race
	check(old_race.state == RaceManager.State.RACING, "race did not start before retry")
	scene.retry()
	await frames(2)
	check(scene.race != old_race, "retry kept the old race manager")
	check(scene.race.state == RaceManager.State.GRID, "retried race state %d, expected GRID" % scene.race.state)
	check(not scene.results_screen.visible, "results screen still visible after retry")
	await cleanup([scene])


func test_missing_scenes_use_fallbacks() -> void:
	var c := _cfg(true, 1, 2)
	c.track_scene = MISSING_PATH
	c.car_scene = MISSING_PATH
	var scene: RaceScene = _make_scene(c)
	await frames(30)
	check(scene.dev_track_used, "development circuit was not used for a missing track")
	check(scene.dev_car_used, "dev mule was not used for a missing car")
	check(scene.race != null and scene.race.get_car_count() == 3, "fallback race has the wrong car count")
	await cleanup([scene])


func test_wheels_follow_wheel_positions() -> void:
	var scene: RaceScene = _make_scene(_cfg(true, 1, 2))
	await frames(10)
	var worst_grid: float = _worst_wheel_error(scene.player)
	check(worst_grid < WHEEL_TOL_M, "grid wheel error %.6f m (limit 1 mm)" % worst_grid)
	for i: int in GRID_WAIT_FRAMES:
		await frames(1)
		if scene.race.state == RaceManager.State.RACING:
			break
	await frames(120)
	var worst_race: float = _worst_wheel_error(scene.player)
	check(worst_race < WHEEL_TOL_M, "racing wheel error %.6f m (limit 1 mm)" % worst_race)
	metric("wheel_error_grid_m", worst_grid)
	metric("wheel_error_racing_m", worst_race)
	await cleanup([scene])


func test_paint_sets_body_albedo() -> void:
	var scene: RaceScene = _make_scene(_cfg(true, 1, 1))
	await frames(2)
	var cv: CarVisual = scene.player.get_node("CarVisual") as CarVisual
	cv.set_paint(Color(1.0, 0.0, 0.0))
	var body: MeshInstance3D = scene.player.get_node("Visual/DevCar/body") as MeshInstance3D
	var mat: StandardMaterial3D = body.get_active_material(0) as StandardMaterial3D
	check(mat != null, "body has no duplicated paint material")
	if mat != null:
		check(mat.albedo_color.r > 0.99 and mat.albedo_color.g < 0.01, "paint not applied to body")
	await cleanup([scene])


## Real city track, dev car, so the wet road and the car fill light are the real ones.
func _cfg_city(autopilot: bool, opponents: int) -> RaceConfig:
	var c := RaceConfig.new()
	c.autopilot = autopilot
	c.laps = 1
	c.opponent_count = opponents
	c.track_scene = CITY_TRACK_PATH
	c.car_scene = MISSING_PATH
	return c


func test_planar_reflection_bound_on_real_track_by_preset() -> void:
	var prev_preset: String = Settings.get_preset_id()
	var prev_autosave: bool = Settings.autosave
	Settings.autosave = false
	Settings.set_preset("high")
	var cfg: RaceConfig = _cfg_city(true, 1)
	var scene: RaceScene = _make_scene(cfg)
	await frames(3)
	check(not scene.dev_track_used, "city_01 did not load, so the reflection test would use the dev circuit")
	check(scene._road_mats.size() > 0, "no M_Asphalt wet_asphalt material found on the city road")
	var refl: PlanarReflection = scene.find_child(RaceScene.REFLECTION_NAME, true, false) as PlanarReflection
	check(refl != null, "High: planar reflection node missing on the real track")
	if refl != null:
		check(refl.is_enabled(), "High: planar reflection not enabled")
		check(absf(refl.resolution_fraction - cfg.reflection_fraction_high) < 0.0001, "High: mirror fraction %.3f" % refl.resolution_fraction)
	for m: ShaderMaterial in scene._road_mats:
		check(m.get_shader_parameter("planar_reflection") != null, "High: road material not bound to the mirror texture")
		check(m.get_shader_parameter("planar_enabled") == 1.0, "High: road material mirror flag off")
	var road_meshes: int = 0
	for n: Node in scene.track.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi.mesh != null and _has_asphalt(mi):
			road_meshes += 1
			check(mi.layers == RaceScene.ROAD_LAYER_BIT, "road mesh %s is not on the road layer" % mi.name)
	check(road_meshes > 0, "no road mesh carries the wet asphalt material")
	Settings.set_preset("medium")
	await frames(1)
	# Lead decision 2026-11-24: Medium has no planar mirror (draw-call budget 350); it relies on
	# the wet shader's lamp streaks and the reflection probes.
	check(scene.find_child(RaceScene.REFLECTION_NAME, true, false) == null, "Medium: planar reflection must be absent")
	Settings.set_preset("low")
	await frames(1)
	check(scene.find_child(RaceScene.REFLECTION_NAME, true, false) == null, "Low: planar reflection must be absent")
	for m: ShaderMaterial in scene._road_mats:
		check(m.get_shader_parameter("planar_enabled") == 0.0, "Low: road material mirror flag still on")
	Settings.set_preset(prev_preset)
	Settings.autosave = prev_autosave
	await cleanup([scene])


func test_car_fill_light_reaches_only_the_car_layer() -> void:
	var scene: RaceScene = _make_scene(_cfg_city(true, 2))
	await frames(3)
	var fill_bit: int = 1 << RaceScene.CAR_FILL_LAYER
	var light_mask: int = fill_bit | CarLod.MIRROR_LAYER_BIT  ## cars and their mirror-only copy
	var fill: OmniLight3D = scene.camera.get_node_or_null(RaceScene.FILL_LIGHT_NAME) as OmniLight3D
	check(fill != null, "car fill light missing under the chase camera")
	if fill != null:
		check(fill.light_cull_mask == light_mask, "fill light mask %d, expected only the car layers %d" % [fill.light_cull_mask, light_mask])
		check(not fill.shadow_enabled, "fill light must not cast shadows")
		check(is_equal_approx(fill.omni_attenuation, 0.1 if scene.tod.is_night() else 1.0), "only night uses softer car light falloff")
	var rim: DirectionalLight3D = scene.camera.get_node_or_null(RaceScene.RIM_LIGHT_NAME) as DirectionalLight3D
	check(rim != null, "car rim light missing under the chase camera")
	if rim != null:
		check(rim.light_cull_mask == light_mask, "rim light mask %d, expected only the car layers %d" % [rim.light_cull_mask, light_mask])
		check(not rim.shadow_enabled, "rim light must not cast shadows")
		var dir: Vector3 = -rim.basis.z  # travel direction in camera space: toward the lens (+z) and down
		check(dir.z > 0.5 and dir.y < 0.0, "rim light must shine from beyond the car toward the camera, got %s" % dir)
	var car_meshes: int = 0
	for car: ArcadeCar in scene.cars:
		for n: Node in car.find_children("*", "MeshInstance3D", true, false):
			var mi: MeshInstance3D = n as MeshInstance3D
			if (mi.layers & CarLod.MIRROR_LAYER_BIT) != 0:
				check(mi.layers == CarLod.MIRROR_LAYER_BIT, "mirror-only car mesh %s is visible to the main camera (layers %d)" % [mi.name, mi.layers])
				continue
			car_meshes += 1
			check((mi.layers & fill_bit) != 0, "car mesh %s is not on the car fill layer" % mi.name)
			check((mi.layers & scene.camera.cull_mask) != 0, "car mesh %s is invisible to the chase camera" % mi.name)
	check(car_meshes > 0, "no car meshes found")
	var track_meshes: int = 0
	for n: Node in scene.track.find_children("*", "MeshInstance3D", true, false):
		var tm: MeshInstance3D = n as MeshInstance3D
		track_meshes += 1
		check((tm.layers & fill_bit) == 0, "track mesh %s is on the car fill layer" % tm.name)
	check(track_meshes > 0, "no track meshes found")
	await cleanup([scene])


func test_finished_race_pays_table_rewards() -> void:
	var prev_path: String = GameState.save_path
	GameState.open_profile(SAVE_TEST_PATH)
	GameState.reset_profile()  # An earlier autopilot win would trigger the three-star replay discount.
	var scene: RaceScene = _make_scene(_cfg(true, 1, 3))
	await frames(2)
	var cash0: int = GameState.get_cash()
	var rep0: int = GameState.get_rep()
	var done0: Array = ((GameState.profile["goals"] as Dictionary)["done"] as Array).duplicate()
	var paid0: Array = (GameState.profile["milestones_paid"] as Array).duplicate()
	scene._on_race_finished(_results(1, 4))
	var goal_cash: int = 0  # a first win also completes goals; their one-time cash is paid on the same results screen
	for id: Variant in (GameState.profile["goals"] as Dictionary)["done"]:
		if not done0.has(id):
			goal_cash += preload("res://core/goals.gd").reward(str(id))
	# Career milestones (first win) also pay once on that screen.
	for id: Variant in GameState.profile["milestones_paid"]:
		if not paid0.has(id):
			goal_cash += DistrictCatalog.milestone_cash(str(id))
	var race_cash: int = GameState.get_cash() - cash0 - goal_cash
	check(race_cash == GameState.REWARD_CASH[0], "1st paid %d cash (goals and milestones %d apart), table says %d" % [race_cash, goal_cash, GameState.REWARD_CASH[0]])
	check(GameState.get_rep() - rep0 == GameState.REWARD_REP[0], "1st paid %d rep, table says %d" % [GameState.get_rep() - rep0, GameState.REWARD_REP[0]])
	check(scene.results_screen.visible, "results screen not shown after the finish")
	cash0 = GameState.get_cash()
	var settled := GameState.profile.duplicate(true)
	scene._on_race_finished(_results(1, 4))
	check(GameState.profile == settled, "duplicate finish changed the profile")
	scene._set_results_up(false)  # replay hides the overlay without starting a new race
	scene._on_race_finished(_results(1, 4))
	check(GameState.profile == settled and not scene._results_up, "duplicate finish interrupted replay or paid twice")
	GameState.open_profile(SAVE_TEST_PATH)
	check(GameState.get_cash() == cash0 and GameState.get_rep() == settled["rep"], "saved payout changed after reload")
	check(GameState.profile["stats"]["races"] == 1 and GameState.profile["stats"]["wins"] == 1, "saved finish counted incorrectly")
	check(GameState.profile["goals"]["claimed"].has("first_win"), "saved first win goal claim missing")
	check(GameState.profile["milestones_paid"].has("first_win"), "saved first win milestone missing")
	check(GameState.goals_unclaimed().is_empty() and DistrictCatalog.milestones_due(GameState.profile).is_empty(), "reloaded win can claim rewards twice")
	scene.retry()
	await frames(3)
	scene._on_race_finished(_results(6, 6))
	check(scene.last_results.size() == 6, "retry must accept a new finish")
	check(GameState.get_cash() == cash0, "6th place is past the table and must pay no cash")
	GameState.open_profile(prev_path)
	await cleanup([scene])


func test_nitro_capture_hook_is_off_by_default() -> void:
	check(RaceConfig.new().force_nitro_above_kmh <= 0.0, "force_nitro_above_kmh must default to off")


func _has_asphalt(mi: MeshInstance3D) -> bool:
	for s: int in mi.mesh.get_surface_count():
		var mat: Material = mi.get_surface_override_material(s)
		if mat == null:
			mat = mi.mesh.surface_get_material(s)
		if mat is ShaderMaterial and mat.resource_name == "M_Asphalt":
			return true
	return false


## Finish rows for the reward test: the player takes player_pos, rows in finishing order.
func _results(player_pos: int, rows: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in rows:
		var pos: int = i + 1
		out.append({"name": "Driver %d" % pos, "position": pos, "total_time": 60.0 + float(i), "best_lap": 60.0 + float(i), "is_player": pos == player_pos})
	return out


## Worst difference between each wheel node's car-space origin and CarFactory-independent get_wheel_local_position.
func _worst_wheel_error(car: ArcadeCar) -> float:
	var cv: CarVisual = car.get_node("CarVisual") as CarVisual
	var worst: float = 0.0
	for i: int in 4:
		if not cv.has_wheel(i):
			return INF
		var want: Vector3 = car.get_wheel_local_position(i)
		var got: Vector3 = cv.wheel_car_origin(i)
		worst = maxf(worst, want.distance_to(got))
	return worst


func test_mirror_layers_results_and_retry() -> void:
	var prev_preset: String = Settings.get_preset_id()
	var prev_autosave: bool = Settings.autosave
	Settings.autosave = false
	Settings.set_preset("high")
	var cfg: RaceConfig = _cfg_city(true, 2)
	cfg.car_scene = "res://vehicles/noctra_sable/noctra_sable.tscn"
	var scene: RaceScene = _make_scene(cfg)
	await frames(3)
	check(scene.camera.cull_mask & CarLod.MIRROR_LAYER_BIT == 0, "chase camera draws the mirror-only car LOD")
	for car: ArcadeCar in scene.cars:
		var lod: CarLod = scene._car_lod(car)
		check(lod != null and lod.get_mirror_lod() != null, "car has no mirror LOD")
		if lod != null and car != scene.player:
			check(is_equal_approx(lod.lod1_start_m, cfg.rival_lod1_start_m), "rival LOD1 distance not applied")
	var skipped: int = 0
	for n: Node in scene.track.find_children("*", "GeometryInstance3D", true, false):
		if ((n as GeometryInstance3D).layers & RaceScene.MIRROR_SKIP_BIT) != 0:
			skipped += 1
			check(((n as GeometryInstance3D).layers & scene.camera.cull_mask) != 0, "mirror-skipped %s is invisible to the chase camera" % n.name)
	check(skipped > 0, "no prop or dressing node was tagged out of the mirror")
	var refl: PlanarReflection = scene.find_child(RaceScene.REFLECTION_NAME, true, false) as PlanarReflection
	check(refl != null and refl.is_enabled() and absf(refl.max_distance_m - (cfg.reflection_max_distance_phone_m if GraphicsPreset.is_phone_profile() else cfg.reflection_max_distance_m)) < 0.01, "mirror missing, off or wrong distance")
	check(scene.hud.visible, "HUD hidden during the race")
	scene._on_thermal_load_changed(true)
	check(refl != null and not refl.is_enabled(), "thermal pressure should cut the mirror immediately")
	scene._on_thermal_load_changed(false)
	check(refl != null and refl.is_enabled(), "a cool race may restore its mirror")
	scene._set_results_up(true)
	check(not scene.hud.visible, "HUD still visible behind the results")
	check(refl != null and not refl.is_enabled(), "mirror still on behind the results")
	scene.retry()
	await frames(3)
	refl = scene.find_child(RaceScene.REFLECTION_NAME, true, false) as PlanarReflection
	check(scene.hud.visible, "HUD not restored by retry")
	check(refl != null and refl.is_enabled(), "mirror not restored by retry")
	Settings.set_preset(prev_preset)
	Settings.autosave = prev_autosave
	await cleanup([scene])


func test_owned_player_upgrades_do_not_tune_rivals() -> void:
	var original_path: String = GameState.save_path
	var original_profile: Dictionary = GameState.profile.duplicate(true)
	var path: String = "user://test_race_upgrades.json"
	GameState.open_profile(path)
	GameState.reset_profile()
	var id: String = CarCatalog.STARTER
	GameState.profile["car_setups"][id]["upgrades"] = {"engine": 2, "tires": 1, "nitro": 1, "weight": 1}
	var cfg: RaceConfig = _cfg(false, 1, 1)
	cfg.car_scene = CarCatalog.scene_path(id)
	cfg.car_spec_path = CarCatalog.spec_path(id)
	var base_spec: CarSpec = load(cfg.car_spec_path) as CarSpec
	var base_torque: float = base_spec.peak_torque_nm
	var scene: RaceScene = _make_scene(cfg)
	await frames(2)
	check(scene.player.spec != base_spec, "player has a private spec")
	check(is_equal_approx(scene.player.spec.peak_torque_nm, base_torque * 1.12), "player receives purchased engine upgrade")
	check(is_equal_approx(scene.player.spec.mass_kg, base_spec.mass_kg * 0.98), "player receives weight upgrade")
	check(is_equal_approx(scene.cars[0].spec.peak_torque_nm, base_torque), "rival engine remains stock")
	check(is_equal_approx(base_spec.peak_torque_nm, base_torque), "loaded resource remains stock")
	await cleanup([scene])
	cfg.net_hold_grid = true
	var session := NetSession.get_or_create(tree)
	var online_scene := _make_scene(cfg)
	await frames(2)
	check(is_equal_approx(online_scene.player.spec.peak_torque_nm, base_torque), "online engine must be stock")
	check(is_equal_approx(online_scene.player.spec.mass_kg, base_spec.mass_kg), "local weight upgrades must stay offline")
	check(GameState.get_setup(id)["upgrades"]["engine"] == 2, "online play must not remove an owned upgrade")
	await cleanup([online_scene, session])
	GameState.open_profile(original_path)
	GameState.profile = original_profile
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))


## A busted race has no pause: neither the touch button nor leaving the window opens the pause menu.
func test_busted_race_cannot_be_paused() -> void:
	var scene: RaceScene = _make_scene(_cfg(true, 1, 2))
	await frames(2)
	scene._pursuit_busted = true
	scene._on_touch_pause()
	check(not scene.pause_menu.is_paused_menu_open(), "touch pause is blocked after a bust")
	scene._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not scene.pause_menu.is_paused_menu_open(), "focus out does not pause a busted race")
	scene._pursuit_busted = false
	scene._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(scene.pause_menu.is_paused_menu_open(), "focus out pauses a race that is not busted")
	scene.pause_menu.resume()
	await cleanup([scene])


## The touch pads are a nested CanvasLayer: hiding the HUD does not hide them, so every results path (a finish and a
## pursuit bust, which fires neither race signal) must switch them off through _set_results_up.
func test_results_release_auto_throttle_then_retry_restores_driving() -> void:
	var scene := _make_scene(_cfg(false, 1, 2))
	await frames(2)
	var driver := scene.player.get_node("PlayerDriver") as PlayerDriver
	driver.touch_device = true
	scene.player.set_frozen_for_grid(false)
	scene.player.linear_velocity = -scene.player.global_basis.z * 22.0
	await frames(3)
	check(scene.player.input.throttle > 0.0, "precondition: phone auto throttle")
	scene._set_results_up(true)
	await frames(4)
	check(scene.player.input.throttle == 0.0 and scene.player.input.brake > 0.0, "results must slow the car instead of driving into traffic")
	scene.player.linear_velocity = Vector3.ZERO
	await frames(4)
	check(scene.player.input.throttle == 0.0 and scene.player.input.brake == 0.0, "a parked car must not engage reverse")
	scene.player.linear_velocity = -scene.player.global_basis.z * 10.0
	scene.player.is_grounded = true
	scene._rest_finished_world()
	check(scene.player.freeze and not scene.player.is_physics_processing() and not driver.is_physics_processing(), "a car still coasting at the deadline must stop simulating behind the board")
	check(scene.player.linear_velocity.is_zero_approx() and scene.player.speed_kmh == 0.0, "parked car still drives motion effects")
	scene.retry()
	await frames(3)
	driver = scene.player.get_node("PlayerDriver") as PlayerDriver
	driver.touch_device = true
	scene.player.set_frozen_for_grid(false)
	await frames(2)
	check(scene.player.input.throttle > 0.0, "the next race needs a live driver")
	check(scene.player.linear_damp == 0.0 and scene.player.is_physics_processing(), "finish braking must not carry into a retry")
	await cleanup([scene])


func test_touch_pads_hide_behind_busted_results() -> void:
	var scene: RaceScene = _make_scene(_cfg(false, 1, 2))
	await frames(2)
	var touch: TouchControls = scene._touch as TouchControls
	check(touch != null, "the race scene owns touch controls")
	if touch != null:
		touch.force_visible = true
		touch.set_race_over(false)
		check(touch.visible, "pads show during the race")
		scene._pursuit_busted = true
		scene._show_busted()
		check(not touch.visible, "pads hide behind the busted results")
		scene._set_results_up(false)
		check(touch.visible, "pads return when the results close")
	scene._pursuit_busted = false
	await cleanup([scene])


func test_showcase_grid_excludes_the_actual_player_model() -> void:
	var cfg: RaceConfig = _cfg(true, 1, 3)
	cfg.rival_mix = true
	cfg.car_scene = CarCatalog.scene_path("kestrel_vanta")
	cfg.car_spec_path = CarCatalog.spec_path("kestrel_vanta")
	var scene: RaceScene = _make_scene(cfg)
	await frames(2)
	check(scene.cars.size() == 4, "full showcase grid")
	for car: ArcadeCar in scene.cars:
		if car != scene.player:
			check(car.spec.display_name != scene.player.spec.display_name, "showcase rival repeats the player model and plate")
	await cleanup([scene])

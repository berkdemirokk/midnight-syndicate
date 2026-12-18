extends "res://tests/test_case.gd"
## Galata start: the tod_tracks setup (autopilot player, 5 mixed rivals, day) must not crash on the grid or in the
## first corner. For 12 s after GO no car may sit still (under 20 km/h after the first 4 s), nobody may leave the
## road (|lateral| over the road half width), nobody needs a stuck recovery, and the player is past 8 % of the lap
## 10 s after GO. Prints a per-second table of every car (visible with the test runner's output).

const SCENE: String = "res://race/race_scene.tscn"
const WATCH_S: float = 12.0
const SLOW_AFTER_S: float = 4.0
const SLOW_KMH: float = 20.0
const MAX_LAT_M: float = 7.5  ## road half width plus kerb
const MIN_PLAYER_PROGRESS: float = 0.08  ## of ONE lap (the HUD percent divides by the 2 laps and by the short 1.49 km lap: 12 % of a lap reads 6 % there)
const MAX_YAW_ERR_DEG: float = 45.0  ## a car turned this far off the road direction is crashed or spun


func test_no_crash_on_the_grid_or_first_corner() -> void:
	var prev_profile_path: String = GameState.save_path
	GameState.open_profile("user://test_galata_start_save.json")
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.laps = 2
	cfg.opponent_count = 5
	cfg.track_scene = "res://world/istanbul_galata/istanbul_galata.tscn"
	cfg.car_scene = "res://vehicles/noctra_sable/noctra_sable.tscn"
	cfg.car_spec_path = "res://vehicles/specs/noctra_sable.tres"
	cfg.time_of_day = "day"
	cfg.rival_mix = true
	var scene: RaceScene = (load(SCENE) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	add(scene)
	var go_tick: int = -1
	var worst_lat: float = 0.0
	var worst_yaw: float = 0.0
	var slow_cars: Array[String] = []
	var player_progress: float = 0.0
	for t: int in 60 * 40:
		await frames(1)
		if go_tick < 0:
			if scene.race != null and scene.race.state == RaceManager.State.RACING:
				go_tick = t
			continue
		var since: float = float(t - go_tick) / 60.0
		var log_line: String = "t=%4.1f" % since
		for car: ArcadeCar in scene.cars:
			var s: float = scene.track.get_progress(car.global_position)
			var lat: float = scene.track.get_lateral_offset(car.global_position, s)
			var d: AIDriver = car.get_node_or_null("AIDriver") as AIDriver
			worst_lat = maxf(worst_lat, absf(lat))
			var fwd: Vector3 = -car.global_transform.basis.z
			var tan_v: Vector3 = scene.track.get_tangent_at(s)
			if car.speed_kmh > 5.0:  # on the grid before moving off the heading is the grid's, not a crash
				worst_yaw = maxf(worst_yaw, absf(rad_to_deg(Vector2(fwd.x, fwd.z).angle_to(Vector2(tan_v.x, tan_v.z)))))
			log_line += " | s%6.1f p%.3f l%5.1f v%3d k%d" % [s, scene.race.get_lap_progress(car), lat, int(car.speed_kmh), d.stuck_count if d != null else -1]
			if since > SLOW_AFTER_S and car.speed_kmh < SLOW_KMH and not slow_cars.has(car.name):
				slow_cars.append(car.name)
		if t % 30 == 0:
			print(log_line)
		if since >= 10.0 and player_progress == 0.0:
			player_progress = scene.race.get_lap_progress(scene.player)
		if since >= WATCH_S:
			break
	check(go_tick >= 0, "race never started")
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/istanbul_galata/istanbul_galata_layout.json"))
	var line_s: float = float(layout["racing"]["start_line"]["offset_m"])
	check(absf(scene.track.finish_offset_m - line_s) < 6.0, "finish_offset_m %.2f is not the layout's start line %.2f (centre line metres, the racing line is a few m longer): laps would not start at the painted line" % [scene.track.finish_offset_m, line_s])
	var stuck_total: int = 0
	for n: Node in scene.find_children("AIDriver", "AIDriver", true, false):
		stuck_total += (n as AIDriver).stuck_count
	metric("worst_lateral_m", snappedf(worst_lat, 0.1))
	metric("player_progress_10s", snappedf(player_progress, 0.001))
	metric("stuck_total", stuck_total)
	metric("worst_yaw_err_deg", snappedf(worst_yaw, 1.0))
	metric("player_hud_percent_10s", roundi(player_progress / float(cfg.laps) * 100.0))
	check(slow_cars.is_empty(), "cars under %.0f km/h after %.0f s: %s" % [SLOW_KMH, SLOW_AFTER_S, str(slow_cars)])
	check(worst_lat < MAX_LAT_M, "a car left the road: lateral %.1f m" % worst_lat)
	check(worst_yaw < MAX_YAW_ERR_DEG, "a car turned %.0f deg off the road direction (spun or crashed)" % worst_yaw)
	check(stuck_total == 0, "%d stuck recoveries in the first %.0f s" % [stuck_total, WATCH_S])
	check(player_progress > MIN_PLAYER_PROGRESS, "player at %.1f %% of the lap after 10 s, want over %.0f %%" % [player_progress * 100.0, MIN_PLAYER_PROGRESS * 100.0])
	GameState.open_profile(prev_profile_path)
	await cleanup([scene])


func test_player_launch_keeps_its_lane_across_the_start_line() -> void:
	var old_preset := Settings.get_preset_id()
	var old_mode := Settings.steering_mode
	var old_auto := Settings.auto_accelerate
	Settings.set_preset("high")
	Settings.set_steering_mode("buttons")
	Settings.set_auto_accelerate(true)
	var cfg := EventCatalog.config_for("wharf_sprint")
	cfg.car_scene = CarCatalog.scene_path("noctra_sable")
	cfg.car_spec_path = CarCatalog.spec_path("noctra_sable")
	cfg.autopilot = false
	var scene := (load(SCENE) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	add(scene)
	await _check_player_launch(scene, "launch")
	scene.retry()
	await _check_player_launch(scene, "restart")
	await cleanup([scene])
	Settings.set_auto_accelerate(old_auto)
	Settings.set_steering_mode(old_mode)
	Settings.set_preset(old_preset)


func _check_player_launch(scene: RaceScene, tag: String) -> void:
	var contacts: Array[StringName] = []
	var start_lat := INF
	var end_lat := INF
	for tick in 60 * 15:
		await frames(1)
		if scene.race == null or scene.race.state != RaceManager.State.RACING:
			continue
		var car := scene.player
		var track := scene.track
		if is_inf(start_lat):
			start_lat = track.get_lateral_offset(car.global_position)
			car.body_entered.connect(func(body: Node) -> void: contacts.append(body.name))
			check(scene._ambient.size() == TrafficSystem.COUNT_HIGH, "the complete traffic field must be present")
		if track.get_progress(car.global_position) >= track.get_finish_s() + 15.0:
			end_lat = track.get_lateral_offset(car.global_position)
			break
	if is_finite(end_lat):
		metric(tag + "_lateral_change_m", end_lat - start_lat)
	check(is_finite(end_lat) and absf(end_lat - start_lat) < 1.0, "straight launch drifted out of its grid column")
	check(contacts.is_empty(), "player hit %s while crossing the start line" % str(contacts))

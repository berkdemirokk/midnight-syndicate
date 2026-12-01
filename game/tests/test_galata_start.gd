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
const MIN_PLAYER_PROGRESS: float = 0.08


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
	check(absf(scene.track.finish_offset_m - line_s) < 0.01, "finish_offset_m %.2f is not the layout's start line %.2f: laps would not start at the painted line" % [scene.track.finish_offset_m, line_s])
	var stuck_total: int = 0
	for n: Node in scene.find_children("AIDriver", "AIDriver", true, false):
		stuck_total += (n as AIDriver).stuck_count
	metric("worst_lateral_m", snappedf(worst_lat, 0.1))
	metric("player_progress_10s", snappedf(player_progress, 0.001))
	metric("stuck_total", stuck_total)
	check(slow_cars.is_empty(), "cars under %.0f km/h after %.0f s: %s" % [SLOW_KMH, SLOW_AFTER_S, str(slow_cars)])
	check(worst_lat < MAX_LAT_M, "a car left the road: lateral %.1f m" % worst_lat)
	check(stuck_total == 0, "%d stuck recoveries in the first %.0f s" % [stuck_total, WATCH_S])
	check(player_progress > MIN_PLAYER_PROGRESS, "player at %.1f %% of the lap after 10 s, want over %.0f %%" % [player_progress * 100.0, MIN_PLAYER_PROGRESS * 100.0])
	GameState.open_profile(prev_profile_path)
	await cleanup([scene])

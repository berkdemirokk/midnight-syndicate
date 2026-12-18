extends "res://tests/test_case.gd"
## Match the mixed daytime grids and seeds used by tod_tracks.

func test_avenue_launch_stays_moving() -> void:
	await _check_grid(EventCatalog.TRACK_TAKSIM, "tod_taksim")


func test_workshop_launch_stays_moving() -> void:
	await _check_grid(EventCatalog.TRACK_DOLAPDERE, "tod_dolapdere")


func _check_grid(track_path: String, event_id: String) -> void:
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.laps = 2
	cfg.opponent_count = 5
	cfg.track_scene = track_path
	cfg.car_scene = "res://vehicles/noctra_sable/noctra_sable.tscn"
	cfg.car_spec_path = "res://vehicles/specs/noctra_sable.tres"
	cfg.time_of_day = "day"
	cfg.rival_mix = true
	cfg.event_id = event_id
	var scene := (load("res://race/race_scene.tscn") as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	add(scene)
	var slowest := INF
	var worst := 0.0
	for _tick: int in 2400:
		await frames(1)
		if scene.race == null or scene.race.race_time < 4.0:
			continue
		for car: ArcadeCar in scene.cars:
			var s := scene.track.get_progress(car.global_position)
			var f := -car.global_transform.basis.z
			var t := scene.track.get_tangent_at(s)
			var yaw := absf(rad_to_deg(Vector2(f.x, f.z).angle_to(Vector2(t.x, t.z))))
			slowest = minf(slowest, car.speed_kmh)
			worst = maxf(worst, yaw)
		if scene.race.race_time >= 20.0:
			break
	check(scene.race != null and scene.race.race_time >= 20.0, "race must run for 20 seconds")
	metric("slowest_kmh", slowest)
	metric("worst_yaw_deg", worst)
	check(slowest >= 20.0, "lost launch speed %.1f" % slowest)
	check(worst < 45.0, "spun across the avenue %.1f" % worst)
	await cleanup([scene])

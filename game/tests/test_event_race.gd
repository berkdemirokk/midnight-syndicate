extends "res://tests/test_case.gd"
## A career event as the game starts it: rivals in mixed car models, ambient traffic on, autopilot player.
## The race must start, run without script errors (the runner fails on those) and keep every car upright.
## It stops long before the finish, so nothing is written to the profile.

const SCENE_PATH: String = "res://race/race_scene.tscn"
const RUN_FRAMES: int = 900  ## countdown plus about 10 s of racing


func test_event_race_runs_with_mixed_rivals_and_traffic() -> void:
	var cfg: RaceConfig = EventCatalog.config_for("wharf_sprint")
	check(cfg != null and cfg.rival_mix and cfg.traffic_enabled, "wharf_sprint should mix rival models and run traffic")
	cfg.autopilot = true
	var scene: RaceScene = (load(SCENE_PATH) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	add(scene)
	await frames(RUN_FRAMES)
	check(scene.race != null and scene.race.state == RaceManager.State.RACING, "event race did not reach RACING")
	check(scene.get_node_or_null("World/Traffic") != null or scene.find_child("Traffic", true, false) != null, "traffic system missing")
	var models: Dictionary = {}
	var moving: int = 0
	for car: ArcadeCar in scene.cars:
		var visual: Node = car.get_node_or_null("Visual")
		if visual != null and visual.get_child_count() > 0:
			models[visual.get_child(0).scene_file_path] = true
		check(car.global_transform.basis.y.dot(Vector3.UP) > 0.5, "a car is on its side or roof")
		if car.speed_kmh > 20.0:
			moving += 1
	metric("count_car_models_on_grid", models.size())
	metric("count_cars_moving", moving)
	check(models.size() >= 2 or CarCatalog.available_ids().size() < 2, "rivals all drive the same model")
	check(moving >= scene.cars.size() - 1, "only %d of %d cars are moving after 10 s" % [moving, scene.cars.size()])
	await cleanup([scene])


## 2026-12-14: a car knocked round to face backwards goes back on the road by itself, rolling; traffic passes count as near
## misses and pay nitro; a wet race plays the rain loop.
func test_a_turned_car_rolls_again_and_passes_pay() -> void:
	var cfg: RaceConfig = EventCatalog.config_for("wharf_sprint")
	cfg.time_of_day = "night"  # the default night is wet
	var scene: RaceScene = (load(SCENE_PATH) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	add(scene)
	for i: int in 600:
		await frames(1)
		if scene.race != null and scene.race.state == RaceManager.State.RACING:
			break
	await frames(30)
	var rain: AudioStreamPlayer = scene.find_child("RainLoop", true, false) as AudioStreamPlayer
	check(rain != null and rain.stream != null and rain.playing, "no rain sound in a wet race")
	var p: ArcadeCar = scene.player
	var nm: NearMiss = scene.find_child("NearMiss", true, false) as NearMiss
	check(nm.rivals.size() == scene.cars.size() - 1 + scene._ambient.size() and not scene._ambient.is_empty(), "near misses watch rivals and traffic")
	p.nitro_amount = 0.5
	nm.near_miss.emit(nm.rivals[0], 2.0)
	check(p.nitro_amount > 0.55 and p.nitro_amount < 0.57, "a near miss pays 0.06 nitro: %.3f" % p.nitro_amount)
	p.nitro_amount = 0.99
	nm.near_miss.emit(nm.rivals[0], 2.0)
	check(p.nitro_amount <= 1.0, "and never overfills the tank")
	var road: Vector3 = scene.track.get_tangent_at(scene._last_s)
	p.reset_to(Transform3D(Basis.looking_at(-road, Vector3.UP), p.global_position), false)
	p.nitro_amount = 0.2
	var at: int = -1
	for i: int in 240:
		await frames(1)
		if scene.stuck_resets > 0:
			at = i
			break
	check(at >= 80 and at <= 130, "a turned car is put back after about 1.5 s (frame %d)" % at)
	check((-p.global_transform.basis.z).dot(scene.track.get_tangent_at(scene._last_s)) > 0.9, "it faces down the road")
	check(p.linear_velocity.length() * 3.6 > 40.0 and p.linear_velocity.length() * 3.6 < 70.0, "and rolls at about 60 km/h (read a few frames later: 47 with the starter's softer drive, 2026-12-15, was 50+) (%.0f)" % (p.linear_velocity.length() * 3.6))
	check(p.nitro_amount < 0.5, "with no free tank")
	await cleanup([scene])

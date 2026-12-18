extends "res://tests/test_case.gd"
## Drift exit on every car the player can own: a handbrake drift at 100 km/h (0.67 s of handbrake and full steer), then
## the wheel straight and full throttle. The slide must end and the car must pull away again. Before 2026-11-29 only
## the Sable did: the other specs kept the drift rear grip while on throttle, so the slide never ended (Vela: 35 km/h
## and still sideways 6 s later), and the handbrake entry itself ended the drift once, 0.35 s in.

const FlatWorld = preload("res://tests/helpers/flat_world.gd")
const CRUISE_KMH: float = 100.0
const PROVOKE_TICKS: int = 40
const RUN_TICKS: int = 360  ## 6 s
const SLIDE_OVER_MAX_S: float = 4.0
const PULL_AWAY_KMH: float = 15.0  ## speed regained over the slowest point of the slide by the end of the run


func test_every_car_ends_a_drift_and_pulls_away() -> void:
	var worst_s: float = 0.0
	var worst_id: String = ""
	for id: String in CarCatalog.available_ids():
		var ground: StaticBody3D = FlatWorld.make_ground(0.0)
		add(ground)
		var car := ArcadeCar.new()
		car.spec = load(CarCatalog.spec_path(id)) as CarSpec
		add(car)
		car.reset_to(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.47, 0.0)))
		car.input.throttle = 1.0
		var guard: int = 0
		while car.speed_kmh < CRUISE_KMH and guard < 60 * 40:
			await frames(1)
			guard += 1
		var ends: Array[int] = [0]
		car.drift_ended.connect(func(_score: float) -> void: ends[0] += 1)
		var end_tick: int = -1
		var min_kmh: float = INF
		for i: int in RUN_TICKS:
			var provoke: bool = i < PROVOKE_TICKS
			car.input.steer = 1.0 if provoke else 0.0
			car.input.throttle = 0.5 if provoke else 1.0
			car.input.handbrake = provoke
			await frames(1)
			min_kmh = minf(min_kmh, car.speed_kmh)
			if end_tick < 0 and not provoke and not car.is_drifting:
				end_tick = i
		var over_s: float = float(end_tick - PROVOKE_TICKS) / 60.0 if end_tick >= 0 else INF
		if over_s > worst_s:
			worst_s = over_s
			worst_id = id
		check(ends[0] == 1, "%s: %d drift_ended signals for one drift (the handbrake entry must not end it)" % [id, ends[0]])
		check(over_s <= SLIDE_OVER_MAX_S, "%s: still sliding %.1f s after the wheel was straightened" % [id, SLIDE_OVER_MAX_S])
		check(car.speed_kmh >= min_kmh + PULL_AWAY_KMH, "%s: %.0f km/h at the end, slowest point %.0f: it did not pull away" % [id, car.speed_kmh, min_kmh])
		await cleanup([car, ground])
	metric("slowest_slide_over_s", snappedf(worst_s, 0.01))
	metric("slowest_slide_over_car", worst_id)


func _pad(touch: TouchControls, finger: int, zone: int, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position = touch.get_zone_rect(zone).get_center()
	e.pressed = down
	touch._input(e)


## Run actual pad events through PlayerDriver and Jolt, including a slide across the two steer zones.
func test_touch_drift_exit_on_the_active_grid() -> void:
	var pace := Engine.time_scale
	Engine.time_scale = SlowMo.OFFLINE_PACE
	var mode := Settings.steering_mode
	Settings.steering_mode = "buttons"
	var ground := FlatWorld.make_ground()
	add(ground)
	for entry: Dictionary in CarCatalog.DEFAULT_CARS:
		var id: String = entry["id"]
		var car := ArcadeCar.new()
		car.spec = load(CarCatalog.spec_path(id)) as CarSpec
		var driver := PlayerDriver.new()
		driver.touch_device = true
		car.add_child(driver)
		add(car)
		car.reset_to(Transform3D(Basis.IDENTITY, Vector3(0, 0.47, 0)))
		var touch := (load("res://vehicles/touch/touch_controls.tscn") as PackedScene).instantiate() as TouchControls
		touch.force_visible = true
		add(touch)
		touch.bind(driver)
		for tick: int in 600:
			if car.speed_kmh >= CRUISE_KMH:
				break
			await frames(1)
		check(car.speed_kmh >= CRUISE_KMH, id + " did not accelerate under touch control")
		_pad(touch, 0, TouchControls.Zone.STEER_RIGHT, true)
		_pad(touch, 1, TouchControls.Zone.DRIFT, true)
		await frames(PROVOKE_TICKS)
		check(car.is_drifting and car.steer_angle_rad > 0.0, id + " missed the right-hand drift")
		_pad(touch, 1, TouchControls.Zone.DRIFT, false)
		var drag := InputEventScreenDrag.new()
		drag.index = 0
		drag.position = touch.get_zone_rect(TouchControls.Zone.STEER_LEFT).get_center()
		touch._input(drag)
		var ticks := 0
		while car.steer_angle_rad >= 0.0 and ticks < 12:
			await frames(1)
			ticks += 1
		check(car.input.steer < 0.0 and car.steer_angle_rad < 0.0, id + " lost the countersteer")
		_pad(touch, 0, TouchControls.Zone.STEER_LEFT, false)
		var exit_ticks := ticks
		while car.is_drifting and exit_ticks < int(SLIDE_OVER_MAX_S * Engine.physics_ticks_per_second):
			await frames(1)
			exit_ticks += 1
		await frames(12)
		check(not car.is_drifting and not car.input.handbrake and is_zero_approx(car.input.steer), id + " did not settle after pad release")
		metric(id, {"reverse_ticks": ticks, "exit_ticks": exit_ticks})
		await cleanup([touch, car])
	Engine.time_scale = pace
	Settings.steering_mode = mode
	await cleanup([ground])

extends "res://tests/test_case.gd"
## Perfect start (ArcadeCar.LAUNCH_*): throttle pressed on the grid inside the last LAUNCH_WINDOW_S before GO gives a short
## drive boost; held from earlier, or not pressed, it is a plain launch. The rule is the same for every car: rivals (AIDriver)
## press nothing on the grid, the autopilot stand-in presses on the red lamp (RaceScene._on_countdown_tick).
## 2026-12-07 scorecard: the player was 4th-5th at 10 s, with nothing a good start could win.

const SPEC_PATH: String = "res://vehicles/specs/noctra_sable.tres"
const FlatWorld = preload("res://tests/helpers/flat_world.gd")
const START_H: float = 0.47
const RUN_S: float = 2.0
const MIN_GAIN_KMH: float = 6.0  ## a perfect start is worth at least this much speed 2 s after GO (measured 13.3: 67.4 vs 54.1 km/h)
const MAX_GAIN_KMH: float = 20.0  ## and no more than this: it takes a place off a slow rival, it does not win the race

var _ratings: Array[bool] = []
var _nodes: Array[Node] = []


func _launch(press_before_go_s: float) -> ArcadeCar:
	var ground: StaticBody3D = FlatWorld.make_ground(0.0)
	add(ground)
	var car := ArcadeCar.new()
	car.spec = load(SPEC_PATH) as CarSpec
	add(car)
	_nodes.append_array([ground, car])
	car.reset_to(Transform3D(Basis.IDENTITY, Vector3(0.0, START_H, 0.0)))
	car.launch_rated.connect(func(perfect: bool) -> void: _ratings.append(perfect))
	await frames(60)
	car.set_frozen_for_grid(true)
	var countdown: int = 180  # a 3 s countdown
	var press_at: int = countdown - roundi(press_before_go_s * 60.0) if press_before_go_s >= 0.0 else countdown + 1
	for i: int in countdown:
		car.input.throttle = 1.0 if i >= press_at else 0.0
		await frames(1)
	car.set_frozen_for_grid(false)
	car.input.throttle = 1.0
	await frames(roundi(RUN_S * 60.0))
	return car


func test_throttle_on_the_last_lamp_is_a_perfect_start() -> void:
	_ratings.clear()
	var perfect: ArcadeCar = await _launch(0.8)
	var v_perfect: float = perfect.speed_kmh
	check(perfect.launch_perfect, "throttle 0.8 s before GO is a perfect start")
	check(_ratings == [true], "launch_rated fired once with true, got %s" % str(_ratings))
	await _clear()
	_ratings.clear()
	var early: ArcadeCar = await _launch(2.5)
	var v_early: float = early.speed_kmh
	check(not early.launch_perfect, "throttle held from 2.5 s before GO is a plain launch")
	check(_ratings == [false], "launch_rated fired once with false, got %s" % str(_ratings))
	metric("launch_perfect_kmh_2s", snappedf(v_perfect, 0.1))
	metric("launch_plain_kmh_2s", snappedf(v_early, 0.1))
	check_range(v_perfect - v_early, MIN_GAIN_KMH, MAX_GAIN_KMH, "speed gained by a perfect start 2 s after GO (km/h)")
	await _clear()


func test_no_throttle_on_the_grid_is_no_perfect_start() -> void:
	_ratings.clear()
	var car: ArcadeCar = await _launch(-1.0)
	check(not car.launch_perfect, "no throttle on the grid is no perfect start")
	check(_ratings == [false], "launch_rated fired once with false, got %s" % str(_ratings))
	await _clear()


func test_window_edges() -> void:
	_ratings.clear()
	var inside: ArcadeCar = await _launch(ArcadeCar.LAUNCH_WINDOW_S - 0.1)
	check(inside.launch_perfect, "pressed just inside the window")
	await _clear()
	var outside: ArcadeCar = await _launch(ArcadeCar.LAUNCH_WINDOW_S + 0.2)
	check(not outside.launch_perfect, "pressed just before the window opens")
	await _clear()
	check(ArcadeCar.LAUNCH_WINDOW_S >= 1.0, "the window covers at least the whole red lamp (1 s)")


func test_rivals_press_nothing_on_the_grid_and_the_autopilot_lets_go_at_go() -> void:
	var d := AIDriver.new()
	d.grid_throttle = true
	d.set_racing(true)
	check(not d.grid_throttle, "GO clears the autopilot's grid throttle")
	var fresh := AIDriver.new()
	check(not fresh.grid_throttle, "a rival does not hold the throttle on the grid")
	d.free()
	fresh.free()


func _clear() -> void:
	await cleanup(_nodes)
	_nodes.clear()

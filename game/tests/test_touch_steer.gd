extends "res://tests/test_case.gd"
## WP-A1: touch steer reaches 90 % lock within a fixed tick budget at 60 and 200 km/h.
## The keyboard ramp must keep its numbers. _update_steer is called directly with a fixed delta.

const FlatWorld = preload("res://tests/helpers/flat_world.gd")
const TestTrack = preload("res://tests/helpers/test_track.gd")
const DT: float = 1.0 / 60.0
const LOCK: float = 0.9
const MAX_TICKS: int = 60
const TOUCH_LIMIT_60_KMH: int = 12  ## was 9 and 15 (14 steer units/s, lock in 70 ms): a tap at speed spun cars, the ramp is speed-scaled now
const TOUCH_LIMIT_200_KMH: int = 20

var _car: ArcadeCar = null
var _driver: PlayerDriver = null
var _nodes: Array[Node] = []


func test_offline_release_matches_normal_wall_time() -> void:
	_rig()
	var saved := Engine.time_scale
	Engine.time_scale = 1.0
	_driver.steer = 0.8
	var normal := _driver._manual_steer(DT)
	Engine.time_scale = SlowMo.OFFLINE_PACE
	_driver.steer = 0.8
	var offline := _driver._manual_steer(DT * SlowMo.OFFLINE_PACE)
	Engine.time_scale = saved
	check(normal < 0.8 and normal > 0.0 and is_equal_approx(normal, offline), "release must not lag at offline pace")
	await cleanup(_nodes)


func test_touch_reversal_and_drift_direction_for_each_player_car() -> void:
	var saved := Engine.time_scale
	var measurements := {}
	for entry: Dictionary in CarCatalog.DEFAULT_CARS:
		var id: String = entry["id"]
		var car := ArcadeCar.new()
		car.spec = load(CarCatalog.spec_path(id)) as CarSpec
		var driver := PlayerDriver.new()
		car.add_child(driver)
		add(car)
		driver._settings = null
		car.speed_kmh = 200.0
		car.is_drifting = true
		car.drift_angle_deg = 36.0
		driver.set_touch_steer(0.20)
		for k: int in 4:
			driver._physics_process(DT)
		var demand: float = car.input.steer
		var spec := car.spec
		var over := clampf((36.0 / spec.drift_max_angle_deg - spec.counter_steer_start) / (1.0 - spec.counter_steer_start), 0.0, 1.0)
		var command := car._assisted_steer(demand, 36.0, over * (1.0 - ArcadeCar.DRIFT_INTO_ASSIST_CUT * demand))
		measurements[id] = snappedf(command, 0.001)
		check(car.drift_servo and is_equal_approx(demand, 0.20) and command > 0.0, id + " reversed the touch command")
		driver.set_touch_steer(-1.0)
		for hz: int in [30, 60, 120]:
			var step := 1.0 / float(hz)
			var ticks: Array[int] = []
			for pace: float in [1.0, SlowMo.OFFLINE_PACE]:
				Engine.time_scale = pace
				driver.steer = 0.8
				var n := 0
				while driver.steer > 0.0 and n < hz:
					driver._physics_process(step * pace)
					n += 1
				ticks.append(n)
				check(driver.steer <= 0.0, id + " failed to unwind")
			check(ticks[0] == ticks[1], id + " offline reversal delayed at %d Hz" % hz)
		Engine.time_scale = saved
		driver.enabled = false
		await cleanup([car])
	metric("touch_at_36_deg", measurements)


class OpposingGuide extends PlayerDriver:
	func _assist_steer() -> float:
		return 0.3


func test_line_assist_does_not_cancel_countersteer() -> void:
	_rig()
	var guide := OpposingGuide.new()
	_car.add_child(guide)
	var saved := Settings.steering_mode
	Settings.steering_mode = "assist"
	_car.is_drifting = true
	_car.drift_angle_deg = 20.0
	guide.set_touch_steer(-1.0)
	var command := guide._update_steer(DT)
	guide.steer = 0.8
	var reversing := guide._update_steer(DT)
	metric("opposite_pad_extra", reversing - guide.steer)
	check(is_equal_approx(reversing, guide.steer), "guide pushed the old direction while unwinding")
	Settings.steering_mode = saved
	check(command < 0.0 and guide.assist_steer_last == 0.0, "guide reversed a counter-steer")
	await cleanup(_nodes)


func _rig() -> void:
	_nodes.append(add(FlatWorld.make_ground()))
	_car = ArcadeCar.new()
	_car.spec = load("res://vehicles/specs/noctra_sable.tres") as CarSpec  ## the starter is the pad ramp's reference (steer_speed 4.4)
	_car.position = Vector3(0.0, 0.8, 0.0)
	_driver = PlayerDriver.new()
	_car.add_child(_driver)
	_nodes.append(add(_car))
	_driver.enabled = false


## Pad up for one tick, as in play: the press counter of the driver starts again.
func _release_pad() -> void:
	_driver.set_touch_steer(0.0)
	_driver._update_steer(DT)
	_driver.steer = 0.0


## Ticks of _update_steer until steer reaches LOCK, with touch or the keyboard holding full right.
func _ticks_to_lock(kmh: float, touch: bool) -> int:
	_car.speed_kmh = kmh
	_release_pad()
	_driver.set_touch_steer(1.0 if touch else 0.0)
	if not touch:
		Input.action_press("steer_right")
	var n: int = 0
	while n < MAX_TICKS and _driver.steer < LOCK:
		_driver._update_steer(DT)
		n += 1
	Input.action_release("steer_right")
	_driver.set_touch_steer(0.0)
	return n


## The keyboard ramp as it was before WP-A1, computed from the driver's exports.
func _keyboard_reference_ticks(kmh: float) -> int:
	var high: float = clampf(kmh / _driver.speed_norm_kmh, 0.0, 1.0)
	var rate: float = lerpf(_driver.turn_rate_low, _driver.turn_rate_high, high)
	var s: float = 0.0
	var n: int = 0
	while n < MAX_TICKS and s < LOCK:
		s = move_toward(s, 1.0, rate * DT)
		n += 1
	return n


func test_touch_reaches_lock_fast_at_every_speed() -> void:
	_rig()
	var t60: int = _ticks_to_lock(60.0, true)
	var t200: int = _ticks_to_lock(200.0, true)
	metric("touch_ticks_60kmh", t60)
	metric("touch_ticks_200kmh", t200)
	check(t60 <= TOUCH_LIMIT_60_KMH, "touch ticks to 90 %% lock at 60 km/h = %d, expected <= %d" % [t60, TOUCH_LIMIT_60_KMH])
	check(t200 <= TOUCH_LIMIT_200_KMH, "touch ticks to 90 %% lock at 200 km/h = %d, expected <= %d" % [t200, TOUCH_LIMIT_200_KMH])
	await cleanup(_nodes)
	_nodes.clear()


func test_keyboard_ramp_unchanged() -> void:
	_rig()
	var pinned: Dictionary = {60.0: 11, 200.0: 17}  # pre-WP-A1 numbers from PRODUCTION_PLAN.md WP-A1
	for kmh: float in [60.0, 200.0]:
		var got: int = _ticks_to_lock(kmh, false)
		var want: int = _keyboard_reference_ticks(kmh)
		metric("keyboard_ticks_%dkmh" % int(kmh), got)
		check(got == want, "keyboard ticks to 90 %% lock at %d km/h = %d, expected %d" % [int(kmh), got, want])
		check(got == int(pinned[kmh]), "keyboard ticks at %d km/h = %d, pinned %d" % [int(kmh), got, int(pinned[kmh])])
	await cleanup(_nodes)
	_nodes.clear()


## iPhone build 22 (owner, 2026-12-08): touch steering read as no answer. One smoothing stage only: the driver's ramp
## reaches 90 % lock in under 0.34 s at speed (was 0.3 s until DIRECTIVE #055 D: a new press now starts gently at speed, 19 ticks instead of 16), and the car applies that steer to the wheel without its own follow lag.
func test_touch_reaches_90_percent_wheel_under_0_3_s_at_speed() -> void:
	_rig()
	for kmh: float in [200.0, 300.0]:
		var secs: float = _ticks_to_lock(kmh, true) * DT
		metric("touch_s_to_90_%dkmh" % int(kmh), secs)
		check(secs < 0.34, "touch 90 %% lock at %d km/h takes %.3f s, expected < 0.34 s" % [int(kmh), secs])
	await cleanup(_nodes)
	_nodes.clear()


func test_touch_marks_the_steer_direct_and_keyboard_does_not() -> void:
	_rig()
	_driver.enabled = true
	_driver.set_touch_steer(1.0)
	_driver._physics_process(DT)
	check(_car.input.steer_direct, "touch steer goes to the wheel without the car's follow lag")
	_driver.set_touch_steer(0.0)
	_driver._physics_process(DT)
	check(_car.input.steer_direct, "releasing the pad keeps the touch path (the driver ramps back to centre)")
	Input.action_press("steer_right")
	_driver._physics_process(DT)
	Input.action_release("steer_right")
	check(not _car.input.steer_direct, "the keyboard keeps the car's follow lag (unchanged)")
	_driver.enabled = false
	await cleanup(_nodes)
	_nodes.clear()


func test_car_applies_a_direct_steer_in_one_tick() -> void:
	_rig()
	_driver.set_physics_process(false)  # the car reads the input set here, nothing overwrites it
	_car.input.steer = 1.0
	_car.input.steer_direct = true
	await frames(1)
	var want: float = deg_to_rad(_car.spec.steer_angle_low_deg)
	check(absf(absf(_car.steer_angle_rad) - want) < want * 0.05, "direct steer: wheel at %.3f rad after one tick, want %.3f" % [_car.steer_angle_rad, want])
	_car.steer_angle_rad = 0.0  # back to centre, then one tick on the old path
	_car.input.steer_direct = false
	await frames(1)
	check(absf(_car.steer_angle_rad) < want * 0.5, "follow lag still applies without steer_direct (%.3f rad)" % _car.steer_angle_rad)
	await cleanup(_nodes)
	_nodes.clear()


## A 0.25 s tap at 120 km/h, then hands off: degrees between the car and the road one second later.
func _angle_after_tap(align_rate: float) -> float:
	var track: Track = TestTrack.build()
	_nodes.append(add(track))
	_car = ArcadeCar.new()
	_car.position = Vector3(0.0, 0.5, 60.0)
	_driver = PlayerDriver.new()
	_driver.touch_device = true
	_driver.align_rate = align_rate
	_car.add_child(_driver)
	_nodes.append(add(_car))
	_driver.set_track(track)
	await frames(10)
	_car.linear_velocity = Vector3(0.0, 0.0, -120.0 / 3.6)
	await frames(10)
	_driver.set_touch_steer(1.0)
	await frames(15)
	_driver.set_touch_steer(0.0)
	await frames(60)
	var t: Vector3 = track.get_tangent_at(track.get_progress(_car.global_position))
	var f: Vector3 = -_car.global_transform.basis.z
	var deg: float = absf(rad_to_deg(Vector2(f.x, f.z).angle_to(Vector2(t.x, t.z))))
	await cleanup(_nodes)
	_nodes.clear()
	return deg


func test_car_turns_back_along_the_road_after_a_tap() -> void:
	var mode: String = Settings.steering_mode
	Settings.steering_mode = "buttons"
	var off: float = await _angle_after_tap(0.0)
	var fresh := PlayerDriver.new()
	var on: float = await _angle_after_tap(fresh.align_rate)
	fresh.free()
	Settings.steering_mode = mode
	metric("angle_off_deg", snappedf(off, 0.1))
	metric("angle_on_deg", snappedf(on, 0.1))
	check(off > 6.0, "without the alignment the tap leaves the car across the road (%.1f deg)" % off)
	check(on < 4.0, "with it the car is along the road again (%.1f deg)" % on)


## 2026-12-14: a 0.1 s tap at 200 km/h put the wheel at 60 % lock and moved the car 2.8 m. Now the first answer is as quick
## as before and the rest of the ramp is slower at speed.
func test_a_short_tap_at_speed_is_a_small_steer() -> void:
	_rig()
	var got: Dictionary = {}
	for kmh: float in [80.0, 200.0]:
		_car.speed_kmh = kmh
		_release_pad()
		_driver.set_touch_steer(1.0)
		for i: int in 6:
			_driver._update_steer(DT)
		got[kmh] = _driver.steer
		metric("tap_0_1s_steer_%d" % int(kmh), snappedf(_driver.steer, 0.01))
	check_range(got[200.0], 0.05, 0.2, "steer after a 0.1 s tap at 200 km/h (DIRECTIVE #055 D: was 0.3-0.5)")
	check_range(got[80.0], 0.6, 0.72, "steer after a 0.1 s tap at 80 km/h (unchanged)")
	await cleanup(_nodes)
	_nodes.clear()


## A countdown on a touch device. press_before_go_s < 0: no press. resting: a thumb lies on the nitro pad from before the grid.
func _touch_start(press_before_go_s: float, resting: bool = false) -> bool:
	_rig()
	_driver.enabled = true
	_driver.touch_device = true
	if resting:
		_driver.set_touch_nitro(true)
	await frames(5)
	_car.set_frozen_for_grid(true)
	for i: int in 180:
		if press_before_go_s >= 0.0 and i == 180 - roundi(press_before_go_s * 60.0):
			_driver.set_touch_brake(true)
		if press_before_go_s >= 0.0 and i == 186 - roundi(press_before_go_s * 60.0):
			_driver.set_touch_brake(false)
		await frames(1)
		check(_car.input.brake == 0.0 and not _car.input.nitro and not _car.input.handbrake and _car.input.steer == 0.0, "only the throttle acts on the grid")
	_car.set_frozen_for_grid(false)
	await frames(2)
	check(_car.input.throttle == 1.0, "the automatic throttle is on after GO")
	var perfect: bool = _car.launch_perfect
	await cleanup(_nodes)
	_nodes.clear()
	return perfect


func test_touch_start_rewards_a_press_on_the_last_lamp() -> void:
	var mode: String = Settings.steering_mode
	Settings.steering_mode = "buttons"
	check(await _touch_start(0.8), "a pad tap 0.8 s before GO is a perfect start")
	check(not await _touch_start(2.5), "a pad tap 2.5 s before GO is a normal start")
	check(not await _touch_start(-1.0), "no press is a normal start")
	check(not await _touch_start(-1.0, true), "a thumb that already rests on a pad is not a press")
	Settings.steering_mode = mode


## DIRECTIVE #055 D: a 0.1 s tap at 200 km/h is a small correction (about 1.2 m of travel), a held pad still turns and locks.
func test_a_new_press_eases_in_at_speed_and_a_hold_still_locks() -> void:
	_rig()
	_driver.set_touch_steer(1.0)
	_car.speed_kmh = 60.0
	_driver._update_steer(DT)
	var s60: float = _driver.steer
	_release_pad()
	_car.speed_kmh = 200.0
	_driver.set_touch_steer(1.0)
	_driver._update_steer(DT)
	check(_driver.steer < s60 * 0.3, "first tick at 200 km/h (%.3f) is much gentler than at 60 km/h (%.3f)" % [_driver.steer, s60])
	check(_driver.steer > 0.0, "the wheel still moves on the first tick")
	for i: int in 19:
		_driver._update_steer(DT)
	check(_driver.steer >= LOCK, "a held pad at 200 km/h reaches 90 %% lock within 20 ticks (%.2f)" % _driver.steer)
	check_range(PlayerDriver.pad_ease_mult(0.0, 80.0), 1.0, 1.0, "no ease at 80 km/h")
	check_range(PlayerDriver.pad_ease_mult(0.0, 200.0), 0.1, 0.2, "ease at the start of a press at 200 km/h")
	check_range(PlayerDriver.pad_ease_mult(1.0, 200.0), 1.0, 1.0, "no ease once the pad has been held")
	await cleanup(_nodes)
	_nodes.clear()


## 2026-12-15: a short NITRO press latches the burn until the tank is empty, the brake is pressed or the pad is tapped again.
func test_a_short_nitro_press_latches_the_burn() -> void:
	_rig()
	var d: PlayerDriver = _driver
	var held: bool = false
	for i: int in 6:
		d.set_touch_nitro(true)
		held = d._nitro_in(DT, false)
	d.set_touch_nitro(false)
	check(d._nitro_in(DT, false), "a 0.1 s press keeps the nitro key on after the finger is up")
	_car.nitro_active = true
	for i: int in 120:
		held = d._nitro_in(DT, false)
	check(held, "the latch holds for 2 s while the burn runs")
	d.set_touch_nitro(true)
	d._nitro_in(DT, false)
	d.set_touch_nitro(false)
	check(not d._nitro_in(DT, false), "a second tap ends the burn")
	for i: int in 6:
		d.set_touch_nitro(true)
		d._nitro_in(DT, false)
	d.set_touch_nitro(false)
	check(d._nitro_in(DT, false), "latched again")
	check(not d._nitro_in(DT, true), "the brake ends the latch")
	for i: int in 30:
		d.set_touch_nitro(true)
		d._nitro_in(DT, false)
	d.set_touch_nitro(false)
	check(not d._nitro_in(DT, false), "a held pad (0.5 s) does not latch")
	d.set_touch_nitro(true)
	d._nitro_in(DT, false)
	d._nitro_in(DT, true)
	d.set_touch_nitro(false)
	check(not d._nitro_in(DT, false), "releasing brake and boost together cannot restart boost")
	d.set_touch_nitro(true)
	d._nitro_in(DT, false)
	d.set_touch_nitro(false)
	check(d._nitro_in(DT, false), "a fresh boost tap still latches after the brake interruption")
	await cleanup(_nodes)
	_nodes.clear()


## Cars steer a little differently on the pads: ramp scaled by steer_speed against the starter, clamped 0.85 to 1.2.
func test_pad_ramp_follows_the_cars_steer_speed() -> void:
	check_range(PlayerDriver.pad_car_mult(4.4), 1.0, 1.0, "the starter is exactly 1.0")
	check_range(PlayerDriver.pad_car_mult(6.5), 1.2, 1.2, "a quick car is clamped to 1.2")
	check_range(PlayerDriver.pad_car_mult(2.0), 0.85, 0.85, "a slow car is clamped to 0.85")
	var ticks: Dictionary = {}
	for id: String in ["noctra_sable", "noctra_vela"]:
		_rig()
		_car.spec = load("res://vehicles/specs/%s.tres" % id) as CarSpec
		ticks[id] = _ticks_to_lock(60.0, true)
		await cleanup(_nodes)
		_nodes.clear()
	metric("touch_ticks_60kmh_vela", ticks["noctra_vela"])
	check(int(ticks["noctra_sable"]) <= TOUCH_LIMIT_60_KMH, "the starter keeps its 60 km/h ramp (%d ticks)" % int(ticks["noctra_sable"]))
	check(int(ticks["noctra_vela"]) < int(ticks["noctra_sable"]), "the Vela turns in faster on the pads (%d vs %d ticks)" % [int(ticks["noctra_vela"]), int(ticks["noctra_sable"])])

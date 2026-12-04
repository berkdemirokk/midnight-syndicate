extends "res://tests/test_case.gd"
## Driving telemetry for the hero car (the starter, CarCatalog.STARTER) on flat ground, as a human on a keyboard or
## the touch pads drives it: the steer goes through PlayerDriver.steer_step with the driver's own ramp rates, not a
## step to full lock. Writes evidence/handling/telemetry_<tag>.json (tag from --telemetry-tag=, default "run").
## Scenarios: launch and shift spacing, braking, steer response and release, slalom phase lag, high-speed lane change,
## handbrake drift with three follow-up steer choices (how much the player's hand decides the drift angle), drift exit.
## The checks are loose sanity bounds; the numbers are for before/after comparison (evidence/handling/TELEMETRY.md).

const FlatWorld = preload("res://tests/helpers/flat_world.gd")
const HZ: float = 60.0
const DT: float = 1.0 / 60.0

var _ground: StaticBody3D
var _out: Dictionary = {}
var _drv := PlayerDriver.new()  ## for its exported ramp rates only (never added to the tree)


func _spawn() -> ArcadeCar:
	var car := ArcadeCar.new()
	car.spec = load("res://vehicles/specs/%s.tres" % CarCatalog.STARTER) as CarSpec
	car.drift_servo = true  # as PlayerDriver sets it for the player's car
	add(car)
	car.reset_to(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.47, 0.0)))
	return car


func _hold(car: ArcadeCar, kmh: float) -> void:
	car.input.brake = 0.0
	car.input.throttle = clampf(0.5 + (kmh - car.speed_kmh) * 0.05, 0.0, 1.0)


func _to_speed(car: ArcadeCar, kmh: float) -> void:
	var guard: int = 0
	while car.speed_kmh < kmh - 1.0 and guard < 60 * 40:
		_hold(car, kmh)
		await frames(1)
		guard += 1
	for i: int in 30:
		_hold(car, kmh)
		await frames(1)


## Keyboard / touch ramp of PlayerDriver for one tick toward target (-1..1).
func _steer_tick(car: ArcadeCar, target: float, touch: bool = false) -> void:
	var rate: float
	if touch:
		rate = lerpf(_drv.touch_turn_rate_low, _drv.touch_turn_rate_high, clampf(car.speed_kmh / _drv.touch_speed_norm_kmh, 0.0, 1.0))
	else:
		rate = lerpf(_drv.turn_rate_low, _drv.turn_rate_high, clampf(car.speed_kmh / _drv.speed_norm_kmh, 0.0, 1.0))
	car.input.steer = PlayerDriver.steer_step(car.input.steer, target, rate, _drv.centre_rate_mult, DT)


func _yaw(car: ArcadeCar) -> float:
	return car.angular_velocity.dot(car.global_transform.basis.y)


func _lat_g(car: ArcadeCar) -> float:
	var v: Vector3 = car.linear_velocity
	return absf(_yaw(car) * v.length()) / 9.8


func test_telemetry() -> void:
	_ground = FlatWorld.make_ground(0.0)
	add(_ground)
	_out["car"] = CarCatalog.STARTER
	await _launch()
	await _braking()
	for kmh: float in [60.0, 120.0, 180.0]:
		await _step_steer(kmh, false)
	await _step_steer(120.0, true)
	await _slalom(120.0, 0.7)
	await _lane_change(240.0)
	await _drift()
	_write()
	_drv.free()
	await cleanup([_ground])


func _launch() -> void:
	var car := _spawn()
	car.input.throttle = 1.0
	var t100: float = -1.0
	var t200: float = -1.0
	var shifts: Array[float] = []
	var last_gear: int = car.gear
	var pitch_max: float = 0.0
	for tick: int in int(30.0 * HZ):
		await frames(1)
		var t: float = (tick + 1) / HZ
		if t100 < 0.0 and car.speed_kmh >= 100.0:
			t100 = t
		if t200 < 0.0 and car.speed_kmh >= 200.0:
			t200 = t
		if car.gear > last_gear:
			shifts.append(snappedf(t, 0.01))
		last_gear = car.gear
		if t < 2.0:
			pitch_max = maxf(pitch_max, rad_to_deg(car.global_transform.basis.z.y))  # nose-up squat in degrees
		if car.speed_kmh >= 250.0:
			break
	var gaps: Array[float] = []
	for i: int in range(1, shifts.size()):
		gaps.append(snappedf(shifts[i] - shifts[i - 1], 0.01))
	_out["launch"] = {"t_0_100_s": t100, "t_0_200_s": t200, "upshift_times_s": shifts, "shift_gaps_s": gaps,
		"launch_pitch_deg": snappedf(pitch_max, 0.01)}
	check(t100 > 0.0 and t100 < 8.0, "0-100 %.2f s" % t100)
	await cleanup([car])


func _braking() -> void:
	var res := {}
	for kmh: float in [100.0, 200.0]:
		var car := _spawn()
		await _to_speed(car, kmh)
		var p0: Vector3 = car.global_position
		var t: float = 0.0
		var dive: float = 0.0
		var yaw_max: float = 0.0
		car.input.throttle = 0.0
		car.input.brake = 1.0
		while car.forward_speed > 0.3 and t < 15.0:
			await frames(1)
			t += DT
			dive = minf(dive, rad_to_deg(car.global_transform.basis.z.y))
			yaw_max = maxf(yaw_max, absf(_yaw(car)))
		res["from_%d" % int(kmh)] = {"distance_m": snappedf(car.global_position.distance_to(p0), 0.1), "time_s": snappedf(t, 0.01),
			"nose_dive_deg": snappedf(dive, 0.01), "yaw_max_rads": snappedf(yaw_max, 0.001)}
		await cleanup([car])
	_out["braking"] = res


## Full-lock key press held 1.5 s at a held speed, then released for 1.5 s.
func _step_steer(kmh: float, touch: bool) -> void:
	var car := _spawn()
	await _to_speed(car, kmh)
	var yaw: Array[float] = []
	var roll_max: float = 0.0
	var slip_max: float = 0.0
	for tick: int in int(1.5 * HZ):
		_hold(car, kmh)
		_steer_tick(car, 1.0, touch)
		await frames(1)
		yaw.append(absf(_yaw(car)))
		roll_max = maxf(roll_max, absf(rad_to_deg(car.global_transform.basis.x.y)))
		slip_max = maxf(slip_max, absf(car.drift_angle_deg))
	var steady: float = 0.0
	for i: int in range(yaw.size() - 20, yaw.size()):
		steady += yaw[i]
	steady /= 20.0
	var t63: float = -1.0
	var peak: float = 0.0
	for i: int in yaw.size():
		peak = maxf(peak, yaw[i])
		if t63 < 0.0 and yaw[i] >= 0.63 * steady:
			t63 = (i + 1) / HZ
	var lat_g: float = _lat_g(car)
	var s0: float = signf(_yaw(car))
	var rel: Array[float] = []
	for tick: int in int(1.5 * HZ):
		_hold(car, kmh)
		_steer_tick(car, 0.0, touch)
		await frames(1)
		rel.append(_yaw(car) * s0)  # positive = still turning the held way
	var t_settle: float = -1.0
	var overshoot: float = 0.0
	for i: int in rel.size():
		overshoot = maxf(overshoot, -rel[i] / maxf(steady, 0.001))  # yaw swinging past zero the other way
		if t_settle < 0.0 and absf(rel[i]) < 0.1 * steady:
			t_settle = (i + 1) / HZ
	var key := "steer_%d%s" % [int(kmh), "_touch" if touch else ""]
	_out[key] = {"yaw_t63_s": snappedf(t63, 0.001), "yaw_steady_rads": snappedf(steady, 0.001), "yaw_peak_over_steady": snappedf(peak / maxf(steady, 0.001), 0.01),
		"lat_g": snappedf(lat_g, 0.01), "roll_deg": snappedf(roll_max, 0.01), "slip_max_deg": snappedf(slip_max, 0.1),
		"release_settle_s": snappedf(t_settle, 0.001), "release_overshoot": snappedf(overshoot, 0.01), "speed_end_kmh": snappedf(car.speed_kmh, 0.1)}
	await cleanup([car])


## Steer flips every half_period s; reports the lag of the yaw response behind the steer (cross-correlation).
func _slalom(kmh: float, half_period: float) -> void:
	var car := _spawn()
	await _to_speed(car, kmh)
	var st: Array[float] = []
	var yw: Array[float] = []
	var n: int = int(6.0 * HZ)
	for tick: int in n:
		var target: float = 1.0 if int(tick / (half_period * HZ)) % 2 == 0 else -1.0
		_hold(car, kmh)
		_steer_tick(car, target)
		await frames(1)
		st.append(target)
		yw.append(_yaw(car))
	var best_lag: int = 0
	var best: float = -INF
	for lag: int in range(0, 66):
		var s: float = 0.0
		for i: int in range(60, n - lag):
			s += st[i] * yw[i + lag]
		if s > best:
			best = s
			best_lag = lag
	var amp: float = 0.0
	for i: int in range(60, n):
		amp = maxf(amp, absf(yw[i]))
	# time from each steer flip until the yaw rate has changed sign to follow it (a right steer gives a negative yaw)
	var cross: Array[float] = []
	for i: int in range(60, n):
		if st[i] != st[i - 1]:
			for j: int in range(i, mini(n, i + 60)):
				if signf(-yw[j]) == signf(st[i]):
					cross.append((j - i) / HZ)
					break
	var cross_mean: float = 0.0
	for c: float in cross:
		cross_mean += c / maxf(cross.size(), 1.0)
	_out["slalom_%d" % int(kmh)] = {"yaw_lag_s": snappedf(best_lag / HZ, 0.001), "flip_to_yaw_reversal_s": snappedf(cross_mean, 0.001), "yaw_amp_rads": snappedf(amp, 0.001),
		"speed_end_kmh": snappedf(car.speed_kmh, 0.1)}
	await cleanup([car])


## A quick 0.35 s tap of half steer at high speed, then centre: how much the car twitches and how fast it settles.
func _lane_change(kmh: float) -> void:
	var car := _spawn()
	await _to_speed(car, kmh)
	var x0: float = car.global_position.x
	var yaw_peak: float = 0.0
	var settle: float = -1.0
	for tick: int in int(3.0 * HZ):
		var target: float = 0.5 if tick < int(0.35 * HZ) else 0.0
		_hold(car, kmh)
		_steer_tick(car, target)
		await frames(1)
		var y: float = absf(_yaw(car))
		yaw_peak = maxf(yaw_peak, y)
		if tick > int(0.35 * HZ) and settle < 0.0 and y < 0.02:
			settle = (tick + 1) / HZ - 0.35
	_out["lane_change_%d" % int(kmh)] = {"lateral_move_m": snappedf(absf(car.global_position.x - x0), 0.01), "yaw_peak_rads": snappedf(yaw_peak, 0.001),
		"settle_after_release_s": snappedf(settle, 0.01), "slip_end_deg": snappedf(car.drift_angle_deg, 0.1)}
	await cleanup([car])


## Handbrake drift at 110 km/h: steer right + handbrake 0.45 s, then one of three steer choices for 1.5 s with throttle,
## then centre. Angle spread between the choices = how much the player decides the drift.
func _drift() -> void:
	var res := {}
	var angles := {}
	for follow: float in [1.0, 0.0, -0.6]:
		var car := _spawn()
		await _to_speed(car, 110.0)
		var peak: float = 0.0
		var started: Array[bool] = [false]
		car.drift_started.connect(func() -> void: started[0] = true)
		for tick: int in int(0.45 * HZ):
			car.input.throttle = 0.6
			car.input.handbrake = true
			_steer_tick(car, 1.0)
			await frames(1)
			peak = maxf(peak, absf(car.drift_angle_deg))
		car.input.handbrake = false
		var ang_sum: float = 0.0
		var ang_n: int = 0
		var spun: bool = false
		var trace: Array[float] = []
		for tick: int in int(1.5 * HZ):
			car.input.throttle = 1.0
			_steer_tick(car, follow)
			await frames(1)
			var a: float = absf(car.drift_angle_deg)
			if tick % 6 == 0:
				trace.append(snappedf(a, 0.1))
			peak = maxf(peak, a)
			if tick >= int(0.75 * HZ):
				ang_sum += a
				ang_n += 1
			spun = spun or a > 100.0
		var exit_t: float = -1.0
		for tick: int in int(3.0 * HZ):
			car.input.throttle = 1.0
			_steer_tick(car, 0.0)
			await frames(1)
			spun = spun or absf(car.drift_angle_deg) > 100.0
			if exit_t < 0.0 and absf(car.drift_angle_deg) < 5.0:
				exit_t = (tick + 1) / HZ
		var mean_a: float = ang_sum / maxf(ang_n, 1.0)
		angles[follow] = mean_a
		res["follow_steer_%s" % str(follow)] = {"drift_started": started[0], "peak_angle_deg": snappedf(peak, 0.1),
			"held_angle_deg": snappedf(mean_a, 0.1), "exit_to_5deg_s": snappedf(exit_t, 0.01), "spun": spun,
			"speed_end_kmh": snappedf(car.speed_kmh, 0.1), "angle_trace_0_1s5_deg": trace}
		await cleanup([car])
	res["player_angle_authority_deg"] = snappedf(float(angles[1.0]) - float(angles[-0.6]), 0.1)
	_out["drift_110"] = res


func _write() -> void:
	var tag: String = "run"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--telemetry-tag="):
			tag = a.trim_prefix("--telemetry-tag=")
	var dir: String = ProjectSettings.globalize_path("res://").path_join("../evidence/handling")
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(dir.path_join("telemetry_%s.json" % tag), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_out, " ", false))
	print("TELEMETRY ", JSON.stringify(_out))

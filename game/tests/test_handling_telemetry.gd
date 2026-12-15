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
var _car_id: String = CarCatalog.STARTER  ## --telemetry-car=<spec id> picks another car; the hero numbers stay the default


func _spawn() -> ArcadeCar:
	var car := ArcadeCar.new()
	car.spec = load("res://vehicles/specs/%s.tres" % _car_id) as CarSpec
	car.drift_servo = true  # as PlayerDriver sets it for the player's car
	add(car)
	car.reset_to(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.47, 0.0)))
	return car


## A held speed the car can actually reach (a hatch that tops out at 215 km/h has no 240 km/h scenario).
func _reachable(kmh: float) -> bool:
	var spec := load("res://vehicles/specs/%s.tres" % _car_id) as CarSpec
	return spec.top_speed_kmh * 0.97 >= kmh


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
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--telemetry-car="):
			_car_id = a.trim_prefix("--telemetry-car=")
	_out["car"] = _car_id
	await _launch()
	await _braking()
	for kmh: float in [60.0, 120.0, 180.0, 240.0]:
		if _reachable(kmh):
			await _step_steer(kmh, false)
	await _step_steer(120.0, true)
	await _slalom(120.0, 0.7)
	await _slalom(120.0, 0.45)
	if _reachable(180.0):
		await _slalom(180.0, 0.6)
	for kmh: float in [120.0, 180.0, 240.0]:
		if _reachable(kmh):
			await _lane_change(kmh)
	for kmh: float in [120.0, 180.0]:
		if _reachable(kmh):
			await _double_lane_change(kmh)
	await _wall_glance(150.0, 12.0)
	await _wall_glance(100.0, 25.0)
	await _drift()
	if "--telemetry-power" in OS.get_cmdline_user_args():
		await _corner_throttle_brake()
	_guard()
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
	var yaw_max: float = 0.0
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
		yaw_max = maxf(yaw_max, absf(_yaw(car)))
		if t < 2.0:
			pitch_max = maxf(pitch_max, rad_to_deg(car.global_transform.basis.z.y))  # nose-up squat in degrees
		if car.speed_kmh >= 250.0:
			break
	var gaps: Array[float] = []
	for i: int in range(1, shifts.size()):
		gaps.append(snappedf(shifts[i] - shifts[i - 1], 0.01))
	_out["launch"] = {"t_0_100_s": t100, "t_0_200_s": t200, "upshift_times_s": shifts, "shift_gaps_s": gaps,
		"launch_pitch_deg": snappedf(pitch_max, 0.01), "launch_yaw_max_rads": snappedf(yaw_max, 0.001), "launch_x_drift_m": snappedf(car.global_position.x, 0.01)}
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
	var slip_peak: float = 0.0
	var n: int = int(6.0 * HZ)
	for tick: int in n:
		var target: float = 1.0 if int(tick / (half_period * HZ)) % 2 == 0 else -1.0
		_hold(car, kmh)
		_steer_tick(car, target)
		await frames(1)
		st.append(target)
		yw.append(_yaw(car))
		slip_peak = maxf(slip_peak, absf(car.drift_angle_deg))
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
	var key: String = "slalom_%d" % int(kmh) if is_equal_approx(half_period, 0.7) else "slalom_%d_%d" % [int(kmh), int(half_period * 100.0)]
	_out[key] = {"yaw_lag_s": snappedf(best_lag / HZ, 0.001), "flip_to_yaw_reversal_s": snappedf(cross_mean, 0.001), "yaw_amp_rads": snappedf(amp, 0.001),
		"slip_max_deg": snappedf(slip_peak, 0.1), "speed_end_kmh": snappedf(car.speed_kmh, 0.1)}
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

## Two quick half-steer taps in opposite directions (0.35 s each, 0.45 s apart), then centre: a chicane at speed.
## Reports the first lateral swing, the yaw peaks of both taps and the time until the yaw is gone.
func _double_lane_change(kmh: float) -> void:
	var car := _spawn()
	await _to_speed(car, kmh)
	var x0: float = car.global_position.x
	var swing1: float = 0.0
	var peak1: float = 0.0
	var peak2: float = 0.0
	var settle: float = -1.0
	var t_end: float = 0.35 + 0.45 + 0.35
	for tick: int in int(4.0 * HZ):
		var t: float = tick / HZ
		var target: float = 0.0
		if t < 0.35:
			target = 0.5
		elif t >= 0.8 and t < t_end:
			target = -0.5
		_hold(car, kmh)
		_steer_tick(car, target)
		await frames(1)
		var y: float = absf(_yaw(car))
		if t < 0.8:
			peak1 = maxf(peak1, y)
			swing1 = maxf(swing1, absf(car.global_position.x - x0))
		else:
			peak2 = maxf(peak2, y)
		if t >= t_end and settle < 0.0 and y < 0.02:
			settle = t - t_end
	_out["double_lane_change_%d" % int(kmh)] = {"first_move_m": snappedf(swing1, 0.01), "end_offset_m": snappedf(absf(car.global_position.x - x0), 0.01),
		"yaw_peak_1_rads": snappedf(peak1, 0.001), "yaw_peak_2_rads": snappedf(peak2, 0.001), "settle_after_s": snappedf(settle, 0.01),
		"slip_end_deg": snappedf(car.drift_angle_deg, 0.1), "speed_end_kmh": snappedf(car.speed_kmh, 0.1)}
	await cleanup([car])


## Wall glance: the car drives straight (throttle held, wheel centred) into a wall that converges on its right side at
## angle_deg. Reports the speed kept, the yaw peak, the heading change and how long until the yaw is under 0.05 rad/s again.
func _wall_glance(kmh: float, angle_deg: float) -> void:
	var wall := StaticBody3D.new()
	wall.collision_layer = 32  # the track guard layer: the car's body hits it, its tyre rays do not
	wall.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.0, 3.0, 400.0)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	wall.add_child(cs)
	var th: float = deg_to_rad(angle_deg)
	var z_hit: float = -kmh / 3.6 * 2.5  # the wall face crosses x = 1.0 here
	var normal := Vector3(cos(th), 0.0, -sin(th))
	wall.position = Vector3(1.0, 1.5, z_hit) + normal * 0.5
	wall.rotation.y = th
	var car := _spawn()
	await _to_speed(car, kmh)
	car.global_position = Vector3(0.0, 0.47, 0.0)
	add(wall)  # only now: the run-up to speed would have driven into it
	var hit_t: Array[float] = [-1.0]
	var t: float = 0.0
	var kmh_in: float = car.speed_kmh
	var yaw_peak: float = 0.0
	var head_max: float = 0.0
	var para_t: float = -1.0
	var kmh_1s: float = 0.0
	for tick: int in int(5.0 * HZ):
		t = tick / HZ
		_hold(car, kmh)
		_steer_tick(car, 0.0)
		await frames(1)
		var fwd: Vector3 = -car.global_transform.basis.z
		var head: float = rad_to_deg(atan2(fwd.x, -fwd.z))  # positive = nose to the right, into the wall
		if hit_t[0] < 0.0 and absf(head) > 0.8:  # the wall turned the nose (a scrape is below the hit signal's impulse)
			hit_t[0] = t
		if hit_t[0] >= 0.0:
			yaw_peak = maxf(yaw_peak, absf(_yaw(car)))
			head_max = maxf(head_max, absf(head))
			if t - hit_t[0] >= 1.0 and kmh_1s == 0.0:
				kmh_1s = car.speed_kmh
			if t - hit_t[0] > 0.1 and para_t < 0.0 and absf(_yaw(car)) < 0.05:
				para_t = t - hit_t[0]
	var fe: Vector3 = -car.global_transform.basis.z
	_out["wall_glance_%d_%d" % [int(kmh), int(angle_deg)]] = {"hit": hit_t[0] >= 0.0, "speed_in_kmh": snappedf(kmh_in, 0.1), "speed_1s_after_kmh": snappedf(kmh_1s, 0.1),
		"yaw_peak_rads": snappedf(yaw_peak, 0.001), "heading_swing_deg": snappedf(head_max, 0.1), "yaw_settled_after_s": snappedf(para_t, 0.01),
		"heading_end_deg": snappedf(rad_to_deg(atan2(fe.x, -fe.z)), 0.1)}
	await cleanup([car, wall])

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


## Optional (--telemetry-power): half lock held in a corner at 100 km/h for 1 s, then (a) full throttle, (b) lift-off,
## (c) full brake, each for 1.5 s with the wheel held. Reports the slip angle and the yaw against the steady corner:
## how loose the rear gets with the power on, how much the car tucks in on a lift, how it rotates under braking.
func _corner_throttle_brake() -> void:
	var res := {}
	for phase: String in ["power", "lift", "brake"]:
		var car := _spawn()
		await _to_speed(car, 100.0)
		for tick: int in int(1.0 * HZ):
			_hold(car, 100.0)
			_steer_tick(car, 0.5)
			await frames(1)
		var steady: float = absf(_yaw(car))
		var s0: float = signf(_yaw(car))
		var slip_max: float = 0.0
		var yaw_max: float = 0.0
		var yaw_end: float = 0.0
		var spun: bool = false
		for tick: int in int(1.5 * HZ):
			car.input.throttle = 1.0 if phase == "power" else 0.0
			car.input.brake = 1.0 if phase == "brake" else 0.0
			_steer_tick(car, 0.5)
			await frames(1)
			slip_max = maxf(slip_max, absf(car.drift_angle_deg))
			yaw_max = maxf(yaw_max, _yaw(car) * s0)
			yaw_end = _yaw(car) * s0
			spun = spun or absf(car.drift_angle_deg) > 60.0
		res[phase] = {"steady_yaw_rads": snappedf(steady, 0.001), "yaw_peak_over_steady": snappedf(yaw_max / maxf(steady, 0.001), 0.01),
			"yaw_end_over_steady": snappedf(yaw_end / maxf(steady, 0.001), 0.01), "slip_max_deg": snappedf(slip_max, 0.1), "spun": spun,
			"speed_end_kmh": snappedf(car.speed_kmh, 0.1)}
		await cleanup([car])
	_out["corner_throttle_brake"] = res


## The feel targets of the 2026-12-04 balance pass: a tap still moves the car, a swing still swings, and the overshoot,
## the release and the drift hand stay where the turn-in pass put them.
func _guard() -> void:
	if _car_id != CarCatalog.STARTER:
		_guard_class()
		return
	# at 180 km/h since the starter tops out at 240 (DIRECTIVE #055): the lost-swing state this guards against moved 18.0 m there, CI measured 22.2 m
	check(float(_out["lane_change_180"]["lateral_move_m"]) >= 20.5, "lane change 180 km/h moved %.1f m" % float(_out["lane_change_180"]["lateral_move_m"]))
	check(float(_out["slalom_120"]["yaw_amp_rads"]) >= 0.70, "slalom 120 yaw amplitude %.2f" % float(_out["slalom_120"]["yaw_amp_rads"]))
	for key: String in ["steer_120", "steer_180"]:
		var o: Dictionary = _out[key]
		check(float(o["yaw_peak_over_steady"]) <= 1.30, "%s yaw overshoot %.2f" % [key, float(o["yaw_peak_over_steady"])])
		check(float(o["release_settle_s"]) <= 0.55, "%s release settle %.2f s" % [key, float(o["release_settle_s"])])
	check(float(_out["steer_120_touch"]["yaw_t63_s"]) <= 0.20, "touch steer yaw t63 %.2f s" % float(_out["steer_120_touch"]["yaw_t63_s"]))
	var d: Dictionary = _out["drift_110"]
	check(float(d["player_angle_authority_deg"]) >= 30.0, "drift angle authority %.1f deg" % float(d["player_angle_authority_deg"]))
	for key: String in ["follow_steer_1.0", "follow_steer_0.0", "follow_steer_-0.6"]:
		check(not bool(d[key]["spun"]), "drift %s spun" % key)

## Other cars: only "is it obviously broken" bounds (no spin, it turns, nothing rings), not the hero feel targets.
func _guard_class() -> void:
	for key: String in _out.keys():
		if key.begins_with("steer_") and not key.ends_with("_touch") and int(key.trim_prefix("steer_")) >= 100:
			check(float(_out[key]["yaw_peak_over_steady"]) <= 1.5, "%s %s yaw overshoot %.2f" % [_car_id, key, float(_out[key]["yaw_peak_over_steady"])])
		if key.begins_with("lane_change_"):
			check(float(_out[key]["lateral_move_m"]) >= 8.0, "%s %s moved %.1f m" % [_car_id, key, float(_out[key]["lateral_move_m"])])
	for key: String in ["follow_steer_1.0", "follow_steer_0.0", "follow_steer_-0.6"]:
		check(not bool(_out["drift_110"][key]["spun"]), "%s drift %s spun" % [_car_id, key])


func _write() -> void:
	var tag: String = "run" if _car_id == CarCatalog.STARTER else "run_" + _car_id
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--telemetry-tag="):
			tag = a.trim_prefix("--telemetry-tag=")
	var dir: String = ProjectSettings.globalize_path("res://").path_join("../evidence/handling")
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(dir.path_join("telemetry_%s.json" % tag), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_out, " ", false))
	print("TELEMETRY ", JSON.stringify(_out))

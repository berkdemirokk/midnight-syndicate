extends "res://tests/test_case.gd"
## Held steering alone must stay controllable on every shipped car (handling-fix lane).
## Full lock held for 2.5 s with the throttle trimmed to hold the entry speed, no handbrake: the body slip stays under
## the limit and the car never enters a drift. Also a 200 ms touch tap and the brake-while-turning case.

const FlatWorld = preload("res://tests/helpers/flat_world.gd")
const HOLD_S: float = 2.5
const SLIP_LIMIT_DEG: float = 20.0
const SLIP_LIMIT_FAST_DEG: float = 24.0  ## 200 km/h
const TICKS_PER_S: int = 60
const GRID_Y: float = 0.47


func _ids() -> Array[String]:
	var out: Array[String] = []
	for id: String in CarCatalog.available_ids():
		out.append(id)
	return out


func _spawn(id: String) -> ArcadeCar:
	var car := ArcadeCar.new()
	car.spec = load(CarCatalog.spec_path(id)) as CarSpec
	add(car)
	car.reset_to(Transform3D(Basis.IDENTITY, Vector3(0.0, GRID_Y, 0.0)))
	return car


## Speed to hold: capped at 90 % of the car's top speed so slow cars are tested at a speed they can reach.
func _target(car: ArcadeCar, kmh: float) -> float:
	return minf(kmh, car.spec.top_speed_kmh * 0.9)


func _reach(car: ArcadeCar, kmh: float) -> void:
	var guard: int = 0
	while car.speed_kmh < kmh and guard < TICKS_PER_S * 60:
		car.input.throttle = 1.0
		await frames(1)
		guard += 1


func _hold(car: ArcadeCar, kmh: float) -> void:
	car.input.throttle = clampf(0.5 + (kmh - car.speed_kmh) * 0.02, 0.0, 1.0)


func test_full_lock_hold_all_cars() -> void:
	var ground: StaticBody3D = FlatWorld.make_ground(0.0)
	add(ground)
	var worst: Dictionary = {}
	for id: String in _ids():
		for kmh: float in [120.0, 200.0]:
			var car: ArcadeCar = _spawn(id)
			var want: float = _target(car, kmh)
			await _reach(car, want)
			car.input.steer = 1.0
			var slip_max: float = 0.0
			var drifted: bool = false
			var up_min: float = 1.0
			for tick: int in int(HOLD_S * TICKS_PER_S):
				_hold(car, want)
				await frames(1)
				slip_max = maxf(slip_max, absf(car.drift_angle_deg))
				drifted = drifted or car.is_drifting
				up_min = minf(up_min, car.global_transform.basis.y.y)
			var limit: float = SLIP_LIMIT_DEG if kmh < 150.0 else SLIP_LIMIT_FAST_DEG
			print("STEERHOLD %s %.0f(%.0f) slip=%.1f drift=%s up=%.2f end=%.0f" % [id, kmh, want, slip_max, drifted, up_min, car.speed_kmh])
			check(slip_max <= limit, "%s full lock at %.0f km/h: slip %.1f deg, want <= %.0f" % [id, want, slip_max, limit])
			check(not drifted, "%s full lock at %.0f km/h entered a drift without the handbrake" % [id, want])
			check(up_min > 0.8, "%s full lock at %.0f km/h tipped (up %.2f)" % [id, want, up_min])
			if not worst.has(kmh) or slip_max > float(worst[kmh]):
				worst[kmh] = slip_max
			await cleanup([car])
	metric("worst_slip_120_deg", snappedf(float(worst.get(120.0, 0.0)), 0.1))
	metric("worst_slip_200_deg", snappedf(float(worst.get(200.0, 0.0)), 0.1))
	await cleanup([ground])


## Brake and full lock together from 150 km/h (a player braking into a corner) must not spin the car.
func test_brake_while_turning_all_cars() -> void:
	var ground: StaticBody3D = FlatWorld.make_ground(0.0)
	add(ground)
	var worst: float = 0.0
	for id: String in _ids():
		var car: ArcadeCar = _spawn(id)
		var want: float = _target(car, 150.0)
		await _reach(car, want)
		car.input.steer = 1.0
		car.input.throttle = 0.0
		car.input.brake = 1.0
		var slip_max: float = 0.0
		var yaw0: float = car.rotation.y
		for tick: int in int(1.5 * TICKS_PER_S):
			await frames(1)
			slip_max = maxf(slip_max, absf(car.drift_angle_deg))
		print("BRAKETURN %s slip=%.1f end=%.0f" % [id, slip_max, car.speed_kmh])
		check(slip_max <= 22.0, "%s brake plus full lock from %.0f km/h: slip %.1f deg, want <= 22" % [id, want, slip_max])
		worst = maxf(worst, slip_max)
		await cleanup([car])
	metric("worst_brake_turn_slip_deg", snappedf(worst, 0.1))
	await cleanup([ground])


## The handbrake still starts a drift on every car (drift events depend on it).
func test_handbrake_drift_all_cars() -> void:
	var ground: StaticBody3D = FlatWorld.make_ground(0.0)
	add(ground)
	for id: String in _ids():
		var car: ArcadeCar = _spawn(id)
		var want: float = _target(car, 100.0)
		await _reach(car, want)
		car.input.steer = 1.0
		car.input.handbrake = true
		var drifted: bool = false
		for tick: int in TICKS_PER_S:
			_hold(car, want)
			await frames(1)
			drifted = drifted or car.is_drifting
		check(drifted, "%s: handbrake plus steer at %.0f km/h did not start a drift" % [id, want])
		await cleanup([car])
	await cleanup([ground])


## A 200 ms touch tap (pad binary, ramp speed-scaled) must not spin any car: slip stays small, no drift, heading change modest.
func test_touch_tap_all_cars() -> void:
	var ground: StaticBody3D = FlatWorld.make_ground(0.0)
	add(ground)
	var worst: float = 0.0
	for id: String in _ids():
		for kmh: float in [120.0, 200.0]:
			var car: ArcadeCar = _spawn(id)
			var want: float = _target(car, kmh)
			await _reach(car, want)
			var drv := PlayerDriver.new()
			drv.touch_device = true  # auto throttle, as on a phone
			car.add_child(drv)
			await frames(1)
			drv.set_touch_steer(1.0)
			var slip_max: float = 0.0
			var drifted: bool = false
			for tick: int in 12:  # 200 ms
				await frames(1)
				slip_max = maxf(slip_max, absf(car.drift_angle_deg))
				drifted = drifted or car.is_drifting
			drv.set_touch_steer(0.0)
			var yaw0: float = car.rotation.y
			var turned: float = 0.0
			for tick: int in 120:
				await frames(1)
				slip_max = maxf(slip_max, absf(car.drift_angle_deg))
				drifted = drifted or car.is_drifting
			var fwd: Vector3 = -car.global_transform.basis.z
			turned = absf(rad_to_deg(Vector3(0.0, 0.0, -1.0).signed_angle_to(Vector3(fwd.x, 0.0, fwd.z), Vector3.UP)))
			print("TAP %s %.0f slip=%.1f turned=%.0f drift=%s" % [id, want, slip_max, turned, drifted])
			check(not drifted, "%s: a 200 ms tap at %.0f km/h started a drift" % [id, want])
			check(slip_max <= 12.0, "%s: a 200 ms tap at %.0f km/h gave %.1f deg of slip, want <= 12" % [id, want, slip_max])
			check(turned <= 20.0, "%s: a 200 ms tap at %.0f km/h turned the car %.0f deg, want <= 20" % [id, want, turned])
			worst = maxf(worst, slip_max)
			await cleanup([car])
	metric("worst_tap_slip_deg", snappedf(worst, 0.1))
	await cleanup([ground])


## Sable under held steer: the yaw rate must not collapse after the turn-in peak and rebound (the wobble).
func test_sable_turn_in_is_damped() -> void:
	var ground: StaticBody3D = FlatWorld.make_ground(0.0)
	add(ground)
	for kmh: float in [120.0, 200.0]:
		var car: ArcadeCar = _spawn("noctra_sable")
		await _reach(car, kmh)
		var yaw: PackedFloat32Array = PackedFloat32Array()
		for tick: int in 240:
			car.input.throttle = 1.0
			car.input.steer = minf(1.0, float(tick) / 12.0)  # keyboard-like ramp
			await frames(1)
			yaw.append(absf(car.angular_velocity.y))
		var peak: float = 0.0
		var peak_t: int = 0
		for i: int in yaw.size():
			if yaw[i] > peak:
				peak = yaw[i]
				peak_t = i
		var dip: float = peak
		for i: int in range(peak_t, mini(peak_t + 60, yaw.size())):
			dip = minf(dip, yaw[i])
		var late_lo: float = 99.0
		var late_hi: float = 0.0
		for i: int in range(120, yaw.size()):
			late_lo = minf(late_lo, yaw[i])
			late_hi = maxf(late_hi, yaw[i])
		print("SABLE %.0f peak=%.2f dip=%.2f late=%.2f..%.2f" % [kmh, peak, dip, late_lo, late_hi])
		metric("sable_dip_ratio_%d" % int(kmh), snappedf(dip / maxf(peak, 0.001), 0.01))
		check(dip >= 0.35 * peak, "Sable at %.0f km/h: yaw fell to %.2f after a %.2f peak (a lull, want >= 35 %%)" % [kmh, dip, peak])
		check(late_hi - late_lo <= 0.3 * peak, "Sable at %.0f km/h: yaw still swings %.2f..%.2f after 2 s (peak %.2f)" % [kmh, late_lo, late_hi, peak])
		await cleanup([car])
	await cleanup([ground])

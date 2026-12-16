extends "res://tests/test_case.gd"
## Feel numbers across the car classes: launch to 90 % top speed, yaw response after a full-lock step,
## a glancing and a head-on wall hit (speed kept), nitro kick 60 to 120 km/h. Every number is printed (FEEL ...)
## and kept as a metric. Targets are the arcade bands in docs/design/HANDLING_2026-11-28.md.

const FlatWorld = preload("res://tests/helpers/flat_world.gd")
const HZ: float = 60.0
const KMH_PER_MS: float = 3.6
const LAUNCH_CAP_TICKS: int = 60 * 60
const SPEC_NAMES: Array[String] = ["noctra_sable", "noctra_vela", "kestrel_gtr", "arden_bruiser", "atmaca_stock"]
## The Bruiser bands moved down with the grip balance fix (rear grip 1.24 -> 1.46: the old rear spun the wheels, 4.25 s -> 3.47 s).
## 0-100 km/h bands per class (dev PC, headless, 60 Hz): each class keeps its own pull.
## Feel pass 2026-12-08 (ArcadeCar.ARCADE_DRIVE_MULT 1.25): every band moved about 20 % quicker, class order kept.
## The starter's bands are DIRECTIVE #055 (2026-12-15): 240 km/h, 0-100 in 4.5-5.0 s, 0-200 in 13-16 s (CI: 4.83 s and 13.05 s).
const LAUNCH_BAND: Dictionary = {"noctra_sable": [4.5, 5.0], "noctra_vela": [3.0, 3.7], "kestrel_gtr": [2.4, 3.1], "arden_bruiser": [3.1, 3.9], "atmaca_stock": [6.1, 7.6]}
## 90 % of top speed from rest (s), pinned to about +-8 % of the 2026-11-28 speed-feel tune (HANDLING doc, "Speed feel").
## Street cars must stay within STREET_TIME90_MAX_S (13 s). A tuning pass moves these bands on purpose.
const TIME90_BAND: Dictionary = {"noctra_sable": [13.8, 16.2], "noctra_vela": [8.3, 9.8], "kestrel_gtr": [10.6, 12.5], "arden_bruiser": [8.3, 9.8], "atmaca_stock": [9.3, 11.0]}
## Street cars (all but the Kestrel GT and the starter, which has its ordered pace) must also reach 90 % of top speed within the brief target of 13 s.
const STREET_TIME90_MAX_S: float = 13.0


func _spawn(spec_name: String, x: float, z: float = 0.0, y: float = 0.47) -> ArcadeCar:
	var car := ArcadeCar.new()
	car.spec = load("res://vehicles/specs/%s.tres" % spec_name) as CarSpec
	add(car)
	car.reset_to(Transform3D(Basis.IDENTITY, Vector3(x, y, z)))
	return car


func _say(key: String, value: float) -> void:
	metric(key, value)
	print("FEEL %s = %.3f" % [key, value])


func _hold(car: ArcadeCar, kmh: float) -> void:
	car.input.throttle = clampf(0.5 + (kmh - car.speed_kmh) * 0.02, 0.0, 1.0)


func _wall_box(size: Vector3, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	body.position = at
	return body


func test_feel_launch_per_class() -> void:
	var ground: StaticBody3D = FlatWorld.make_ground(0.0)
	add(ground)
	var t100s: Dictionary = {}
	for spec_name: String in SPEC_NAMES:
		var car: ArcadeCar = _spawn(spec_name, 0.0)
		car.input.throttle = 1.0
		var t100: float = -1.0
		var t90: float = -1.0
		var top: float = 0.0
		var target90: float = car.spec.top_speed_kmh * 0.9
		for tick: int in LAUNCH_CAP_TICKS:
			await frames(1)
			if t100 < 0.0 and car.speed_kmh >= 100.0:
				t100 = float(tick + 1) / HZ
			if t90 < 0.0 and car.speed_kmh >= target90:
				t90 = float(tick + 1) / HZ
			top = maxf(top, car.speed_kmh)
		_say(spec_name + "_0_100_s", t100)
		t100s[spec_name] = t100
		var band: Array = LAUNCH_BAND[spec_name]
		check_range(t100, band[0], band[1], spec_name + " 0-100 km/h (s)")
		var band90: Array = TIME90_BAND[spec_name]
		check_range(t90, band90[0], band90[1], spec_name + " time to 90 % of top (s)")
		if not ["kestrel_gtr", "noctra_sable"].has(spec_name):
			check(t90 > 0.0 and t90 <= STREET_TIME90_MAX_S, "%s time to 90 %% of top %.2f s, want <= %.1f" % [spec_name, t90, STREET_TIME90_MAX_S])
		_say(spec_name + "_90pct_top_s", t90)
		_say(spec_name + "_top_kmh", top)
		await cleanup([car])
	# class identity since DIRECTIVE #055: the starter is the slowest modern car off the line, so every car bought after it launches harder
	check(float(t100s["arden_bruiser"]) < float(t100s["noctra_sable"]), "Bruiser 0-100 %.2f s must be quicker than the starter's %.2f s" % [t100s["arden_bruiser"], t100s["noctra_sable"]])
	check(float(t100s["noctra_vela"]) < float(t100s["noctra_sable"]), "Vela 0-100 %.2f s must be quicker than the starter's %.2f s" % [t100s["noctra_vela"], t100s["noctra_sable"]])
	await cleanup([ground])


func test_feel_yaw_response() -> void:
	var ground: StaticBody3D = FlatWorld.make_ground(0.0)
	add(ground)
	for spec_name: String in ["noctra_sable", "kestrel_gtr", "atmaca_stock"]:
		for speed: float in [60.0, 120.0, 180.0]:
			var car: ArcadeCar = _spawn(spec_name, 0.0)
			var guard: int = 0
			while car.speed_kmh < speed and guard < 60 * 40:
				_hold(car, speed)
				await frames(1)
				guard += 1
			car.input.steer = 1.0
			var yaw: Array[float] = []
			for tick: int in 60:
				_hold(car, speed)
				await frames(1)
				yaw.append(absf(car.angular_velocity.y))
			var steady: float = 0.0
			for i: int in range(45, 60):
				steady += yaw[i]
			steady /= 15.0
			var rise: float = -1.0
			for i: int in yaw.size():
				if yaw[i] >= 0.9 * steady:
					rise = float(i + 1) / HZ
					break
			_say("%s_yaw_rise_%d_s" % [spec_name, int(speed)], rise)
			check(rise > 0.0 and rise <= (0.25 if speed < 170.0 else 0.35), "%s yaw rise %.3f s at %d km/h" % [spec_name, rise, int(speed)])
			_say("%s_yaw_steady_%d_rads" % [spec_name, int(speed)], steady)
			await cleanup([car])
	await cleanup([ground])


## Hits a wall at angle_deg from its surface (glancing) with speed_kmh, coasting. Returns speed kept (0..1).
func _wall_hit(spec_name: String, speed_kmh: float, glancing_deg: float, guard_material: bool = false) -> float:
	var ground: StaticBody3D = FlatWorld.make_ground(0.0)
	add(ground)
	var wall: StaticBody3D = null
	var car: ArcadeCar = null
	if glancing_deg > 0.0:
		# wall plane x = 3, car heads +X at glancing_deg from the -Z heading (about 15 deg off the wall)
		wall = _wall_box(Vector3(0.5, 6.0, 300.0), Vector3(3.25, 3.0, 0.0))
		if guard_material:
			# TrackGuard uses layer 32, no friction and no bounce; world walls use layer 1.
			wall.collision_layer = 32
			var material := PhysicsMaterial.new()
			material.friction = 0.0
			material.bounce = 0.0
			wall.physics_material_override = material
		add(wall)
		var yaw_rad: float = -deg_to_rad(glancing_deg)
		car = _spawn(spec_name, -2.0)
		car.reset_to(Transform3D(Basis(Vector3.UP, yaw_rad), Vector3(-2.0, 0.47, 0.0)))
	else:
		# head-on: wall plane z = -30, car heads -Z
		wall = _wall_box(Vector3(300.0, 6.0, 0.5), Vector3(0.0, 3.0, -30.25))
		add(wall)
		car = _spawn(spec_name, 0.0)
	await frames(2)
	var fwd: Vector3 = -car.global_transform.basis.z
	car.linear_velocity = fwd * speed_kmh / KMH_PER_MS
	var pre: float = speed_kmh
	var post_sum: float = 0.0
	var post_n: int = 0
	var body_contact_seen: bool = false
	for tick: int in 150:
		await frames(1)
		body_contact_seen = body_contact_seen or car._contact_t > 0.0
		if tick >= 100:
			post_sum += car.speed_kmh
			post_n += 1
	var kept: float = (post_sum / maxf(float(post_n), 1.0)) / maxf(pre, 0.001)
	if guard_material:
		check(body_contact_seen, "guard %.0f km/h at %.0f deg: no body contact detected" % [speed_kmh, glancing_deg])
	print("FEEL wall end x %.2f z %.2f" % [car.global_position.x, car.global_position.z])
	await cleanup([car, wall, ground])
	return kept


func test_feel_wall_hits() -> void:
	var glance: float = await _wall_hit("noctra_sable", 120.0, 15.0)
	var head: float = await _wall_hit("noctra_sable", 120.0, 0.0)
	var glance_vela: float = await _wall_hit("noctra_vela", 120.0, 15.0)
	_say("sable_glancing_wall_speed_kept_120", glance)
	_say("sable_head_on_wall_speed_kept_120", head)
	_say("vela_glancing_wall_speed_kept_120", glance_vela)
	check(glance >= 0.80, "glancing wall hit kept %.2f of speed, want >= 0.80" % glance)
	check(glance_vela >= 0.80, "vela glancing wall hit kept %.2f of speed, want >= 0.80" % glance_vela)
	check(head >= 0.0 and head < 0.5, "head-on wall hit kept %.2f: a head-on hit must still cost most of the speed" % head)


## Guard-like contacts at racing speeds: report coast-down and keep the head-on check above separate.
func test_guard_glancing_speed_retention() -> void:
	for speed: float in [120.0, 200.0]:
		for angle: float in [15.0, 30.0]:
			var retained: float = await _wall_hit("noctra_sable", speed, angle, true)
			metric("guard_%d_kmh_%d_deg_retained" % [int(speed), int(angle)], retained)
			var minimum: float = 0.84 if angle == 15.0 else 0.74
			check(retained >= minimum, "guard %.0f km/h at %.0f deg retained %.3f of speed; expected at least %.2f" % [speed, angle, retained, minimum])


## Starter as PlayerDriver sets it up, at kmh on flat ground, full steer (and the drift button) for hold_s. Returns the speed
## at the end of the hold and 1 s after it.
func _corner(kmh: float, drift: bool, hold_s: float) -> Vector2:
	var ground: StaticBody3D = FlatWorld.make_ground(0.0)
	add(ground)
	var car: ArcadeCar = _spawn("noctra_sable", 0.0)
	car.drift_servo = true
	await _run_to_kmh(car, kmh)
	car.input.steer = 1.0
	car.input.handbrake = drift
	await frames(roundi(hold_s * HZ))
	var at_end: float = car.speed_kmh
	car.input.steer = 0.0
	car.input.handbrake = false
	await frames(60)
	var after: float = car.speed_kmh
	await cleanup([car, ground])
	return Vector2(at_end, after)


## 2026-12-14: a full-lock bend gained 29 km/h in 2 s and a 150 km/h drift came out at 134: nobody needed the brake or the drift.
func test_player_bend_costs_speed_and_a_drift_pays() -> void:
	var bend: Vector2 = await _corner(200.0, false, 2.0)
	_say("sable_bend_200_after_2s_kmh", bend.x)
	# 185 to 210 with the 286 km/h starter; at 200 the ordered 240 km/h one has little drive left over, so full lock costs it more (CI: 179)
	check_range(bend.x, 172.0, 200.0, "full lock for 2 s from 200 km/h costs some speed, no straight-line pull (km/h)")
	var drift: Vector2 = await _corner(150.0, true, 1.5)
	_say("sable_drift_150_end_kmh", drift.x)
	_say("sable_drift_150_exit_kmh", drift.y)
	check_range(drift.x, 148.0, 172.0, "a held 1.5 s drift from 150 km/h keeps its speed (km/h)")


## 2026-12-14: the guard wall was a free rail (150 -> 182 km/h in 2 s with the pad held into it).
func test_leaning_on_the_guard_costs_speed_and_never_holds_the_car() -> void:
	var ground: StaticBody3D = FlatWorld.make_ground(0.0)
	add(ground)
	var wall: StaticBody3D = _wall_box(Vector3(0.5, 6.0, 900.0), Vector3(3.25, 3.0, -300.0))
	wall.collision_layer = 32
	var material := PhysicsMaterial.new()
	material.friction = 0.0
	wall.physics_material_override = material
	add(wall)
	var car: ArcadeCar = _spawn("noctra_sable", 1.6)
	car.drift_servo = true
	await frames(2)
	car.linear_velocity = Vector3(0.0, 0.0, -150.0 / KMH_PER_MS)
	car.input.throttle = 1.0
	car.input.steer = 1.0
	await frames(90)
	_say("sable_guard_lean_150_after_1_5s_kmh", car.speed_kmh)
	check(car.wall_contact_s() > 0.5, "the car leans on the guard (%.2f s)" % car.wall_contact_s())
	check_range(car.speed_kmh, 70.0, 145.0, "speed after 1.5 s of leaning on the guard from 150 km/h (km/h)")
	car.linear_velocity = Vector3.ZERO
	await frames(120)
	_say("sable_guard_restart_2s_kmh", car.speed_kmh)
	check(car.speed_kmh > 25.0, "from a standstill the car still drives along the wall with the pad held into it (%.0f km/h)" % car.speed_kmh)
	await cleanup([car, wall, ground])


func test_feel_nitro_kick() -> void:
	var ground: StaticBody3D = FlatWorld.make_ground(0.0)
	add(ground)
	var times: Array[float] = []
	for nitro_on: bool in [false, true]:
		var car: ArcadeCar = _spawn("noctra_sable", 0.0)
		await _run_to_kmh(car, 60.0)
		var t: float = -1.0
		for tick: int in 60 * 20:
			car.input.throttle = 1.0
			car.input.nitro = nitro_on
			await frames(1)
			if car.speed_kmh >= 120.0:
				t = float(tick + 1) / HZ
				break
		times.append(t)
		await cleanup([car])
	_say("sable_60_120_s_no_nitro", times[0])
	_say("sable_60_120_s_nitro", times[1])
	_say("sable_nitro_gain_60_120_s", times[0] - times[1])
	check(times[0] - times[1] >= 0.5, "nitro gain 60-120 km/h %.2f s, want >= 0.5" % (times[0] - times[1]))
	await cleanup([ground])


func _run_to_kmh(car: ArcadeCar, kmh: float) -> void:
	var guard: int = 0
	car.input.throttle = 1.0
	while car.speed_kmh < kmh and guard < 60 * 40:
		await frames(1)
		guard += 1


class OpposingGuide extends PlayerDriver:
	var requested: float

	func _manual_steer(_delta: float) -> float:
		return requested

	func _assist_steer() -> float:
		return -signf(requested) * 0.5 if requested != 0.0 else 0.5


func test_player_assists_respect_direction_across_catalogue() -> void:
	var car := ArcadeCar.new()
	var driver := OpposingGuide.new()
	driver._car = car
	driver.steering_mode_fallback = PlayerDriver.MODE_ASSIST
	car.drift_servo = true
	for entry: Dictionary in CarCatalog.DEFAULT_CARS:
		var id: String = entry["id"]
		car.spec = load(CarCatalog.spec_path(id)) as CarSpec
		driver.requested = 0.0
		check(driver._update_steer(1.0 / 60.0) > 0.0, id + " lost hands-off guidance")
		for request: float in [-1.0, -0.1, 0.1, 1.0]:
			driver.requested = request
			var guided := driver._update_steer(1.0 / 60.0)
			check(guided * request > 0.0, id + " line guidance opposed manual steering")
			for angle: float in [-45.0, 45.0]:
				check(car._assisted_steer(guided, angle, 1.0) * request > 0.0, id + " drift assist reversed steering")
	driver.free()
	car.free()


func test_sable_analog_steering_preserves_direction_and_is_continuous() -> void:
	var car := ArcadeCar.new()
	car.spec = load("res://vehicles/specs/noctra_sable.tres") as CarSpec
	for slip: float in [-45.0, 45.0]:
		for over: float in [0.0, 0.5, 1.0]:
			var previous: float = car._assisted_steer(-1.0, slip, over)
			for step: int in range(1, 201):
				var input: float = -1.0 + float(step) * 0.01
				var command: float = car._assisted_steer(input, slip, over)
				check(command * input >= -0.000001, "Sable assist reversed steer %.3f with slip %.1f: %.3f" % [input, slip, command])
				check(absf(command - previous) < 0.025, "Sable steering jumped near %.3f with slip %.1f" % [input, slip])
				previous = command
	car.free()


func test_combined_resistance_does_not_reverse_slow_motion() -> void:
	var ground: StaticBody3D = FlatWorld.make_ground(0.0)
	add(ground)
	for direction: float in [-1.0, 1.0]:
		var car: ArcadeCar = _spawn("noctra_sable", 0.0)
		await frames(90)
		check(car.grounded_wheels >= 2, "slow braking test has insufficient wheel contact")
		car.input.throttle = 0.0
		car.input.brake = 0.0  # At low speed the service brake commands reverse.
		car.input.handbrake = true
		car.linear_velocity = -car.global_transform.basis.z * direction * 0.01
		await frames(2)
		var forward_velocity: float = car.linear_velocity.dot(-car.global_transform.basis.z)
		check(forward_velocity * direction >= -0.005, "combined handbrake and rolling resistance reversed slow motion: %.5f" % forward_velocity)
		await cleanup([car])
	await cleanup([ground])

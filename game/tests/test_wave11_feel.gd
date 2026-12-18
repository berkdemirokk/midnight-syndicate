extends "res://tests/test_case.gd"
## Wave 11 feel pass: every catalog car has its own handling identity, the catalog spans a real range on the
## fields a driver feels, three archetypes answer the wheel differently on the road, and the chase camera pulls
## back with speed and swings in a drift. The identity is the chassis part of a CarSpec (grip, slip, lock, yaw,
## drift, brakes, weight), not top speed or power, so two cars with one identity drive the same.

const FlatWorld = preload("res://tests/helpers/flat_world.gd")
const ARCHETYPES: Array[String] = ["bosfor_moda", "arden_bruiser", "kestrel_apex"]
## Minimum spread of each fingerprinted field across the catalog: below this the fleet has collapsed to one feel.
const MIN_SPAN: Dictionary = {"grip_front": 0.35, "steer_speed": 2.0, "yaw_damping": 1.0, "drift_rear_grip_mult": 0.18, "peak_slip_deg": 2.5, "downforce": 1.0}


## One string for the handling fields of a car: grip front/rear, peak slip, downforce, lock low/high and steer
## speed, yaw damping, drift rear grip, brake force, front weight.
static func handling_identity(s: CarSpec) -> String:
	return "g%.2f/%.2f p%.1f df%.2f s%.1f/%.1f@%.1f y%.2f d%.2f b%.0f wf%.2f" % [
		s.grip_front, s.grip_rear, s.peak_slip_deg, s.downforce, s.steer_angle_low_deg,
		s.steer_angle_high_deg, s.steer_speed, s.yaw_damping, s.drift_rear_grip_mult,
		s.brake_force, s.weight_front]


func _catalog_specs() -> Dictionary:
	var out: Dictionary = {}
	for entry: Dictionary in CarCatalog.ALL_CARS:
		var id: String = entry["id"]
		var spec: CarSpec = load(CarCatalog.spec_path(id)) as CarSpec
		check(spec != null, "%s: spec does not load" % id)
		if spec != null:
			out[id] = spec
	return out


func test_every_catalog_car_has_its_own_handling_identity() -> void:
	var specs: Dictionary = _catalog_specs()
	var by_identity: Dictionary = {}
	var duplicates: Array[String] = []
	for id: String in specs:
		var key: String = handling_identity(specs[id] as CarSpec)
		print("FEEL11 %s %s" % [id, key])
		if by_identity.has(key):
			duplicates.append("%s = %s" % [id, by_identity[key]])
		else:
			by_identity[key] = id
	metric("catalog_cars", specs.size())
	metric("handling_identities", by_identity.size())
	check(specs.size() >= 30, "catalog has %d cars, expected the full fleet" % specs.size())
	check(duplicates.is_empty(), "cars sharing one handling identity: %s" % ", ".join(duplicates))


func test_handling_range_across_the_catalog() -> void:
	var specs: Dictionary = _catalog_specs()
	for field: String in MIN_SPAN:
		var lo: float = INF
		var hi: float = -INF
		for id: String in specs:
			var v: float = float((specs[id] as CarSpec).get(field))
			lo = minf(lo, v)
			hi = maxf(hi, v)
		metric("span_" + field, snappedf(hi - lo, 0.01))
		check(hi - lo >= float(MIN_SPAN[field]), "%s spans %.2f across the catalog (%.2f..%.2f), expected at least %.2f" % [field, hi - lo, lo, hi, float(MIN_SPAN[field])])


func _hold(car: ArcadeCar, kmh: float) -> void:
	car.input.throttle = clampf(0.5 + (kmh - car.speed_kmh) * 0.02, 0.0, 1.0)


## Three archetypes at 120 km/h, full lock: the yaw they settle at must differ by a clear margin, not just on paper.
func test_archetypes_answer_the_wheel_differently() -> void:
	var ground: StaticBody3D = FlatWorld.make_ground(0.0)
	add(ground)
	var steady: Dictionary = {}
	for id: String in ARCHETYPES:
		var car := ArcadeCar.new()
		car.spec = load(CarCatalog.spec_path(id)) as CarSpec
		add(car)
		car.reset_to(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.47, 0.0)))
		var guard: int = 0
		while car.speed_kmh < 120.0 and guard < 60 * 40:
			_hold(car, 120.0)
			await frames(1)
			guard += 1
		check(car.speed_kmh >= 115.0, "%s reached 120 km/h before the corner (%.0f)" % [id, car.speed_kmh])
		car.input.steer = 1.0
		var sum: float = 0.0
		var n: int = 0
		for tick: int in 90:
			_hold(car, 120.0)
			await frames(1)
			if tick >= 30:
				sum += absf(car.angular_velocity.y)
				n += 1
		var yaw: float = sum / maxf(float(n), 1.0)
		steady[id] = yaw
		metric("yaw_steady_120_" + id, snappedf(yaw, 0.01))
		check(car.grounded_wheels >= 2, "%s left the ground in the 120 km/h corner" % id)
		await cleanup([car])
	await cleanup([ground])
	var lo: float = INF
	var hi: float = 0.0
	for id: String in steady:
		lo = minf(lo, float(steady[id]))
		hi = maxf(hi, float(steady[id]))
	metric("yaw_spread_120", snappedf(hi / maxf(lo, 0.001), 0.01))
	check(hi / maxf(lo, 0.001) >= 1.25, "the archetypes' 120 km/h yaw spans only %.2f..%.2f rad/s: they feel the same" % [lo, hi])


## The lens stays one lens at every speed and the camera stands a little further back at top speed, so the car keeps its size
## (owner rule 2026-12-15; on 2026-12-14 the lens opened instead), and the rig trails the side the tail slides to in a drift.
func test_chase_camera_responds_to_speed_and_drift() -> void:
	var ground: StaticBody3D = FlatWorld.make_ground(0.0)
	add(ground)
	var car := ArcadeCar.new()
	car.spec = load("res://vehicles/specs/noctra_sable.tres") as CarSpec
	add(car)
	car.reset_to(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.47, 0.0)))
	var cam := ChaseCamera.new()
	cam.target = car
	add(cam)
	cam.apply_view("near")  # whatever view this machine has saved
	await frames(2)
	var dist_rest: float = cam._goal_offset().x
	var fov_rest: float = cam.compute_base_fov()
	car.linear_velocity = -car.global_transform.basis.z * car.spec.top_speed_kmh / 3.6
	await frames(2)
	var dist_top: float = cam._goal_offset().x
	var fov_top: float = cam.compute_base_fov()
	metric("camera_distance_rest_m", snappedf(dist_rest, 0.01))
	metric("camera_distance_top_m", snappedf(dist_top, 0.01))
	metric("camera_fov_rest_deg", snappedf(fov_rest, 0.1))
	metric("camera_fov_top_deg", snappedf(fov_top, 0.1))
	var size_ratio: float = (dist_rest * tan(deg_to_rad(fov_rest) * 0.5)) / (dist_top * tan(deg_to_rad(fov_top) * 0.5))
	metric("camera_car_size_top_over_rest", snappedf(size_ratio, 0.01))
	check(absf(dist_top - dist_rest) < 1.0, "follow distance at top speed %.2f m, at rest %.2f m: more than a metre apart" % [dist_top, dist_rest])
	check(size_ratio > 0.85 and size_ratio < 1.15, "the car is %.2f times its standing size at top speed" % size_ratio)
	check(absf(fov_top - fov_rest) < 0.5, "one lens since 2026-12-15 (owner rule): it opens %.1f deg from rest to top speed" % (fov_top - fov_rest))
	car.linear_velocity = Vector3.ZERO
	car.drift_angle_deg = 20.0
	var swing_right: float = cam._goal_offset().y
	car.drift_angle_deg = -20.0
	var swing_left: float = cam._goal_offset().y
	metric("camera_drift_swing_m", snappedf(absf(swing_right - swing_left), 0.01))
	check(swing_right * swing_left < 0.0, "drift swing does not change side with the slip (%.2f, %.2f)" % [swing_right, swing_left])
	check(absf(swing_right - swing_left) >= 0.8, "drift swing is only %.2f m from one side to the other" % absf(swing_right - swing_left))
	await cleanup([cam, car, ground])


## Speed FOV curve: monotone from the rest lens to the top lens (equal since 2026-12-15, no opening), never past the cap.
func test_speed_fov_curve_monotone() -> void:
	var cam := ChaseCamera.new()
	add(cam)
	cam.apply_preset("B")
	var prev: float = -1.0
	for i in 11:
		var f: float = lerpf(cam.fov_rest, cam.fov_top, pow(float(i) / 10.0, cam.fov_curve))
		check(f >= prev, "FOV curve not monotone at step %d" % i)
		prev = f
	check(absf(cam.fov_top - cam.fov_rest) < 0.5, "preset B opens the lens %.1f deg: one lens since 2026-12-15" % (cam.fov_top - cam.fov_rest))
	check(cam.fov_top <= cam.fov_cap_deg(), "top lens %.1f above the cap %.1f" % [cam.fov_top, cam.fov_cap_deg()])
	cam.queue_free()
	await frames(1)

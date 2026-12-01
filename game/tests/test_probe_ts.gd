extends "res://tests/test_case.gd"
const FlatWorld = preload("res://tests/helpers/flat_world.gd")
const K: float = 3.6
var st: float = 0.0
func _kb(car: ArcadeCar, target: float) -> void:
	var rate: float = lerpf(6.0, 2.2, clampf(car.speed_kmh / 286.0, 0.0, 1.0))
	if target == 0.0:
		rate *= 2.5
	st = move_toward(st, target, rate / 60.0)
	car.input.steer = st
func test_ts() -> void:
	var g := FlatWorld.make_ground(0.0)
	add(g)
	for sp: float in [120.0, 200.0]:
		var car := ArcadeCar.new()
		car.spec = load("res://vehicles/specs/noctra_sable.tres") as CarSpec
		add(car)
		car.reset_to(Transform3D(Basis.IDENTITY, Vector3(0, 0.47, 0)))
		await frames(3)
		car.linear_velocity = -car.global_transform.basis.z * sp / K
		car.input.throttle = 1.0
		st = 0.0
		var line := ""
		for i in 240:
			_kb(car, 1.0)
			await frames(1)
			if i % 12 == 0:
				line += "\n  t%.1f steerIn=%.2f wheel=%.1fdeg yaw=%.2f slip=%.1f v=%.0f latG=%.2f" % [float(i) / 60.0, st, rad_to_deg(car.steer_angle_rad), car.angular_velocity.y, car.drift_angle_deg, car.speed_kmh, absf(car.angular_velocity.y) * car.speed_kmh / K / 9.81]
		print("PROBE TS sable ", int(sp), line)
		await cleanup([car])
	await cleanup([g])

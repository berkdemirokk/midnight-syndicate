extends "res://tests/test_case.gd"
const FlatWorld = preload("res://tests/helpers/flat_world.gd")
const K: float = 3.6
func _mk(name: String, pos: Vector3) -> ArcadeCar:
	var car := ArcadeCar.new()
	car.spec = load("res://vehicles/specs/%s.tres" % name) as CarSpec
	add(car)
	car.reset_to(Transform3D(Basis.IDENTITY, pos))
	return car
func test_c2c() -> void:
	var g := FlatWorld.make_ground(0.0)
	add(g)
	for case in [["rear_centre", 0.0, 150.0, 80.0], ["rear_offset", 1.0, 150.0, 80.0], ["rear_offset_slow_victim", 0.9, 150.0, 80.0], ["sideswipe", 1.9, 150.0, 130.0], ["rear_at_stationary", 0.0, 100.0, 0.0]]:
		var a := _mk("noctra_sable", Vector3(0, 0.47, 40))
		var b := _mk("arden_bruiser", Vector3(case[1], 0.47, 0 if case[0] != "sideswipe" else 38))
		await frames(3)
		a.linear_velocity = -a.global_transform.basis.z * float(case[2]) / K
		b.linear_velocity = -b.global_transform.basis.z * float(case[3]) / K
		a.input.throttle = 1.0
		b.input.throttle = 0.6 if float(case[3]) > 0.0 else 0.0
		var ya := 0.0
		var yb := 0.0
		var up_min := 1.0
		var va_min := 999.0
		var slipa := 0.0
		var vb_peak := 0.0
		for i in 240:
			await frames(1)
			ya = maxf(ya, absf(a.angular_velocity.y))
			yb = maxf(yb, absf(b.angular_velocity.y))
			up_min = minf(up_min, minf(a.global_transform.basis.y.y, b.global_transform.basis.y.y))
			if i > 20:
				va_min = minf(va_min, a.speed_kmh)
			slipa = maxf(slipa, absf(a.drift_angle_deg))
			vb_peak = maxf(vb_peak, b.speed_kmh)
		print("PROBE C2C %s | playerV0=%d victimV0=%d: playerMinV=%.0f playerEndV=%.0f playerYawPk=%.1f victimYawPk=%.1f slipPk=%.0f upright=%.2f victimPeakV=%.0f" % [case[0], int(case[2]), int(case[3]), va_min, a.speed_kmh, ya, yb, slipa, up_min, vb_peak])
		await cleanup([a, b])
	await cleanup([g])

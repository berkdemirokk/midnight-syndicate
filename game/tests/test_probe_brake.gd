extends "res://tests/test_case.gd"
const FlatWorld = preload("res://tests/helpers/flat_world.gd")
const K: float = 3.6
func test_brake() -> void:
	var g := FlatWorld.make_ground(0.0)
	add(g)
	for name: String in ["noctra_sable", "noctra_vela", "kestrel_gtr", "arden_bruiser", "atmaca_modified", "bosfor_kivilcim"]:
		for sp: float in [100.0, 200.0]:
			for steer_amt: float in [0.0, 0.5]:
				var car := ArcadeCar.new()
				car.spec = load("res://vehicles/specs/%s.tres" % name) as CarSpec
				add(car)
				car.reset_to(Transform3D(Basis.IDENTITY, Vector3(0, 0.47, 0)))
				await frames(3)
				car.linear_velocity = -car.global_transform.basis.z * sp / K
				await frames(2)
				car.input.brake = 1.0
				car.input.steer = steer_amt
				var p0 := car.global_position
				var guard := 0
				var slip_pk := 0.0
				var yaw_pk := 0.0
				var t30 := -1.0
				while car.speed_kmh > 3.0 and guard < 60 * 20:
					await frames(1)
					guard += 1
					slip_pk = maxf(slip_pk, absf(car.drift_angle_deg))
					yaw_pk = maxf(yaw_pk, absf(car.angular_velocity.y))
				var dec: float = (sp / K) / (float(guard) / 60.0) / 9.81
				print("PROBE BRAKE %s v=%d steer=%.1f | dist=%.1fm time=%.2fs avgDecel=%.2fg slipPk=%.1f yawPk=%.2f" % [name, int(sp), steer_amt, p0.distance_to(car.global_position), float(guard) / 60.0, dec, slip_pk, yaw_pk])
				await cleanup([car])
	await cleanup([g])

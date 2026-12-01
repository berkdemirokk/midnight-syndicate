extends "res://tests/test_case.gd"
const FlatWorld = preload("res://tests/helpers/flat_world.gd")
const K: float = 3.6
var st: float = 0.0
func _touch(car: ArcadeCar, target: float) -> void:
	st = move_toward(st, target, 14.0 / 60.0 * (2.5 if target == 0.0 else 1.0) * 0.0 + (14.0 / 60.0 if target != 0.0 else 14.0 * 2.5 / 60.0))
	car.input.steer = st
func test_tap() -> void:
	var g := FlatWorld.make_ground(0.0)
	add(g)
	for name: String in ["noctra_sable", "atmaca_modified", "noctra_vela"]:
		for sp: float in [60.0, 120.0, 200.0]:
			var line := "TAP %s v=%d |" % [name, int(sp)]
			for tap_ms: int in [50, 100, 200, 400]:
				var car := ArcadeCar.new()
				car.spec = load("res://vehicles/specs/%s.tres" % name) as CarSpec
				add(car)
				car.reset_to(Transform3D(Basis.IDENTITY, Vector3(0, 0.47, 0)))
				await frames(3)
				car.linear_velocity = -car.global_transform.basis.z * sp / K
				car.input.throttle = 1.0
				st = 0.0
				var slip_pk := 0.0
				var yaw_pk := 0.0
				var n_tap := int(round(tap_ms / 16.667))
				for i in 150:
					_touch(car, 1.0 if i < n_tap else 0.0)
					await frames(1)
					slip_pk = maxf(slip_pk, absf(car.drift_angle_deg))
					yaw_pk = maxf(yaw_pk, absf(car.angular_velocity.y))
				line += " tap%dms: hdg=%.1fdeg x=%.1fm slipPk=%.0f yawPk=%.2f;" % [tap_ms, rad_to_deg(car.rotation.y), car.global_position.x, slip_pk, yaw_pk]
				await cleanup([car])
			print("PROBE ", line)
	await cleanup([g])

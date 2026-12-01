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

func test_spin() -> void:
	var g := FlatWorld.make_ground(0.0)
	add(g)
	for cs: Array in [["noctra_vela", 200.0], ["arden_bruiser", 120.0], ["atmaca_modified", 120.0], ["noctra_titan", 200.0], ["noctra_sable", 200.0]]:
		for release_hold in [true, false]:
			var car := ArcadeCar.new()
			car.spec = load("res://vehicles/specs/%s.tres" % cs[0]) as CarSpec
			add(car)
			car.reset_to(Transform3D(Basis.IDENTITY, Vector3(0, 0.47, 0)))
			await frames(3)
			car.linear_velocity = -car.global_transform.basis.z * float(cs[1]) / K
			car.input.throttle = 1.0
			st = 0.0
			var line := "SPIN %s %d | " % [cs[0], int(cs[1])]
			for i in 420:
				var t := float(i) / 60.0
				var tgt := 1.0 if t < 1.5 else 0.0
				if not release_hold and t >= 1.5:
					car.input.throttle = 0.0
				_kb(car, tgt)
				await frames(1)
				if i % 30 == 0 and i >= 60:
					line += "t%.1f s%.0f/y%.1f/v%.0f%s " % [t, car.drift_angle_deg, car.angular_velocity.y, car.speed_kmh, "D" if car.is_drifting else ""]
			print("PROBE ", ("throttleHeld " if release_hold else "lifted ") + line)
			await cleanup([car])
	await cleanup([g])
